using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Cycle_App.Data;
using Cycle_App.Features.Customers.CreateCustomer;
using Cycle_App.Features.Cycles.CreateCycle;
using Cycle_App.Features.Tickets.CompleteTicket;
using Cycle_App.Features.Tickets.CreateTicket;
using CycleMaintenance.Features.Cycles.CreateCycle;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class TicketCompletionTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public TicketCompletionTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private sealed class FaultingCompletionTransactionHook : ICompletionTransactionHook
    {
        public Guid? TargetTicketId { get; set; }

        public void BeforeServiceHistoryInsert(Guid ticketId)
        {
            if (TargetTicketId == null || TargetTicketId == ticketId)
            {
                throw new InvalidOperationException("Simulated fault before ServiceHistory insert.");
            }
        }
    }

    private async Task<(Guid UserId, string Email, string Token)> CreateAndLoginUserAsync(
        HttpClient client,
        string roleName,
        bool assignMainCenter = true,
        string userType = "Staff")
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"cmp_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
            VALUES ('Comp', @LastName, @Email, @Phone, @Hash, @UserType, TRUE)
            RETURNING Id;
            """,
            new { LastName = unique, Email = email, Phone = phone, Hash = hash, UserType = userType });

        await conn.ExecuteAsync("""
            INSERT INTO UserRoles (UserId, RoleId)
            SELECT @UserId, Id FROM Roles WHERE Name = @RoleName;
            """,
            new { UserId = userId, RoleName = roleName });

        if (assignMainCenter)
        {
            await conn.ExecuteAsync("""
                INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary)
                SELECT @UserId, Id, TRUE FROM ServiceCenters WHERE Code = 'MAIN';
                """,
                new { UserId = userId });
        }

        var resp = await client.PostAsJsonAsync("/api/auth/login", new { Login = email, Password = password });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var payload = await resp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, email, payload!.AccessToken);
    }

    private async Task<Guid> GetStatusIdAsync(string name)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        return await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM Statuses WHERE Name = @Name AND IsActive = TRUE;",
            new { Name = name });
    }

    private async Task<Guid> GetDefaultPriorityIdAsync()
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        return await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM Priorities WHERE IsActive = TRUE ORDER BY Name LIMIT 1;");
    }

    private async Task<(Guid CustomerId, Guid CycleId, Guid TicketId)> CreateReadyForCollectionTicketAsync(
        HttpClient adminClient,
        Guid assigneeId,
        string brand = "Trek",
        string? serial = null)
    {
        var unique = Guid.NewGuid().ToString("N")[..8];
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var custResp = await adminClient.PostAsJsonAsync("/api/customers", new CreateCustomerRequest
        {
            Name = $"Cmp Cust {unique}",
            PhoneNumber = phone,
            Email = $"cmpcust_{unique}@example.com"
        });
        Assert.Equal(HttpStatusCode.OK, custResp.StatusCode);
        var cust = await custResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();

        var cycResp = await adminClient.PostAsJsonAsync("/api/cycles", new CreateCycleRequest
        {
            CustomerId = cust!.Id,
            Brand = brand,
            Model = $"Model-{unique}",
            SerialNumber = serial ?? $"SN-{unique}"
        });
        Assert.Equal(HttpStatusCode.OK, cycResp.StatusCode);
        var cyc = await cycResp.Content.ReadFromJsonAsync<CreateCycleResponse>();

        var assignedStatusId = await GetStatusIdAsync("Assigned");
        var inProgressStatusId = await GetStatusIdAsync("In Progress");
        var qualityCheckStatusId = await GetStatusIdAsync("Quality Check");
        var readyStatusId = await GetStatusIdAsync("Ready for Collection");
        var priorityId = await GetDefaultPriorityIdAsync();

        var tktResp = await adminClient.PostAsJsonAsync("/api/tickets", new CreateTicketRequest
        {
            CustomerId = cust.Id,
            CycleId = cyc!.Id,
            StatusId = assignedStatusId,
            PriorityId = priorityId,
            AssigneeId = assigneeId,
            ContactPhone = phone,
            Description = $"Full overhaul {unique}"
        });
        Assert.Equal(HttpStatusCode.OK, tktResp.StatusCode);
        var tkt = await tktResp.Content.ReadFromJsonAsync<CreateTicketResponse>();

        foreach (var nextStatus in new[] { inProgressStatusId, qualityCheckStatusId, readyStatusId })
        {
            var putResp = await adminClient.PutAsJsonAsync($"/api/tickets/{tkt!.Id}", new { StatusId = nextStatus });
            Assert.Equal(HttpStatusCode.OK, putResp.StatusCode);
        }

        return (cust.Id, cyc.Id, tkt!.Id);
    }

    [Fact]
    public async Task CompleteTicket_ByAdmin_FromReadyForCollection_SucceedsAndCreatesImmutableSnapshot()
    {
        var adminClient = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        var (techId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var uniqueSerial = $"SN-CMP-{Guid.NewGuid().ToString("N")[..8]}";
        var (custId, cycId, ticketId) = await CreateReadyForCollectionTicketAsync(adminClient, techId, "Giant", uniqueSerial);

        var resp = await adminClient.PostAsJsonAsync($"/api/tickets/{ticketId}/complete", new CompleteTicketRequest
        {
            FinalAmount = 1499.50m,
            Diagnosis = "Worn drivetrain and loose headset",
            WorkPerformed = "Replaced chain, cassette, and adjusted headset",
            CompletionNotes = "Test ridden 2km"
        });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var result = await resp.Content.ReadFromJsonAsync<CompleteTicketResponse>();
        Assert.NotNull(result);
        Assert.Equal(ticketId, result.TicketId);
        Assert.Equal("Completed", result.Status);
        Assert.Equal(1499.50m, result.FinalAmount);
        Assert.Equal(adminId, result.CompletedBy);
        Assert.True(result.IsLocked);
        Assert.NotEqual(Guid.Empty, result.ServiceHistoryId);

        // Verify database state: ticket locked, 1 completion status history, ServiceHistory snapshot populated.
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            var ticketRow = await conn.QuerySingleAsync<(bool IsLocked, decimal FinalAmount, Guid CompletedBy, DateTime CompletedAt)>(
                "SELECT IsLocked, FinalAmount, CompletedBy, CompletedAt FROM Tickets WHERE Id = @Id;",
                new { Id = ticketId });
            Assert.True(ticketRow.IsLocked);
            Assert.Equal(1499.50m, ticketRow.FinalAmount);
            Assert.Equal(adminId, ticketRow.CompletedBy);

            var historyCount = await conn.QuerySingleAsync<int>(
                "SELECT COUNT(*) FROM TicketStatusHistory WHERE TicketId = @TicketId AND NewStatusId = @CompletedStatusId;",
                new { TicketId = ticketId, CompletedStatusId = result.StatusId });
            Assert.Equal(1, historyCount);

            var sh = await conn.QuerySingleAsync("""
                SELECT TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
                       ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
                       CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber,
                       TechnicianName, CompletedByName
                FROM ServiceHistory WHERE Id = @Id;
                """,
                new { Id = result.ServiceHistoryId });
            Assert.Equal(ticketId, (Guid)sh.ticketid);
            Assert.Equal(cycId, (Guid)sh.cycleid);
            Assert.Equal(custId, (Guid)sh.customerid);
            Assert.Equal(techId, (Guid)sh.technicianid);
            Assert.Equal(adminId, (Guid)sh.completedby);
            Assert.Equal(1499.50m, (decimal)sh.finalamount);
            Assert.Equal("Giant", (string)sh.cyclebrand);
            Assert.Equal(uniqueSerial, (string)sh.cycleserialnumber);
            Assert.False(string.IsNullOrWhiteSpace((string)sh.customername));
            Assert.False(string.IsNullOrWhiteSpace((string)sh.technicianname));
            Assert.False(string.IsNullOrWhiteSpace((string)sh.completedbyname));
        }

        // Mutate live customer, cycle, and user names and verify ServiceHistory snapshot remains immutable.
        string originalCustomerName;
        string originalCycleModel;
        string originalCompletedByName;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var before = await conn.QuerySingleAsync<(string CustomerName, string CycleModel, string CompletedByName)>(
                "SELECT CustomerName, CycleModel, CompletedByName FROM ServiceHistory WHERE Id = @Id;",
                new { Id = result.ServiceHistoryId });
            originalCustomerName = before.CustomerName;
            originalCycleModel = before.CycleModel;
            originalCompletedByName = before.CompletedByName;
        }

        var custPut = await adminClient.PutAsJsonAsync($"/api/customers/{custId}", new
        {
            Name = "Renamed Customer After Completion",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}"
        });
        Assert.Equal(HttpStatusCode.OK, custPut.StatusCode);

        var cycPut = await adminClient.PutAsJsonAsync($"/api/cycles/{cycId}", new { Brand = "Specialized", Model = "Renamed-Model", SerialNumber = $"SN-RENAMED-{Guid.NewGuid().ToString("N")[..8]}" });
        Assert.Equal(HttpStatusCode.OK, cycPut.StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var after = await conn.QuerySingleAsync<(string CustomerName, string CycleModel, string CompletedByName, string CycleBrand, string CycleSerialNumber)>(
                "SELECT CustomerName, CycleModel, CompletedByName, CycleBrand, CycleSerialNumber FROM ServiceHistory WHERE Id = @Id;",
                new { Id = result.ServiceHistoryId });
            Assert.Equal(originalCustomerName, after.CustomerName);
            Assert.Equal(originalCycleModel, after.CycleModel);
            Assert.Equal(originalCompletedByName, after.CompletedByName);
            Assert.Equal("Giant", after.CycleBrand);
            Assert.Equal(uniqueSerial, after.CycleSerialNumber);
        }

        // Duplicate completion, PUT update, and cancel must all be rejected with 409 Conflict.
        var dupResp = await adminClient.PostAsJsonAsync($"/api/tickets/{ticketId}/complete", new CompleteTicketRequest { FinalAmount = 100m });
        Assert.Equal(HttpStatusCode.Conflict, dupResp.StatusCode);

        var putLocked = await adminClient.PutAsJsonAsync($"/api/tickets/{ticketId}", new { Description = "Attempt edit" });
        Assert.Equal(HttpStatusCode.Conflict, putLocked.StatusCode);

        var cancelLocked = await adminClient.PostAsJsonAsync($"/api/tickets/{ticketId}/cancel", new { CancellationReason = "Attempt cancel" });
        Assert.Equal(HttpStatusCode.Conflict, cancelLocked.StatusCode);
    }

    [Fact]
    public async Task CompleteTicket_ByAssignedTechnician_WithZeroAndMaxAmount_Succeeds()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var techClient = _factory.CreateClient();
        var (techId, _, techToken) = await CreateAndLoginUserAsync(techClient, "Technician");
        techClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techToken);

        var (_, _, zeroTicketId) = await CreateReadyForCollectionTicketAsync(adminClient, techId);
        var zeroResp = await techClient.PostAsJsonAsync($"/api/tickets/{zeroTicketId}/complete", new CompleteTicketRequest
        {
            FinalAmount = 0.00m
        });
        Assert.Equal(HttpStatusCode.OK, zeroResp.StatusCode);
        var zeroPayload = await zeroResp.Content.ReadFromJsonAsync<CompleteTicketResponse>();
        Assert.Equal(0.00m, zeroPayload!.FinalAmount);
        Assert.Equal(techId, zeroPayload.CompletedBy);

        var (_, _, maxTicketId) = await CreateReadyForCollectionTicketAsync(adminClient, techId);
        var maxResp = await techClient.PostAsJsonAsync($"/api/tickets/{maxTicketId}/complete", new CompleteTicketRequest
        {
            FinalAmount = 9999999999.99m,
            Diagnosis = "Full custom build"
        });
        Assert.Equal(HttpStatusCode.OK, maxResp.StatusCode);
        var maxPayload = await maxResp.Content.ReadFromJsonAsync<CompleteTicketResponse>();
        Assert.Equal(9999999999.99m, maxPayload!.FinalAmount);
    }

    [Fact]
    public async Task CompleteTicket_LegacyCycleWithNullBrandAndSerial_PreservesNullSnapshots()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        var (techId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Insert a legacy cycle with NULL Brand and NULL SerialNumber directly in DB.
        Guid custId;
        Guid legacyCycleId;
        var legacyPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var unique = Guid.NewGuid().ToString("N")[..8];
            custId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO CustomerProfiles (Name, PhoneNumber)
                VALUES (@Name, @Phone)
                RETURNING Id;
                """,
                new { Name = $"Legacy Cust {unique}", Phone = legacyPhone });
            legacyCycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, SerialNumber)
                VALUES (@CustomerId, NULL, @Model, NULL)
                RETURNING Id;
                """,
                new { CustomerId = custId, Model = $"Legacy-Model-{unique}" });
        }

        var assignedStatusId = await GetStatusIdAsync("Assigned");
        var inProgressStatusId = await GetStatusIdAsync("In Progress");
        var qualityCheckStatusId = await GetStatusIdAsync("Quality Check");
        var readyStatusId = await GetStatusIdAsync("Ready for Collection");
        var priorityId = await GetDefaultPriorityIdAsync();

        var tktResp = await adminClient.PostAsJsonAsync("/api/tickets", new CreateTicketRequest
        {
            CustomerId = custId,
            CycleId = legacyCycleId,
            StatusId = assignedStatusId,
            PriorityId = priorityId,
            AssigneeId = techId,
            ContactPhone = legacyPhone,
            Description = "Legacy bicycle tune-up"
        });
        Assert.Equal(HttpStatusCode.OK, tktResp.StatusCode);
        var tkt = await tktResp.Content.ReadFromJsonAsync<CreateTicketResponse>();

        foreach (var nextStatus in new[] { inProgressStatusId, qualityCheckStatusId, readyStatusId })
        {
            var putResp = await adminClient.PutAsJsonAsync($"/api/tickets/{tkt!.Id}", new { StatusId = nextStatus });
            Assert.Equal(HttpStatusCode.OK, putResp.StatusCode);
        }

        var cmpResp = await adminClient.PostAsJsonAsync($"/api/tickets/{tkt!.Id}/complete", new CompleteTicketRequest
        {
            FinalAmount = 250m
        });
        Assert.Equal(HttpStatusCode.OK, cmpResp.StatusCode);
        var cmp = await cmpResp.Content.ReadFromJsonAsync<CompleteTicketResponse>();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var row = await conn.QuerySingleAsync<(string? CycleBrand, string? CycleSerialNumber)>(
                "SELECT CycleBrand, CycleSerialNumber FROM ServiceHistory WHERE Id = @Id;",
                new { Id = cmp!.ServiceHistoryId });
            Assert.Null(row.CycleBrand);
            Assert.Null(row.CycleSerialNumber);
        }
    }

    [Fact]
    public async Task CompleteTicket_ValidationAndOverposting_RejectsInvalidAmountsAndIgnoresServerFields()
    {
        var adminClient = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        var (techId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var (_, _, ticketId) = await CreateReadyForCollectionTicketAsync(adminClient, techId);

        // Missing FinalAmount
        var missingResp = await adminClient.PostAsJsonAsync($"/api/tickets/{ticketId}/complete", new { Diagnosis = "No amount" });
        Assert.Equal(HttpStatusCode.BadRequest, missingResp.StatusCode);

        // Negative FinalAmount
        var negResp = await adminClient.PostAsJsonAsync($"/api/tickets/{ticketId}/complete", new CompleteTicketRequest { FinalAmount = -0.01m });
        Assert.Equal(HttpStatusCode.BadRequest, negResp.StatusCode);

        // Overflow FinalAmount
        var overflowResp = await adminClient.PostAsJsonAsync($"/api/tickets/{ticketId}/complete", new CompleteTicketRequest { FinalAmount = 10000000000.00m });
        Assert.Equal(HttpStatusCode.BadRequest, overflowResp.StatusCode);

        // More than 2 decimal places
        var precisionResp = await adminClient.PostAsJsonAsync($"/api/tickets/{ticketId}/complete", new CompleteTicketRequest { FinalAmount = 10.123m });
        Assert.Equal(HttpStatusCode.BadRequest, precisionResp.StatusCode);

        // Overposting server-owned fields must be ignored; actor remains adminId and IsLocked becomes true.
        var forgedUserId = Guid.NewGuid();
        var overpostResp = await adminClient.PostAsJsonAsync($"/api/tickets/{ticketId}/complete", new
        {
            FinalAmount = 500.00m,
            CompletedBy = forgedUserId,
            CompletedAt = new DateTime(2000, 1, 1, 0, 0, 0, DateTimeKind.Utc),
            IsLocked = false,
            StatusId = Guid.NewGuid(),
            ServiceHistoryId = Guid.NewGuid()
        });
        Assert.Equal(HttpStatusCode.OK, overpostResp.StatusCode);
        var payload = await overpostResp.Content.ReadFromJsonAsync<CompleteTicketResponse>();
        Assert.Equal(adminId, payload!.CompletedBy);
        Assert.True(payload.IsLocked);
        Assert.True(payload.CompletedAt.Year >= 2026);
    }

    [Fact]
    public async Task CompleteTicket_AuthorizationAndNonReadyStatuses_AreRejected()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        var (assignedTechId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var otherEmpClient = _factory.CreateClient();
        var (_, _, otherEmpToken) = await CreateAndLoginUserAsync(otherEmpClient, "Employee");
        otherEmpClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", otherEmpToken);

        var custClient = _factory.CreateClient();
        var (_, _, custToken) = await CreateAndLoginUserAsync(custClient, "Customer", assignMainCenter: false, userType: "Customer");
        custClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", custToken);

        var anonClient = _factory.CreateClient();

        var (_, _, readyTicketId) = await CreateReadyForCollectionTicketAsync(adminClient, assignedTechId);

        var anonResp = await anonClient.PostAsJsonAsync($"/api/tickets/{readyTicketId}/complete", new CompleteTicketRequest { FinalAmount = 100m });
        Assert.Equal(HttpStatusCode.Unauthorized, anonResp.StatusCode);

        var custResp = await custClient.PostAsJsonAsync($"/api/tickets/{readyTicketId}/complete", new CompleteTicketRequest { FinalAmount = 100m });
        Assert.Equal(HttpStatusCode.Forbidden, custResp.StatusCode);

        var unassignedEmpResp = await otherEmpClient.PostAsJsonAsync($"/api/tickets/{readyTicketId}/complete", new CompleteTicketRequest { FinalAmount = 100m });
        Assert.Equal(HttpStatusCode.Forbidden, unassignedEmpResp.StatusCode);

        // Missing ticket -> 404
        var notFoundResp = await adminClient.PostAsJsonAsync($"/api/tickets/{Guid.NewGuid()}/complete", new CompleteTicketRequest { FinalAmount = 100m });
        Assert.Equal(HttpStatusCode.NotFound, notFoundResp.StatusCode);

        // Non-Ready for Collection statuses -> 409 Conflict
        var unique = Guid.NewGuid().ToString("N")[..8];
        var nrPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var cResp = await adminClient.PostAsJsonAsync("/api/customers", new CreateCustomerRequest
        {
            Name = $"NonReady {unique}",
            PhoneNumber = nrPhone
        });
        Assert.Equal(HttpStatusCode.OK, cResp.StatusCode);
        var cust = await cResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();
        var cyResp = await adminClient.PostAsJsonAsync("/api/cycles", new CreateCycleRequest
        {
            CustomerId = cust!.Id,
            Brand = "Scott",
            Model = "Scale",
            SerialNumber = $"SN-NR-{unique}"
        });
        Assert.Equal(HttpStatusCode.OK, cyResp.StatusCode);
        var cyc = await cyResp.Content.ReadFromJsonAsync<CreateCycleResponse>();
        var priorityId = await GetDefaultPriorityIdAsync();

        // New ticket (unassigned)
        var newTktResp = await adminClient.PostAsJsonAsync("/api/tickets", new CreateTicketRequest
        {
            CustomerId = cust.Id,
            CycleId = cyc!.Id,
            PriorityId = priorityId,
            ContactPhone = nrPhone,
            Description = "Not ready new"
        });
        Assert.Equal(HttpStatusCode.OK, newTktResp.StatusCode);
        var newTkt = await newTktResp.Content.ReadFromJsonAsync<CreateTicketResponse>();
        var newCmp = await adminClient.PostAsJsonAsync($"/api/tickets/{newTkt!.Id}/complete", new CompleteTicketRequest { FinalAmount = 50m });
        Assert.Equal(HttpStatusCode.Conflict, newCmp.StatusCode);

        // Assigned -> In Progress -> On Hold -> Quality Check (all must fail with 409)
        var assignedId = await GetStatusIdAsync("Assigned");
        var inProgressId = await GetStatusIdAsync("In Progress");
        var onHoldId = await GetStatusIdAsync("On Hold");
        var qcId = await GetStatusIdAsync("Quality Check");

        await adminClient.PutAsJsonAsync($"/api/tickets/{newTkt.Id}", new { StatusId = assignedId, AssigneeId = assignedTechId });
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PostAsJsonAsync($"/api/tickets/{newTkt.Id}/complete", new CompleteTicketRequest { FinalAmount = 50m })).StatusCode);

        await adminClient.PutAsJsonAsync($"/api/tickets/{newTkt.Id}", new { StatusId = inProgressId });
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PostAsJsonAsync($"/api/tickets/{newTkt.Id}/complete", new CompleteTicketRequest { FinalAmount = 50m })).StatusCode);

        await adminClient.PutAsJsonAsync($"/api/tickets/{newTkt.Id}", new { StatusId = onHoldId });
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PostAsJsonAsync($"/api/tickets/{newTkt.Id}/complete", new CompleteTicketRequest { FinalAmount = 50m })).StatusCode);

        await adminClient.PutAsJsonAsync($"/api/tickets/{newTkt.Id}", new { StatusId = inProgressId });
        await adminClient.PutAsJsonAsync($"/api/tickets/{newTkt.Id}", new { StatusId = qcId });
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PostAsJsonAsync($"/api/tickets/{newTkt.Id}/complete", new CompleteTicketRequest { FinalAmount = 50m })).StatusCode);
    }

    [Fact]
    public async Task CompleteTicket_FaultBeforeServiceHistoryInsert_RollsBackTicketCompletionAtomically()
    {
        var faultHook = new FaultingCompletionTransactionHook();
        using var faultFactory = _factory.WithWebHostBuilder(builder =>
        {
            builder.ConfigureServices(services =>
            {
                services.AddSingleton<ICompletionTransactionHook>(faultHook);
            });
        });

        var adminClient = faultFactory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        var (techId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var (_, _, ticketId) = await CreateReadyForCollectionTicketAsync(adminClient, techId);
        faultHook.TargetTicketId = ticketId;

        var resp = await adminClient.PostAsJsonAsync($"/api/tickets/{ticketId}/complete", new CompleteTicketRequest
        {
            FinalAmount = 750.00m,
            Diagnosis = "Should roll back"
        });
        Assert.Equal(HttpStatusCode.InternalServerError, resp.StatusCode);

        // Verify full transaction rollback: Tickets remains unlocked & Ready for Collection, 0 ServiceHistory rows, 0 Completed history rows.
        using var scope = faultFactory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var readyStatusId = await GetStatusIdAsync("Ready for Collection");
        var completedStatusId = await GetStatusIdAsync("Completed");

        var ticketState = await conn.QuerySingleAsync<(Guid StatusId, bool IsLocked, decimal? FinalAmount, DateTime? CompletedAt, Guid? CompletedBy)>(
            "SELECT StatusId, IsLocked, FinalAmount, CompletedAt, CompletedBy FROM Tickets WHERE Id = @Id;",
            new { Id = ticketId });
        Assert.Equal(readyStatusId, ticketState.StatusId);
        Assert.False(ticketState.IsLocked);
        Assert.Null(ticketState.FinalAmount);
        Assert.Null(ticketState.CompletedAt);
        Assert.Null(ticketState.CompletedBy);

        var shCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM ServiceHistory WHERE TicketId = @TicketId;",
            new { TicketId = ticketId });
        Assert.Equal(0, shCount);

        var completedHistCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM TicketStatusHistory WHERE TicketId = @TicketId AND NewStatusId = @CompletedStatusId;",
            new { TicketId = ticketId, CompletedStatusId = completedStatusId });
        Assert.Equal(0, completedHistCount);
    }

    [Fact]
    public async Task CompleteTicket_ConcurrentCompleteVsCompleteAndCancel_AllowsOnlyOneWinner()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        var (techId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Race 1: Concurrent complete vs complete
        var (_, _, tktRace1) = await CreateReadyForCollectionTicketAsync(adminClient, techId);
        var clientA = _factory.CreateClient();
        var clientB = _factory.CreateClient();
        clientA.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        clientB.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var gate1 = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var t1 = Task.Run(async () =>
        {
            await gate1.Task;
            return await clientA.PostAsJsonAsync($"/api/tickets/{tktRace1}/complete", new CompleteTicketRequest { FinalAmount = 300m });
        });
        var t2 = Task.Run(async () =>
        {
            await gate1.Task;
            return await clientB.PostAsJsonAsync($"/api/tickets/{tktRace1}/complete", new CompleteTicketRequest { FinalAmount = 400m });
        });
        gate1.SetResult();
        var res1 = await Task.WhenAll(t1, t2);
        Assert.Single(res1, r => r.StatusCode == HttpStatusCode.OK);
        Assert.Single(res1, r => r.StatusCode == HttpStatusCode.Conflict);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var shCount = await conn.QuerySingleAsync<int>(
                "SELECT COUNT(*) FROM ServiceHistory WHERE TicketId = @Id;",
                new { Id = tktRace1 });
            Assert.Equal(1, shCount);
        }

        // Race 2: Concurrent complete vs cancel
        var (_, _, tktRace2) = await CreateReadyForCollectionTicketAsync(adminClient, techId);
        var gate2 = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var c1 = Task.Run(async () =>
        {
            await gate2.Task;
            return await clientA.PostAsJsonAsync($"/api/tickets/{tktRace2}/complete", new CompleteTicketRequest { FinalAmount = 350m });
        });
        var c2 = Task.Run(async () =>
        {
            await gate2.Task;
            return await clientB.PostAsJsonAsync($"/api/tickets/{tktRace2}/cancel", new { CancellationReason = "Concurrent cancel" });
        });
        gate2.SetResult();
        var res2 = await Task.WhenAll(c1, c2);
        Assert.Single(res2, r => r.StatusCode == HttpStatusCode.OK);
        Assert.Single(res2, r => r.StatusCode == HttpStatusCode.Conflict);
    }
}
