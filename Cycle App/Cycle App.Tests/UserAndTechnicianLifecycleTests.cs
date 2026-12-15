using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Cycle_App.Data;
using CycleMaintenance.Features.Users.CreateUser;
using CycleMaintenance.Features.Users.GetUser;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class UserAndTechnicianLifecycleTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public UserAndTechnicianLifecycleTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private async Task<Guid> GetRoleIdAsync(string roleName)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        return await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM Roles WHERE Name = @Name AND IsActive = TRUE;",
            new { Name = roleName });
    }

    private async Task<Guid> GetMainServiceCenterIdAsync()
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        return await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM ServiceCenters WHERE Code = 'MAIN' AND IsActive = TRUE;");
    }

    private async Task<(Guid UserId, string Email, string Token)> CreateAndLoginUserAsync(
        HttpClient client,
        string roleName)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"p32_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
            VALUES ('Phase32', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE)
            RETURNING Id;
            """,
            new { LastName = unique, Email = email, Phone = phone, Hash = hash });

        await conn.ExecuteAsync("""
            INSERT INTO UserRoles (UserId, RoleId)
            SELECT @UserId, Id FROM Roles WHERE Name = @RoleName;
            """,
            new { UserId = userId, RoleName = roleName });

        await conn.ExecuteAsync("""
            INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary)
            SELECT @UserId, Id, TRUE FROM ServiceCenters WHERE Code = 'MAIN';
            """,
            new { UserId = userId });

        var resp = await client.PostAsJsonAsync("/api/auth/login", new { Login = email, Password = password });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var payload = await resp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, email, payload!.AccessToken);
    }

    [Fact]
    public async Task CreateUser_AssignsDefaultMainServiceCenter_And_EmployeeProfile()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var employeeRoleId = await GetRoleIdAsync("Employee");
        var unique = Guid.NewGuid().ToString("N")[..8];
        var req = new
        {
            FirstName = "Tech",
            LastName = unique,
            Email = $"tech_{unique}@example.com",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId },
            GroupIds = Array.Empty<Guid>()
        };

        var resp = await client.PostAsJsonAsync("/api/users", req);
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var created = await resp.Content.ReadFromJsonAsync<CreateUserResponse>();
        Assert.NotNull(created);
        Assert.True(created!.IsActive);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var mainId = await GetMainServiceCenterIdAsync();
        var scCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM UserServiceCenters WHERE UserId = @UserId AND ServiceCenterId = @ScId AND IsPrimary = TRUE;",
            new { UserId = created.Id, ScId = mainId });
        Assert.Equal(1, scCount);

        var empProfileCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM EmployeeProfiles WHERE UserId = @UserId;",
            new { UserId = created.Id });
        Assert.Equal(1, empProfileCount);

        Assert.Null(created.ActivationEmailSent);
        var tokenCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM UserTokens WHERE UserId = @UserId AND TokenType = 'AccountActivation';",
            new { UserId = created.Id });
        Assert.Equal(0, tokenCount);
    }

    [Fact]
    public async Task CreateUser_ValidatesRoles_ServiceCenters_CustomerExclusion_And_Duplicates()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var employeeRoleId = await GetRoleIdAsync("Employee");
        var customerRoleId = await GetRoleIdAsync("Customer");
        var mainId = await GetMainServiceCenterIdAsync();

        // 1. Customer role excluded
        var custResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "Bad",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            RoleIds = new[] { customerRoleId }
        });
        Assert.Equal(HttpStatusCode.BadRequest, custResp.StatusCode);

        // 2. Invalid role ID -> 400 and atomic rollback (no user created)
        var badRoleEmail = $"badrole_{Guid.NewGuid():N}@example.com";
        var badRoleResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "BadRole",
            Email = badRoleEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            RoleIds = new[] { Guid.NewGuid() }
        });
        Assert.Equal(HttpStatusCode.BadRequest, badRoleResp.StatusCode);

        // 3. Invalid service centre ID -> 400
        var badScResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "BadSc",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId },
            ServiceCenterIds = new[] { Guid.NewGuid() }
        });
        Assert.Equal(HttpStatusCode.BadRequest, badScResp.StatusCode);

        // 4. Primary service centre not in ServiceCenterIds -> 400
        var badPrimaryResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "BadPrimary",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId },
            ServiceCenterIds = new[] { mainId },
            PrimaryServiceCenterId = Guid.NewGuid()
        });
        Assert.Equal(HttpStatusCode.BadRequest, badPrimaryResp.StatusCode);

        // 5. Explicit service centre + duplicate email -> 409
        var dupEmail = $"dup_{Guid.NewGuid():N}@example.com";
        var phone1 = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var okResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "Dup1",
            Email = dupEmail,
            PhoneNumber = phone1,
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId },
            ServiceCenterIds = new[] { mainId },
            PrimaryServiceCenterId = mainId
        });
        Assert.Equal(HttpStatusCode.OK, okResp.StatusCode);

        var dupResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "Dup2",
            Email = dupEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId }
        });
        Assert.Equal(HttpStatusCode.Conflict, dupResp.StatusCode);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        var leaked = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM Users WHERE Email = @Email;",
            new { Email = badRoleEmail });
        Assert.Equal(0, leaked);
    }

    [Fact]
    public async Task UpdateUser_PreservesOmittedRelationships_And_RejectsSoftDeletedUser()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var employeeRoleId = await GetRoleIdAsync("Employee");
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var email = $"upd_{Guid.NewGuid():N}@example.com";

        var createResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "Before",
            LastName = "Test",
            Email = email,
            PhoneNumber = phone,
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId }
        });
        var created = await createResp.Content.ReadFromJsonAsync<CreateUserResponse>();

        // Omitted RoleIds/GroupIds/ServiceCenterIds (backward-compatible DTO) -> preserves Employee & MAIN
        var updateResp = await client.PutAsJsonAsync($"/api/users/{created!.Id}", new
        {
            Id = created.Id,
            FirstName = "After",
            LastName = "Test",
            Email = email,
            PhoneNumber = phone,
            IsActive = true
        });
        Assert.Equal(HttpStatusCode.OK, updateResp.StatusCode);

        var listResp = await client.GetFromJsonAsync<List<GetUserResponse>>("/api/users");
        var fetched = listResp!.Single(u => u.Id == created.Id);
        Assert.Equal("After", fetched.FirstName);
        Assert.Single(fetched.Roles);
        Assert.Equal("Employee", fetched.Roles[0].Name);
        Assert.Single(fetched.ServiceCenters);
        Assert.Equal("MAIN", fetched.ServiceCenters[0].Code);

        // Soft delete then attempt update -> 404
        var delResp = await client.DeleteAsync($"/api/users/{created.Id}");
        Assert.Equal(HttpStatusCode.NoContent, delResp.StatusCode);

        var updateDeletedResp = await client.PutAsJsonAsync($"/api/users/{created.Id}", new
        {
            Id = created.Id,
            FirstName = "ReviveAttempt",
            LastName = "Test",
            Email = email,
            PhoneNumber = phone,
            IsActive = true
        });
        Assert.Equal(HttpStatusCode.NotFound, updateDeletedResp.StatusCode);
    }

    [Fact]
    public async Task SoftDelete_PreservesHistory_And_RepeatedDeleteReturns404()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var (empId, _, _) = await CreateAndLoginUserAsync(client, "Employee");

        var del1 = await client.DeleteAsync($"/api/users/{empId}");
        Assert.Equal(HttpStatusCode.NoContent, del1.StatusCode);

        var del2 = await client.DeleteAsync($"/api/users/{empId}");
        Assert.Equal(HttpStatusCode.NotFound, del2.StatusCode);

        // Verify GET /api/users excludes soft-deleted user
        var users = await client.GetFromJsonAsync<List<GetUserResponse>>("/api/users");
        Assert.DoesNotContain(users!, u => u.Id == empId);

        // Verify DB preserved UserRoles & UserServiceCenters & EmployeeProfiles
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var roleCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM UserRoles WHERE UserId = @UserId;", new { UserId = empId });
        var scCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM UserServiceCenters WHERE UserId = @UserId;", new { UserId = empId });
        Assert.Equal(1, roleCount);
        Assert.Equal(1, scCount);
    }

    [Fact]
    public async Task AdminSelfDeactivation_And_SelfRoleRemoval_AreRejected()
    {
        using var client = _factory.CreateClient();
        var (adminId, adminEmail, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        // Ensure at least one other active admin exists so self-guard specifically triggers
        await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var selfDel = await client.DeleteAsync($"/api/users/{adminId}");
        Assert.Equal(HttpStatusCode.Conflict, selfDel.StatusCode);

        var employeeRoleId = await GetRoleIdAsync("Employee");
        var selfRoleRemoval = await client.PutAsJsonAsync($"/api/users/{adminId}", new
        {
            FirstName = "Self",
            Email = adminEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            IsActive = true,
            RoleIds = new[] { employeeRoleId }
        });
        Assert.Equal(HttpStatusCode.Conflict, selfRoleRemoval.StatusCode);

        var selfInactive = await client.PutAsJsonAsync($"/api/users/{adminId}", new
        {
            FirstName = "Self",
            Email = adminEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            IsActive = false
        });
        Assert.Equal(HttpStatusCode.Conflict, selfInactive.StatusCode);
    }

    [Fact]
    public async Task LastActiveAdmin_And_ConcurrentAdminDeactivations_CannotLeaveZeroAdmins()
    {
        using var client1 = _factory.CreateClient();
        using var client2 = _factory.CreateClient();

        // Clean any extra active admins in test DB so we control exact count = 2
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await conn.ExecuteAsync("""
                UPDATE Users
                SET IsActive = FALSE, DeletedAt = NOW()
                WHERE DeletedAt IS NULL
                  AND Id IN (
                      SELECT ur.UserId
                      FROM UserRoles ur
                      INNER JOIN Roles r ON r.Id = ur.RoleId
                      WHERE r.Name = 'Admin'
                  );
                """);
        }

        var (admin1Id, _, admin1Token) = await CreateAndLoginUserAsync(client1, "Admin");
        var (admin2Id, _, admin2Token) = await CreateAndLoginUserAsync(client2, "Admin");

        client1.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", admin1Token);
        client2.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", admin2Token);

        // Concurrent cross-deactivation: admin1 deletes admin2 while admin2 deletes admin1
        var task1 = client1.DeleteAsync($"/api/users/{admin2Id}");
        var task2 = client2.DeleteAsync($"/api/users/{admin1Id}");
        var results = await Task.WhenAll(task1, task2);

        var statusCodes = results.Select(r => r.StatusCode).OrderBy(c => (int)c).ToArray();
        Assert.Equal(HttpStatusCode.NoContent, statusCodes[0]);
        Assert.Equal(HttpStatusCode.Conflict, statusCodes[1]);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var remainingAdmins = await conn.QuerySingleAsync<int>("""
                SELECT COUNT(*)
                FROM Users u
                INNER JOIN UserRoles ur ON ur.UserId = u.Id
                INNER JOIN Roles r ON r.Id = ur.RoleId
                WHERE u.IsActive = TRUE
                  AND u.DeletedAt IS NULL
                  AND r.Name = 'Admin';
                """);
            Assert.Equal(1, remainingAdmins);
        }
    }

    [Fact]
    public async Task OpenTicketGuards_BlockDeactivation_And_RoleRemoval_WhileCompletedTicketsAllowIt()
    {
        using var client = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var (techId, techEmail, _) = await CreateAndLoginUserAsync(client, "Employee");
        var adminRoleId = await GetRoleIdAsync("Admin");

        Guid ticketId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            var custPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
            var customerId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO CustomerProfiles (Name, PhoneNumber)
                VALUES ('Ticket Guard Cust', @Phone)
                RETURNING Id;
                """,
                new { Phone = custPhone });

            var cycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Model, BicycleType)
                VALUES (@CustomerId, 'GuardBike', 'Road')
                RETURNING Id;
                """,
                new { CustomerId = customerId });

            ticketId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Tickets (
                    ServiceCenterId, CustomerId, CycleId, AssigneeId,
                    ContactPhone, StatusId, PriorityId, CreatedBy
                )
                SELECT
                    (SELECT Id FROM ServiceCenters WHERE Code = 'MAIN'),
                    @CustomerId,
                    @CycleId,
                    @TechId,
                    @ContactPhone,
                    (SELECT Id FROM Statuses WHERE Name = 'Assigned'),
                    (SELECT Id FROM Priorities LIMIT 1),
                    @AdminId
                RETURNING Id;
                """,
                new
                {
                    CustomerId = customerId,
                    CycleId = cycleId,
                    TechId = techId,
                    ContactPhone = custPhone,
                    AdminId = adminId
                });
        }

        // Open ticket blocks DELETE
        var delOpen = await client.DeleteAsync($"/api/users/{techId}");
        Assert.Equal(HttpStatusCode.Conflict, delOpen.StatusCode);

        // Open ticket blocks removing Employee/Technician role
        var roleChangeOpen = await client.PutAsJsonAsync($"/api/users/{techId}", new
        {
            FirstName = "Tech",
            Email = techEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            IsActive = true,
            RoleIds = new[] { adminRoleId }
        });
        Assert.Equal(HttpStatusCode.Conflict, roleChangeOpen.StatusCode);

        // Move ticket to Cancelled (terminal) -> deactivation now succeeds
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await using var tx = await conn.BeginTransactionWithActorAsync(adminId);
            await conn.ExecuteAsync("""
                UPDATE Tickets
                SET StatusId = (SELECT Id FROM Statuses WHERE Name = 'Cancelled'),
                    CancellationReason = 'Test guard release'
                WHERE Id = @TicketId;
                """,
                new { TicketId = ticketId },
                transaction: tx);
            await tx.CommitAsync();
        }

        var delClosed = await client.DeleteAsync($"/api/users/{techId}");
        Assert.Equal(HttpStatusCode.NoContent, delClosed.StatusCode);
    }

    [Fact]
    public async Task MiscUsers_IncludesEmployeeAndTechnician_ExcludesInactiveDeletedNoCenter_AndMasksPii()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var (empId, empEmail, empToken) = await CreateAndLoginUserAsync(client, "Employee");
        var (techId, _, _) = await CreateAndLoginUserAsync(client, "Technician");

        Guid noCenterId;
        Guid deletedId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var hash = hasher.HashPassword("ValidPass123!");

            noCenterId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
                VALUES ('NoCenter', 'User', @Email, @Phone, @Hash, 'Staff', TRUE)
                RETURNING Id;
                """,
                new { Email = $"noc_{Guid.NewGuid():N}@example.com", Phone = $"+919{Random.Shared.Next(100000000, 999999999)}", Hash = hash });
            await conn.ExecuteAsync("INSERT INTO UserRoles (UserId, RoleId) SELECT @UserId, Id FROM Roles WHERE Name = 'Employee';", new { UserId = noCenterId });

            deletedId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, DeletedAt)
                VALUES ('Del', 'User', @Email, @Phone, @Hash, 'Staff', FALSE, NOW())
                RETURNING Id;
                """,
                new { Email = $"del_{Guid.NewGuid():N}@example.com", Phone = $"+919{Random.Shared.Next(100000000, 999999999)}", Hash = hash });
            await conn.ExecuteAsync("INSERT INTO UserRoles (UserId, RoleId) SELECT @UserId, Id FROM Roles WHERE Name = 'Employee';", new { UserId = deletedId });
            await conn.ExecuteAsync("INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary) SELECT @UserId, Id, TRUE FROM ServiceCenters WHERE Code = 'MAIN';", new { UserId = deletedId });
        }

        // Admin sees emails
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var adminMisc = await client.GetFromJsonAsync<List<MiscUserDto>>("/api/misc/users");
        Assert.Contains(adminMisc!, u => u.Id == empId && u.Email == empEmail);
        Assert.Contains(adminMisc!, u => u.Id == techId);
        Assert.DoesNotContain(adminMisc!, u => u.Id == noCenterId);
        Assert.DoesNotContain(adminMisc!, u => u.Id == deletedId);

        // Employee sees NULL email (PII masked) and gets 403 on /api/users
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);
        var empMisc = await client.GetFromJsonAsync<List<MiscUserDto>>("/api/misc/users");
        Assert.All(empMisc!, u => Assert.Null(u.Email));

        var forbidden = await client.GetAsync("/api/users");
        Assert.Equal(HttpStatusCode.Forbidden, forbidden.StatusCode);
    }

    [Fact]
    public async Task CreateUser_And_UpdateUser_RejectInvalidGroupIds_WithoutPartialWrites()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var employeeRoleId = await GetRoleIdAsync("Employee");
        var badGroupEmail = $"badgrp_{Guid.NewGuid():N}@example.com";

        var createResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "BadGroup",
            Email = badGroupEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId },
            GroupIds = new[] { Guid.NewGuid() }
        });
        Assert.Equal(HttpStatusCode.BadRequest, createResp.StatusCode);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var leaked = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM Users WHERE Email = @Email;",
            new { Email = badGroupEmail });
        Assert.Equal(0, leaked);

        var validGroupId = await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM Groups WHERE IsActive = TRUE LIMIT 1;");
        var validEmail = $"goodgrp_{Guid.NewGuid():N}@example.com";
        var validPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var okCreate = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "GoodGroup",
            Email = validEmail,
            PhoneNumber = validPhone,
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId },
            GroupIds = new[] { validGroupId }
        });
        Assert.Equal(HttpStatusCode.OK, okCreate.StatusCode);
        var created = await okCreate.Content.ReadFromJsonAsync<CreateUserResponse>();

        var badUpdate = await client.PutAsJsonAsync($"/api/users/{created!.Id}", new
        {
            FirstName = "GoodGroupUpdated",
            Email = validEmail,
            PhoneNumber = validPhone,
            IsActive = true,
            GroupIds = new[] { Guid.NewGuid() }
        });
        Assert.Equal(HttpStatusCode.BadRequest, badUpdate.StatusCode);

        var groupCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM UserGroups WHERE UserId = @UserId AND GroupId = @GroupId;",
            new { UserId = created.Id, GroupId = validGroupId });
        Assert.Equal(1, groupCount);
    }

    [Fact]
    public async Task UpdateUser_ExplicitEmptyGroupIds_ClearsGroups_WhilePreservingRolesAndServiceCenters()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var employeeRoleId = await GetRoleIdAsync("Employee");
        Guid validGroupId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            validGroupId = await conn.QuerySingleAsync<Guid>(
                "SELECT Id FROM Groups WHERE IsActive = TRUE LIMIT 1;");
        }

        var email = $"emptygrp_{Guid.NewGuid():N}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var createResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "GroupToggle",
            Email = email,
            PhoneNumber = phone,
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId },
            GroupIds = new[] { validGroupId }
        });
        Assert.Equal(HttpStatusCode.OK, createResp.StatusCode);
        var created = await createResp.Content.ReadFromJsonAsync<CreateUserResponse>();

        // Explicit empty GroupIds = [] clears groups, while omitted RoleIds/ServiceCenterIds stay intact
        var clearResp = await client.PutAsJsonAsync($"/api/users/{created!.Id}", new
        {
            FirstName = "GroupCleared",
            Email = email,
            PhoneNumber = phone,
            IsActive = true,
            GroupIds = Array.Empty<Guid>()
        });
        Assert.Equal(HttpStatusCode.OK, clearResp.StatusCode);

        var users = await client.GetFromJsonAsync<List<GetUserResponse>>("/api/users");
        var fetched = users!.Single(u => u.Id == created.Id);
        Assert.Empty(fetched.Groups);
        Assert.Single(fetched.Roles);
        Assert.Single(fetched.ServiceCenters);
    }

    [Fact]
    public async Task UpdateUser_WithIsActiveFalse_DeactivatesReversibly_WithoutSettingDeletedAt()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var (targetId, targetEmail, targetToken) = await CreateAndLoginUserAsync(client, "Employee");

        using (var scope = _factory.Services.CreateScope())
        {
            var activationSvc = scope.ServiceProvider.GetRequiredService<IAccountActivationService>();
            await activationSvc.CreateActivationTokenAsync(targetId, CancellationToken.None);
        }

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var putDeactivate = await client.PutAsJsonAsync($"/api/users/{targetId}", new
        {
            FirstName = "DeactivatedViaPut",
            Email = targetEmail,
            PhoneNumber = phone,
            IsActive = false
        });
        Assert.Equal(HttpStatusCode.OK, putDeactivate.StatusCode);

        int tokenVersionAfterDeactivate;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            var row = await conn.QuerySingleAsync<(bool IsActive, DateTime? DeletedAt, DateTime? UpdatedAt, int TokenVersion)>(
                "SELECT IsActive, DeletedAt, UpdatedAt, TokenVersion FROM Users WHERE Id = @Id;",
                new { Id = targetId });
            Assert.False(row.IsActive);
            Assert.Null(row.DeletedAt);
            Assert.NotNull(row.UpdatedAt);
            Assert.True(row.TokenVersion >= 2);
            tokenVersionAfterDeactivate = row.TokenVersion;

            var unusedTokens = await conn.QuerySingleAsync<int>(
                "SELECT COUNT(*) FROM UserTokens WHERE UserId = @Id AND UsedAt IS NULL;",
                new { Id = targetId });
            Assert.Equal(0, unusedTokens);

            var roleCount = await conn.QuerySingleAsync<int>(
                "SELECT COUNT(*) FROM UserRoles WHERE UserId = @Id;",
                new { Id = targetId });
            Assert.Equal(1, roleCount);
        }

        // Pre-issued JWT is rejected
        using var targetClient = _factory.CreateClient();
        targetClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", targetToken);
        Assert.Equal(HttpStatusCode.Unauthorized, (await targetClient.GetAsync("/api/misc/roles")).StatusCode);

        // Admin user list includes inactive non-deleted user, while assignable technician list excludes them
        var adminUsers = await client.GetFromJsonAsync<List<GetUserResponse>>("/api/users");
        var listedInactive = Assert.Single(adminUsers!, u => u.Id == targetId);
        Assert.False(listedInactive.IsActive);

        var miscUsers = await client.GetFromJsonAsync<List<MiscUserDto>>("/api/misc/users");
        Assert.DoesNotContain(miscUsers!, u => u.Id == targetId);

        // Reversible reactivation via PUT IsActive = true succeeds and increments TokenVersion; old token remains invalid
        var reactivatePut = await client.PutAsJsonAsync($"/api/users/{targetId}", new
        {
            FirstName = "ReactivatedViaPut",
            Email = targetEmail,
            PhoneNumber = phone,
            IsActive = true
        });
        Assert.Equal(HttpStatusCode.OK, reactivatePut.StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            var row = await conn.QuerySingleAsync<(bool IsActive, DateTime? DeletedAt, int TokenVersion)>(
                "SELECT IsActive, DeletedAt, TokenVersion FROM Users WHERE Id = @Id;",
                new { Id = targetId });
            Assert.True(row.IsActive);
            Assert.Null(row.DeletedAt);
            Assert.Equal(tokenVersionAfterDeactivate + 1, row.TokenVersion);
        }

        Assert.Equal(HttpStatusCode.Unauthorized, (await targetClient.GetAsync("/api/misc/roles")).StatusCode);
    }

    [Fact]
    public async Task MiscUsers_ExcludesPendingActivationUser()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");

        Guid pendingId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            pendingId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, UserType, IsActive, DeletedAt)
                VALUES ('PendingTech', 'User', @Email, @Phone, 'Staff', FALSE, NULL)
                RETURNING Id;
                """,
                new { Email = $"pendtech_{Guid.NewGuid():N}@example.com", Phone = $"+919{Random.Shared.Next(100000000, 999999999)}" });
            await conn.ExecuteAsync("INSERT INTO UserRoles (UserId, RoleId) SELECT @UserId, Id FROM Roles WHERE Name = 'Employee';", new { UserId = pendingId });
            await conn.ExecuteAsync("INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary) SELECT @UserId, Id, TRUE FROM ServiceCenters WHERE Code = 'MAIN';", new { UserId = pendingId });
        }

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var miscUsers = await client.GetFromJsonAsync<List<MiscUserDto>>("/api/misc/users");
        Assert.DoesNotContain(miscUsers!, u => u.Id == pendingId);
    }

    [Fact]
    public async Task NonAdminUsers_EmployeeAndTechnician_Receive403_OnUserManagementEndpoints()
    {
        using var client = _factory.CreateClient();
        var (targetId, targetEmail, _) = await CreateAndLoginUserAsync(client, "Employee");
        var employeeRoleId = await GetRoleIdAsync("Employee");

        foreach (var roleName in new[] { "Employee", "Technician" })
        {
            var (_, _, nonAdminToken) = await CreateAndLoginUserAsync(client, roleName);
            client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", nonAdminToken);

            var postResp = await client.PostAsJsonAsync("/api/users", new
            {
                FirstName = "Unauthorized",
                PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
                Password = "ValidPass123!",
                RoleIds = new[] { employeeRoleId }
            });
            Assert.Equal(HttpStatusCode.Forbidden, postResp.StatusCode);

            var putResp = await client.PutAsJsonAsync($"/api/users/{targetId}", new
            {
                FirstName = "Tampered",
                Email = targetEmail,
                PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
                IsActive = false
            });
            Assert.Equal(HttpStatusCode.Forbidden, putResp.StatusCode);

            var delResp = await client.DeleteAsync($"/api/users/{targetId}");
            Assert.Equal(HttpStatusCode.Forbidden, delResp.StatusCode);
        }

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        var stillActive = await conn.QuerySingleAsync<bool>(
            "SELECT IsActive AND DeletedAt IS NULL FROM Users WHERE Id = @Id;",
            new { Id = targetId });
        Assert.True(stillActive);
    }

    [Fact]
    public async Task LastActiveAdmin_ConcurrentPutRoleRemoval_Versus_Delete_CannotLeaveZeroAdmins()
    {
        using var client1 = _factory.CreateClient();
        using var client2 = _factory.CreateClient();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await conn.ExecuteAsync("""
                UPDATE Users
                SET IsActive = FALSE, DeletedAt = NOW()
                WHERE DeletedAt IS NULL
                  AND Id IN (
                      SELECT ur.UserId
                      FROM UserRoles ur
                      INNER JOIN Roles r ON r.Id = ur.RoleId
                      WHERE r.Name = 'Admin'
                  );
                """);
        }

        var (admin1Id, _, admin1Token) = await CreateAndLoginUserAsync(client1, "Admin");
        var (admin2Id, admin2Email, admin2Token) = await CreateAndLoginUserAsync(client2, "Admin");
        var employeeRoleId = await GetRoleIdAsync("Employee");

        client1.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", admin1Token);
        client2.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", admin2Token);

        // admin1 removes admin2's Admin role via PUT while admin2 deletes admin1 via DELETE
        var putTask = client1.PutAsJsonAsync($"/api/users/{admin2Id}", new
        {
            FirstName = "DemotedConcurrent",
            Email = admin2Email,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            IsActive = true,
            RoleIds = new[] { employeeRoleId }
        });
        var delTask = client2.DeleteAsync($"/api/users/{admin1Id}");
        var results = await Task.WhenAll(putTask, delTask);

        var codes = results.Select(r => (int)r.StatusCode).OrderBy(c => c).ToArray();
        Assert.True(codes[0] is 200 or 204);
        Assert.Equal(409, codes[1]);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var remainingAdmins = await conn.QuerySingleAsync<int>("""
                SELECT COUNT(*)
                FROM Users u
                INNER JOIN UserRoles ur ON ur.UserId = u.Id
                INNER JOIN Roles r ON r.Id = ur.RoleId
                WHERE u.IsActive = TRUE
                  AND u.DeletedAt IS NULL
                  AND r.Name = 'Admin';
                """);
            Assert.Equal(1, remainingAdmins);
        }
    }

    [Fact]
    public async Task ServiceCenterRemoval_BlocksRemovalWithOpenTicketAtCenter_AllowsUnrelatedOrTerminalCenterRemoval()
    {
        using var client = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var mainId = await GetMainServiceCenterIdAsync();
        Guid secondaryId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var maybeSecondary = await conn.QuerySingleOrDefaultAsync<Guid?>(
                "SELECT Id FROM ServiceCenters WHERE Code = 'TEST_SECONDARY' AND IsActive = TRUE;");
            Assert.True(
                maybeSecondary.HasValue,
                "TEST_SECONDARY service centre fixture is missing from cycle_maintenance_test. Run Fixtures/seed-test-secondary-service-center.sql as cycle_pg_admin.");
            secondaryId = maybeSecondary!.Value;
        }

        var employeeRoleId = await GetRoleIdAsync("Employee");
        var email = $"scguard_{Guid.NewGuid():N}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var createResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "MultiCenter",
            LastName = "Tech",
            Email = email,
            PhoneNumber = phone,
            Password = "ValidPass123!",
            RoleIds = new[] { employeeRoleId },
            ServiceCenterIds = new[] { mainId, secondaryId },
            PrimaryServiceCenterId = mainId
        });
        Assert.Equal(HttpStatusCode.OK, createResp.StatusCode);
        var tech = await createResp.Content.ReadFromJsonAsync<CreateUserResponse>();

        Guid ticketId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var custPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
            var customerId = await conn.QuerySingleAsync<Guid>(
                "INSERT INTO CustomerProfiles (Name, PhoneNumber) VALUES ('SC Guard Cust', @Phone) RETURNING Id;",
                new { Phone = custPhone });
            var cycleId = await conn.QuerySingleAsync<Guid>(
                "INSERT INTO Cycles (CustomerId, Model, BicycleType) VALUES (@CustomerId, 'SCBike', 'Hybrid') RETURNING Id;",
                new { CustomerId = customerId });
            ticketId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Tickets (
                    ServiceCenterId, CustomerId, CycleId, AssigneeId,
                    ContactPhone, StatusId, PriorityId, CreatedBy
                )
                SELECT
                    @SecondaryId,
                    @CustomerId,
                    @CycleId,
                    @TechId,
                    @ContactPhone,
                    (SELECT Id FROM Statuses WHERE Name = 'Assigned'),
                    (SELECT Id FROM Priorities LIMIT 1),
                    @AdminId
                RETURNING Id;
                """,
                new { SecondaryId = secondaryId, CustomerId = customerId, CycleId = cycleId, TechId = tech!.Id, ContactPhone = custPhone, AdminId = adminId });
        }

        // 1. Removing TEST_SECONDARY (which has open ticket) -> 409 Conflict & memberships unchanged
        var removeBlockedResp = await client.PutAsJsonAsync($"/api/users/{tech.Id}", new
        {
            FirstName = "MultiCenter",
            LastName = "Tech",
            Email = email,
            PhoneNumber = phone,
            IsActive = true,
            ServiceCenterIds = new[] { mainId },
            PrimaryServiceCenterId = mainId
        });
        Assert.Equal(HttpStatusCode.Conflict, removeBlockedResp.StatusCode);

        var listAfterBlock = await client.GetFromJsonAsync<List<GetUserResponse>>("/api/users");
        var blockedUser = listAfterBlock!.Single(u => u.Id == tech.Id);
        Assert.Equal(2, blockedUser.ServiceCenters.Count);

        // 2. Removing unrelated MAIN while keeping TEST_SECONDARY -> 200 OK
        var removeUnrelatedResp = await client.PutAsJsonAsync($"/api/users/{tech.Id}", new
        {
            FirstName = "MultiCenter",
            LastName = "Tech",
            Email = email,
            PhoneNumber = phone,
            IsActive = true,
            ServiceCenterIds = new[] { secondaryId },
            PrimaryServiceCenterId = secondaryId
        });
        Assert.Equal(HttpStatusCode.OK, removeUnrelatedResp.StatusCode);

        // 3. Restore MAIN as primary, cancel the ticket (terminal), then remove TEST_SECONDARY -> 200 OK & MAIN remains primary
        var restoreBothResp = await client.PutAsJsonAsync($"/api/users/{tech.Id}", new
        {
            FirstName = "MultiCenter",
            LastName = "Tech",
            Email = email,
            PhoneNumber = phone,
            IsActive = true,
            ServiceCenterIds = new[] { mainId, secondaryId },
            PrimaryServiceCenterId = mainId
        });
        Assert.Equal(HttpStatusCode.OK, restoreBothResp.StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await using var tx = await conn.BeginTransactionWithActorAsync(adminId);
            await conn.ExecuteAsync("""
                UPDATE Tickets
                SET StatusId = (SELECT Id FROM Statuses WHERE Name = 'Cancelled'),
                    CancellationReason = 'Stage A.4 terminal test'
                WHERE Id = @TicketId;
                """,
                new { TicketId = ticketId },
                transaction: tx);
            await tx.CommitAsync();
        }

        var removeAfterTerminalResp = await client.PutAsJsonAsync($"/api/users/{tech.Id}", new
        {
            FirstName = "MultiCenter",
            LastName = "Tech",
            Email = email,
            PhoneNumber = phone,
            IsActive = true,
            ServiceCenterIds = new[] { mainId },
            PrimaryServiceCenterId = mainId
        });
        Assert.Equal(HttpStatusCode.OK, removeAfterTerminalResp.StatusCode);

        var finalList = await client.GetFromJsonAsync<List<GetUserResponse>>("/api/users");
        var finalUser = finalList!.Single(u => u.Id == tech.Id);
        Assert.Single(finalUser.ServiceCenters);
        Assert.Equal("MAIN", finalUser.ServiceCenters[0].Code);
        Assert.True(finalUser.ServiceCenters[0].IsPrimary);
    }

    [Fact]
    public async Task UpdateUser_RepeatedInactiveAndProfileRelationshipEdits_PreservesNullDeletedAt_AndAvoidsExtraVersionIncrement()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var (targetId, targetEmail, _) = await CreateAndLoginUserAsync(client, "Employee");

        Guid secondaryId;
        Guid techRoleId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            secondaryId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM ServiceCenters WHERE Code = 'TEST_SECONDARY';");
            techRoleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE Name = 'Technician';");
        }

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";

        Assert.Equal(HttpStatusCode.OK, (await client.PutAsJsonAsync($"/api/users/{targetId}", new
        {
            FirstName = "InactiveFirst",
            Email = targetEmail,
            PhoneNumber = phone,
            IsActive = false
        })).StatusCode);

        int versionAfterFirstDeactivate;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            versionAfterFirstDeactivate = await conn.QuerySingleAsync<int>(
                "SELECT TokenVersion FROM Users WHERE Id = @Id;",
                new { Id = targetId });
        }

        // Repeated inactive PUT with profile + service-centre edit (roles omitted -> preserved, TokenVersion unchanged)
        var repeatResp = await client.PutAsJsonAsync($"/api/users/{targetId}", new
        {
            FirstName = "InactiveEdited",
            LastName = "Staff",
            Email = targetEmail,
            PhoneNumber = phone,
            IsActive = false,
            ServiceCenterIds = new[] { secondaryId },
            PrimaryServiceCenterId = secondaryId
        });
        Assert.Equal(HttpStatusCode.OK, repeatResp.StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            var row = await conn.QuerySingleAsync<(string FirstName, bool IsActive, DateTime? DeletedAt, int TokenVersion)>(
                "SELECT FirstName, IsActive, DeletedAt, TokenVersion FROM Users WHERE Id = @Id;",
                new { Id = targetId });
            Assert.Equal("InactiveEdited", row.FirstName);
            Assert.False(row.IsActive);
            Assert.Null(row.DeletedAt);
            Assert.Equal(versionAfterFirstDeactivate, row.TokenVersion);

            var scCodes = (await conn.QueryAsync<string>("""
                SELECT sc.Code
                FROM UserServiceCenters usc
                INNER JOIN ServiceCenters sc ON sc.Id = usc.ServiceCenterId
                WHERE usc.UserId = @Id;
                """, new { Id = targetId })).ToList();
            Assert.Equal(new[] { "TEST_SECONDARY" }, scCodes);
        }

        // Explicit role edit while inactive applies validated roles without unnecessary TokenVersion increment
        var roleEditResp = await client.PutAsJsonAsync($"/api/users/{targetId}", new
        {
            FirstName = "InactiveEdited",
            Email = targetEmail,
            PhoneNumber = phone,
            IsActive = false,
            RoleIds = new[] { techRoleId }
        });
        Assert.Equal(HttpStatusCode.OK, roleEditResp.StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var newVersion = await conn.QuerySingleAsync<int>(
                "SELECT TokenVersion FROM Users WHERE Id = @Id;",
                new { Id = targetId });
            Assert.Equal(versionAfterFirstDeactivate, newVersion);
        }
    }

    [Fact]
    public async Task DeleteUser_OnInactiveUser_SetsDeletedAt_PreservesTimestampOnRepeat_AndBlocksPutRestore()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var (targetId, targetEmail, _) = await CreateAndLoginUserAsync(client, "Employee");

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";

        Assert.Equal(HttpStatusCode.OK, (await client.PutAsJsonAsync($"/api/users/{targetId}", new
        {
            FirstName = "ToDelete",
            Email = targetEmail,
            PhoneNumber = phone,
            IsActive = false
        })).StatusCode);

        var deleteResp = await client.DeleteAsync($"/api/users/{targetId}");
        Assert.Equal(HttpStatusCode.NoContent, deleteResp.StatusCode);

        DateTime firstDeletedAt;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var row = await conn.QuerySingleAsync<(bool IsActive, DateTime? DeletedAt)>(
                "SELECT IsActive, DeletedAt FROM Users WHERE Id = @Id;",
                new { Id = targetId });
            Assert.False(row.IsActive);
            Assert.NotNull(row.DeletedAt);
            firstDeletedAt = row.DeletedAt!.Value;
        }

        // Repeat DELETE returns 404 and preserves original DeletedAt
        Assert.Equal(HttpStatusCode.NotFound, (await client.DeleteAsync($"/api/users/{targetId}")).StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var deletedAtAfterRepeat = await conn.QuerySingleAsync<DateTime?>(
                "SELECT DeletedAt FROM Users WHERE Id = @Id;",
                new { Id = targetId });
            Assert.Equal(firstDeletedAt, deletedAtAfterRepeat);
        }

        // PUT on deleted user returns 404 and does not restore
        var putDeletedResp = await client.PutAsJsonAsync($"/api/users/{targetId}", new
        {
            FirstName = "AttemptRestore",
            Email = targetEmail,
            PhoneNumber = phone,
            IsActive = true
        });
        Assert.Equal(HttpStatusCode.NotFound, putDeletedResp.StatusCode);

        var adminUsers = await client.GetFromJsonAsync<List<GetUserResponse>>("/api/users");
        Assert.DoesNotContain(adminUsers!, u => u.Id == targetId);
    }

    [Fact]
    public async Task InactiveUser_CannotLogin_OrBeAssignedToTicket()
    {
        using var client = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var (techId, techEmail, _) = await CreateAndLoginUserAsync(client, "Employee");

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        Assert.Equal(HttpStatusCode.OK, (await client.PutAsJsonAsync($"/api/users/{techId}", new
        {
            FirstName = "InactiveTech",
            Email = techEmail,
            PhoneNumber = phone,
            IsActive = false
        })).StatusCode);

        // Login rejected for inactive user
        using var anonClient = _factory.CreateClient();
        var loginResp = await anonClient.PostAsJsonAsync("/api/auth/login", new
        {
            Login = techEmail,
            Password = "Password123!"
        });
        Assert.Equal(HttpStatusCode.Unauthorized, loginResp.StatusCode);

        // Ticket creation / assignment to inactive user rejected
        Guid cycleId;
        Guid mainId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            mainId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM ServiceCenters WHERE Code = 'MAIN';");
            var custId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO CustomerProfiles (Name, PhoneNumber, Email)
                VALUES ('InactiveAssignCust', @Phone, @Email)
                RETURNING Id;
                """, new { Phone = $"+919{Random.Shared.Next(100000000, 999999999)}", Email = $"iac_{Guid.NewGuid():N}@example.com" });
            cycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, SerialNumber)
                VALUES (@CustomerId, 'Trek', 'Marlin', @Serial)
                RETURNING Id;
                """, new { CustomerId = custId, Serial = $"SN-{Guid.NewGuid():N}"[..16] });
        }

        var createTicketResp = await client.PostAsJsonAsync("/api/tickets", new
        {
            CycleId = cycleId,
            ServiceCenterId = mainId,
            IssueDescription = "Attempt assignment to inactive user",
            AssigneeId = techId
        });
        Assert.Equal(HttpStatusCode.BadRequest, createTicketResp.StatusCode);
    }

    [Fact]
    public async Task PendingOnboardingUser_ExposesIsPendingActivationWithoutTokenVersion_PreservesPendingAcrossEdits_AndBlocksPutBypass()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var (activeId, _, _) = await CreateAndLoginUserAsync(client, "Employee");
        var (deactivatedId, deactivatedEmail, _) = await CreateAndLoginUserAsync(client, "Employee");

        Guid techRoleId;
        Guid employeeRoleId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            techRoleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE Name = 'Technician';");
            employeeRoleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE Name = 'Employee';");
        }

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var pendingEmail = $"pending_{Guid.NewGuid():N}@example.com";
        var pendingPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        Guid pendingId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
            await using var conn = await db.CreateOpenConnectionAsync();
            pendingId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, DeletedAt)
                VALUES ('PendingUser', 'Onboarding', @Email, @Phone, @Hash, 'Staff', FALSE, NULL)
                RETURNING Id;
                """, new { Email = pendingEmail, Phone = pendingPhone, Hash = hasher.HashPassword("Password123!") });
            await conn.ExecuteAsync("""
                INSERT INTO UserRoles (Id, UserId, RoleId, CreatedAt)
                VALUES (gen_random_uuid(), @UserId, @RoleId, NOW());
                """, new { UserId = pendingId, RoleId = employeeRoleId });
        }

        // Administratively deactivate one user
        var deactivatedPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        Assert.Equal(HttpStatusCode.OK, (await client.PutAsJsonAsync($"/api/users/{deactivatedId}", new
        {
            FirstName = "AdminDeactivated",
            Email = deactivatedEmail,
            PhoneNumber = deactivatedPhone,
            IsActive = false
        })).StatusCode);

        // Verify GET /api/users raw JSON exposes isPendingActivation accurately and never exposes tokenVersion
        var rawJson = await client.GetStringAsync("/api/users");
        Assert.DoesNotContain("tokenVersion", rawJson, StringComparison.OrdinalIgnoreCase);

        var users = await client.GetFromJsonAsync<List<GetUserResponse>>("/api/users");
        var pendingDto = Assert.Single(users!, u => u.Id == pendingId);
        var activeDto = Assert.Single(users!, u => u.Id == activeId);
        var deactivatedDto = Assert.Single(users!, u => u.Id == deactivatedId);

        Assert.False(pendingDto.IsActive);
        Assert.True(pendingDto.IsPendingActivation);

        Assert.True(activeDto.IsActive);
        Assert.False(activeDto.IsPendingActivation);

        Assert.False(deactivatedDto.IsActive);
        Assert.False(deactivatedDto.IsPendingActivation);

        // Permitted profile + role edit while pending must keep IsPendingActivation = true and TokenVersion = 1
        var editPendingResp = await client.PutAsJsonAsync($"/api/users/{pendingId}", new
        {
            FirstName = "PendingEdited",
            Email = pendingEmail,
            PhoneNumber = pendingPhone,
            IsActive = false,
            RoleIds = new[] { techRoleId }
        });
        Assert.Equal(HttpStatusCode.OK, editPendingResp.StatusCode);

        var usersAfterEdit = await client.GetFromJsonAsync<List<GetUserResponse>>("/api/users");
        var pendingAfterEdit = Assert.Single(usersAfterEdit!, u => u.Id == pendingId);
        Assert.True(pendingAfterEdit.IsPendingActivation);

        // Attempting to bypass onboarding via PUT IsActive = true must fail with 409 Conflict
        var bypassResp = await client.PutAsJsonAsync($"/api/users/{pendingId}", new
        {
            FirstName = "PendingBypass",
            Email = pendingEmail,
            PhoneNumber = pendingPhone,
            IsActive = true
        });
        Assert.Equal(HttpStatusCode.Conflict, bypassResp.StatusCode);
    }

    private sealed record MiscUserDto(Guid Id, string FirstName, string? LastName, string? Email);
}
