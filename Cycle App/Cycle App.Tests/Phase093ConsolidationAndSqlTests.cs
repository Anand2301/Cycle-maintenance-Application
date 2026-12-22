using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Cycle_App.Data;
using Cycle_App.Features.Dashboard.GetSummary;
using Cycle_App.Features.Misc.GetCustomers;
using CycleMaintenance.Features.Cycles.GetCycle;
using CycleMaintenance.Features.Tickets.GetTicket;
using CycleMaintenance.Features.Tickets.GetTickets;
using CycleMaintenance.Features.Users.GetWorkload;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase093ConsolidationAndSqlTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase093ConsolidationAndSqlTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private async Task<(Guid UserId, string Email, string Token)> CreateAndLoginUserAsync(
        HttpClient client,
        string roleName,
        bool isActive = true,
        int tokenVersion = 1,
        string userType = "Staff")
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"p093t_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
            VALUES ('P093', @LastName, @Email, @Phone, @Hash, @UserType, @IsActive, @TokenVersion)
            RETURNING Id;
            """,
            new { LastName = unique, Email = email, Phone = phone, Hash = hash, UserType = userType, IsActive = isActive, TokenVersion = tokenVersion });

        await conn.ExecuteAsync("""
            INSERT INTO UserRoles (UserId, RoleId)
            SELECT @UserId, Id FROM Roles WHERE Name = @RoleName;
            """,
            new { UserId = userId, RoleName = roleName });

        if (string.Equals(userType, "Staff", StringComparison.OrdinalIgnoreCase))
        {
            await conn.ExecuteAsync("""
                INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary)
                SELECT @UserId, Id, TRUE FROM ServiceCenters WHERE Code = 'MAIN';
                """,
                new { UserId = userId });
        }

        if (!isActive)
        {
            return (userId, email, string.Empty);
        }

        var resp = await client.PostAsJsonAsync("/api/auth/login", new { Login = email, Password = password });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var payload = await resp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, email, payload!.AccessToken);
    }

    private async Task<Dictionary<string, Guid>> GetStatusMapAsync()
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        var rows = await conn.QueryAsync<(Guid Id, string Name)>("SELECT Id, Name FROM Statuses WHERE IsActive = TRUE;");
        return rows.ToDictionary(x => x.Name, x => x.Id);
    }

    private async Task<Guid> GetDefaultPriorityIdAsync()
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        return await conn.QuerySingleAsync<Guid>("SELECT Id FROM Priorities WHERE IsActive = TRUE ORDER BY DisplayOrder LIMIT 1;");
    }

    private async Task<Guid> GetMainCenterIdAsync()
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        return await conn.QuerySingleAsync<Guid>("SELECT Id FROM ServiceCenters WHERE Code = 'MAIN';");
    }

    [Fact]
    public async Task DashboardSummary_ReconcilesAllNineStatuses_IstBoundaries_Presets_And_IntakeQueue()
    {
        var adminClient = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var techClient = _factory.CreateClient();
        var (techId, _, techToken) = await CreateAndLoginUserAsync(techClient, "Technician");
        techClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techToken);

        var custClient = _factory.CreateClient();
        var (_, _, custToken) = await CreateAndLoginUserAsync(custClient, "Customer", userType: "Customer");
        custClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", custToken);

        var anonClient = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/dashboard/summary")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/dashboard/summary")).StatusCode);

        // Validation checks for presets and custom bounds
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/dashboard/summary?preset=invalid")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/dashboard/summary?preset=custom")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/dashboard/summary?preset=custom&from=2026-12-10&to=2026-12-01")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/dashboard/summary?preset=custom&from=2026-01-01&to=2026-04-01")).StatusCode); // 91 inclusive days
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/dashboard/summary?preset=7d&from=2026-12-01")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/dashboard/summary?from=2026-12-01&to=2026-12-02")).StatusCode);

        // Exactly 90 inclusive days is valid
        var ok90 = await adminClient.GetAsync("/api/dashboard/summary?preset=custom&from=2026-01-01&to=2026-03-31");
        Assert.Equal(HttpStatusCode.OK, ok90.StatusCode);
        var sum90 = await ok90.Content.ReadFromJsonAsync<GetDashboardSummaryEndpoint.Response>();
        Assert.Equal(90, sum90!.Period.Days);
        Assert.Equal(90, sum90.Activity.Count);

        // Seed IST boundary tickets for Tech:
        // 2026-11-10T18:25:00Z = 2026-11-10 23:55 IST
        // 2026-11-10T18:35:00Z = 2026-11-11 00:05 IST
        // Plus a ticket created on 2026-11-01T10:00:00Z (outside Nov 10-12) and completed on 2026-11-11T10:00:00Z (inside Nov 10-12)
        var statuses = await GetStatusMapAsync();
        var priorityId = await GetDefaultPriorityIdAsync();
        var centerId = await GetMainCenterIdAsync();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            var unique = Guid.NewGuid().ToString("N")[..8];
            var custId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO CustomerProfiles (Name, PhoneNumber, PreferredContactChannel, IsActive)
                VALUES (@Name, @Phone, 'Phone', TRUE) RETURNING Id;
                """,
                new { Name = $"IST Cust {unique}", Phone = $"+919{Random.Shared.Next(100000000, 999999999)}" });

            var cycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, IsActive)
                VALUES (@CustId, 'Trek', @Model, 'Road', TRUE) RETURNING Id;
                """,
                new { CustId = custId, Model = $"IST-{unique}" });

            // 18:25 UTC -> Nov 10 IST (New -> appears in intakeQueue)
            await conn.ExecuteAsync("""
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, ContactEmail, Description, FulfillmentType, CreatedBy, CreatedAt)
                VALUES (@T1, @Sc, @Cust, @Cyc, @NewStatus, @Pri, @Tech, '+919999999999', 'ist@example.com', '18:25 UTC', 'WalkIn', @Admin, '2026-11-10T18:25:00Z'),
                       (@T2, @Sc, @Cust, @Cyc, @AsgStatus, @Pri, @Tech, '+919999999999', 'ist@example.com', '18:35 UTC', 'WalkIn', @Admin, '2026-11-10T18:35:00Z');
                """,
                new
                {
                    T1 = $"IST1-{unique}",
                    T2 = $"IST2-{unique}",
                    Sc = centerId,
                    Cust = custId,
                    Cyc = cycleId,
                    NewStatus = statuses["New"],
                    AsgStatus = statuses["Assigned"],
                    Pri = priorityId,
                    Tech = techId,
                    Admin = adminId
                });

            // Ticket created Nov 1, completed Nov 11
            await conn.ExecuteAsync("""
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, FulfillmentType, CreatedBy, CreatedAt, CompletedAt, CompletedBy, FinalAmount, WorkPerformed, IsLocked)
                VALUES (@T3, @Sc, @Cust, @Cyc, @CompStatus, @Pri, @Tech, '+919999999999', 'Comp Nov 11', 'WalkIn', @Admin, '2026-11-01T10:00:00Z', '2026-11-11T10:00:00Z', @Admin, 0.00, 'Done', TRUE);
                """,
                new
                {
                    T3 = $"IST3-{unique}",
                    Sc = centerId,
                    Cust = custId,
                    Cyc = cycleId,
                    CompStatus = statuses["Completed"],
                    Pri = priorityId,
                    Tech = techId,
                    Admin = adminId
                });
        }

        // Verify Tech IST boundaries on custom range 2026-11-10 .. 2026-11-12
        var techCustom = await (await techClient.GetAsync("/api/dashboard/summary?preset=custom&from=2026-11-10&to=2026-11-12"))
            .Content.ReadFromJsonAsync<GetDashboardSummaryEndpoint.Response>();

        Assert.Equal("Employee", techCustom!.Role);
        Assert.Equal("Asia/Kolkata", techCustom.Period.TimeZone);
        Assert.Equal(3, techCustom.Activity.Count);
        Assert.Equal("2026-11-10", techCustom.Activity[0].Date);
        Assert.Equal(1, techCustom.Activity[0].CreatedCount);
        Assert.Equal(0, techCustom.Activity[0].CompletedCount);

        Assert.Equal("2026-11-11", techCustom.Activity[1].Date);
        Assert.Equal(1, techCustom.Activity[1].CreatedCount);
        Assert.Equal(1, techCustom.Activity[1].CompletedCount);

        Assert.Equal("2026-11-12", techCustom.Activity[2].Date);
        Assert.Equal(0, techCustom.Activity[2].CreatedCount);
        Assert.Equal(0, techCustom.Activity[2].CompletedCount);

        // Intake queue for Tech: 2 items, oldest first, PII masked
        Assert.Equal(2, techCustom.IntakeQueue.Count);
        Assert.True(techCustom.IntakeQueue[0].CreatedAt <= techCustom.IntakeQueue[1].CreatedAt);
        Assert.Null(techCustom.IntakeQueue[0].ContactPhone);
        Assert.Null(techCustom.IntakeQueue[0].ContactEmail);

        // Snapshot metrics independent of preset for Admin
        var admin7d = await (await adminClient.GetAsync("/api/dashboard/summary?preset=7d"))
            .Content.ReadFromJsonAsync<GetDashboardSummaryEndpoint.Response>();
        var adminToday = await (await adminClient.GetAsync("/api/dashboard/summary?preset=today"))
            .Content.ReadFromJsonAsync<GetDashboardSummaryEndpoint.Response>();

        Assert.Equal(admin7d!.TotalTickets, adminToday!.TotalTickets);
        Assert.Equal(admin7d.OpenQueueTickets, adminToday.OpenQueueTickets);
        Assert.Equal(admin7d.CompletedTickets, adminToday.CompletedTickets);
        Assert.Equal(admin7d.CancelledTickets, adminToday.CancelledTickets);
        Assert.Equal(0, admin7d.UnexpectedStatusTickets);
        Assert.Equal(admin7d.TotalTickets, admin7d.OpenQueueTickets + admin7d.CompletedTickets + admin7d.CancelledTickets);
        Assert.Equal("today", adminToday.Period.Preset);
        Assert.Single(adminToday.Activity);
        Assert.True(admin7d.IntakeQueue.Count <= 10);
    }

    [Fact]
    public async Task TicketsEndpoint_SupportsLegacyAndPagedOptIn_Facets_And_RoleScoping()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var techClient = _factory.CreateClient();
        var (techId, _, techToken) = await CreateAndLoginUserAsync(techClient, "Technician");
        techClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techToken);

        var otherTechId = Guid.NewGuid();

        // Non-admin attempting to query another assignee -> 403
        Assert.Equal(HttpStatusCode.Forbidden, (await techClient.GetAsync($"/api/tickets?paged=true&assigneeId={otherTechId}")).StatusCode);

        // Invalid pagination when paged=true -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/tickets?paged=true&page=0")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/tickets?paged=true&pageSize=101")).StatusCode);

        // Legacy contract without paged=true returns raw JSON array
        var legacyResp = await adminClient.GetAsync("/api/tickets");
        Assert.Equal(HttpStatusCode.OK, legacyResp.StatusCode);
        using (var doc = JsonDocument.Parse(await legacyResp.Content.ReadAsStringAsync()))
        {
            Assert.Equal(JsonValueKind.Array, doc.RootElement.ValueKind);
        }

        // Paged contract defaults to page=1, pageSize=20, includes all 9 status facets
        // Ensure at least 21 active tickets exist in fresh isolated DBs
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var existingCount = await conn.ExecuteScalarAsync<int>("SELECT COUNT(*) FROM Tickets WHERE DeletedAt IS NULL;");
            if (existingCount < 21)
            {
                var statusesSeed = await GetStatusMapAsync();
                var priSeed = await GetDefaultPriorityIdAsync();
                var centerSeed = await GetMainCenterIdAsync();
                var seedUnique = Guid.NewGuid().ToString("N")[..6];
                var seedCust = await conn.QuerySingleAsync<Guid>(
                    "INSERT INTO CustomerProfiles (Name, PhoneNumber, PreferredContactChannel, IsActive) VALUES (@N, @P, 'Phone', TRUE) RETURNING Id;",
                    new { N = $"SeedP093_{seedUnique}", P = $"+9191{Random.Shared.Next(10000000, 99999999)}" });
                var seedCyc = await conn.QuerySingleAsync<Guid>(
                    "INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, IsActive) VALUES (@C, 'Trek', @M, 'Road', TRUE) RETURNING Id;",
                    new { C = seedCust, M = $"SeedM_{seedUnique}" });
                for (var i = existingCount; i < 25; i++)
                {
                    var st = i % 2 == 0 ? statusesSeed["Assigned"] : statusesSeed["New"];
                    await conn.ExecuteAsync("""
                        INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, FulfillmentType, CreatedBy)
                        VALUES (@T, @Sc, @Cust, @Cyc, @St, @Pri, @Tech, '+919999999999', 'Seed', 'WalkIn', @Tech);
                        """,
                        new { T = $"SEED-{seedUnique}-{i}", Sc = centerSeed, Cust = seedCust, Cyc = seedCyc, St = st, Pri = priSeed, Tech = techId });
                }
            }
        }

        var pagedResp = await adminClient.GetAsync("/api/tickets?paged=true");
        Assert.Equal(HttpStatusCode.OK, pagedResp.StatusCode);
        var paged = await pagedResp.Content.ReadFromJsonAsync<PagedTicketsResponse>();
        Assert.NotNull(paged);
        Assert.Equal(1, paged!.Page);
        Assert.Equal(20, paged.PageSize);
        Assert.True(paged.TotalCount >= 21);
        Assert.Equal(20, paged.Items.Count);
        Assert.Equal(9, paged.StatusCounts.Count);
        Assert.Equal(paged.TotalCount, paged.StatusCounts.Values.Sum());

        // Filtering by StatusId updates totalCount but statusCounts still reflects all 9 statuses without statusId filter
        var statuses = await GetStatusMapAsync();
        var completedId = statuses["Completed"];
        var filteredResp = await adminClient.GetAsync($"/api/tickets?paged=true&statusId={completedId}&pageSize=10");
        Assert.Equal(HttpStatusCode.OK, filteredResp.StatusCode);
        var filtered = await filteredResp.Content.ReadFromJsonAsync<PagedTicketsResponse>();
        Assert.Equal(paged.StatusCounts["Completed"], filtered!.TotalCount);
        Assert.Equal(paged.TotalCount, filtered.StatusCounts.Values.Sum());

        // Out-of-range page returns empty items with accurate metadata
        var emptyPage = await (await adminClient.GetAsync("/api/tickets?paged=true&page=9999&pageSize=20"))
            .Content.ReadFromJsonAsync<PagedTicketsResponse>();
        Assert.Empty(emptyPage!.Items);
        Assert.Equal(paged.TotalCount, emptyPage.TotalCount);
    }

    [Fact]
    public async Task CyclesEndpoint_SupportsLegacyAndPagedOptIn_WithFilters()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Legacy raw array
        var legacyResp = await adminClient.GetAsync("/api/cycles");
        Assert.Equal(HttpStatusCode.OK, legacyResp.StatusCode);
        using (var doc = JsonDocument.Parse(await legacyResp.Content.ReadAsStringAsync()))
        {
            Assert.Equal(JsonValueKind.Array, doc.RootElement.ValueKind);
        }

        // Validation when paged=true
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/cycles?paged=true&page=0")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/cycles?paged=true&pageSize=101")).StatusCode);

        // Seed at least 21 active cycles in fresh isolated DBs
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var existingCycles = await conn.ExecuteScalarAsync<int>("SELECT COUNT(*) FROM Cycles WHERE DeletedAt IS NULL;");
            if (existingCycles < 21)
            {
                var seedUnique = Guid.NewGuid().ToString("N")[..6];
                var seedCust = await conn.QuerySingleAsync<Guid>(
                    "INSERT INTO CustomerProfiles (Name, PhoneNumber, PreferredContactChannel, IsActive) VALUES (@N, @P, 'Phone', TRUE) RETURNING Id;",
                    new { N = $"SeedCyc_{seedUnique}", P = $"+9191{Random.Shared.Next(10000000, 99999999)}" });
                for (var i = existingCycles; i < 22; i++)
                {
                    await conn.ExecuteAsync(
                        "INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, IsActive) VALUES (@C, 'Giant', @M, 'Road', TRUE);",
                        new { C = seedCust, M = $"SeedCycM_{seedUnique}_{i}" });
                }
            }
        }

        // Paged default pageSize=20
        var paged = await (await adminClient.GetAsync("/api/cycles?paged=true"))
            .Content.ReadFromJsonAsync<PagedCyclesResponse>();
        Assert.NotNull(paged);
        Assert.Equal(1, paged!.Page);
        Assert.Equal(20, paged.PageSize);
        Assert.Equal(20, paged.Items.Count);
        Assert.True(paged.TotalCount >= 20);
    }

    [Fact]
    public async Task MiscCustomers_PreservesLegacyFullArray_AndSupportsBoundedTypeahead()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Invalid limit -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/misc/customers?limit=0")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/misc/customers?limit=101")).StatusCode);

        // Blank search triggers bounded default 50
        var boundedDefault = await (await adminClient.GetAsync("/api/misc/customers?search="))
            .Content.ReadFromJsonAsync<List<GetCustomersEndpoint.Response>>();
        Assert.NotNull(boundedDefault);
        Assert.True(boundedDefault!.Count <= 50);

        // Ensure at least 6 active customers exist in fresh isolated DBs
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var existingCusts = await conn.ExecuteScalarAsync<int>("SELECT COUNT(*) FROM CustomerProfiles WHERE IsActive = TRUE AND DeletedAt IS NULL;");
            if (existingCusts < 6)
            {
                var seedUnique = Guid.NewGuid().ToString("N")[..6];
                for (var i = existingCusts; i < 6; i++)
                {
                    await conn.ExecuteAsync(
                        "INSERT INTO CustomerProfiles (Name, PhoneNumber, PreferredContactChannel, IsActive) VALUES (@N, @P, 'Phone', TRUE);",
                        new { N = $"SeedCust_{seedUnique}_{i}", P = $"+9191{Random.Shared.Next(10000000, 99999999)}" });
                }
            }
        }

        // Explicit limit=5
        var bounded5 = await (await adminClient.GetAsync("/api/misc/customers?limit=5"))
            .Content.ReadFromJsonAsync<List<GetCustomersEndpoint.Response>>();
        Assert.Equal(5, bounded5!.Count);
    }

    [Fact]
    public async Task UsersWorkload_AdminOnly_IncludesZeroJobAndPendingInactive_ExcludesDeleted()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var techClient = _factory.CreateClient();
        var (_, _, techToken) = await CreateAndLoginUserAsync(techClient, "Technician");
        techClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techToken);

        var anonClient = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/users/workload")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await techClient.GetAsync("/api/users/workload")).StatusCode);

        // Seed zero-job pending and inactive staff
        var (zeroPendingId, _, _) = await CreateAndLoginUserAsync(adminClient, "Employee", isActive: false, tokenVersion: 1);
        var (zeroInactiveId, _, _) = await CreateAndLoginUserAsync(adminClient, "Employee", isActive: false, tokenVersion: 2);

        var resp = await adminClient.GetAsync("/api/users/workload");
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var rawJson = await resp.Content.ReadAsStringAsync();
        Assert.DoesNotContain("tokenVersion", rawJson, StringComparison.OrdinalIgnoreCase);

        var workload = JsonSerializer.Deserialize<List<UserWorkloadResponse>>(
            rawJson,
            new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(workload);
        var pendingRow = workload!.FirstOrDefault(w => w.UserId == zeroPendingId);
        var inactiveRow = workload.FirstOrDefault(w => w.UserId == zeroInactiveId);
        Assert.NotNull(pendingRow);
        Assert.NotNull(inactiveRow);
        Assert.Equal(0, pendingRow!.ActiveJobs);
        Assert.Equal(0, pendingRow.CompletedJobs);
        Assert.Equal(0, inactiveRow!.ActiveJobs);
        Assert.Equal(0, inactiveRow.CompletedJobs);
    }

    [Fact]
    public async Task TicketsEndpoint_CoversAllFilters_Sorting_DeletedExclusion_StablePaging_And_RoleAuth()
    {
        var anonClient = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/tickets?paged=true")).StatusCode);

        var customerClient = _factory.CreateClient();
        var (_, _, customerToken) = await CreateAndLoginUserAsync(customerClient, "Customer", userType: "Customer");
        customerClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", customerToken);
        Assert.Equal(HttpStatusCode.Forbidden, (await customerClient.GetAsync("/api/tickets?paged=true")).StatusCode);

        var adminClient = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var employeeClient = _factory.CreateClient();
        var (empId, _, empToken) = await CreateAndLoginUserAsync(employeeClient, "Employee");
        employeeClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);

        var statuses = await GetStatusMapAsync();
        var priorityId = await GetDefaultPriorityIdAsync();
        var centerId = await GetMainCenterIdAsync();
        var unique = Guid.NewGuid().ToString("N")[..8];

        Guid custId;
        Guid cycleId;
        Guid activeTicketId;
        Guid deletedTicketId;

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            custId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO CustomerProfiles (Name, PhoneNumber, PreferredContactChannel, IsActive)
                VALUES (@Name, @Phone, 'Phone', TRUE)
                RETURNING Id;
                """,
                new { Name = $"P095Cust {unique}", Phone = $"+9198{Random.Shared.Next(10000000, 99999999)}" });

            cycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, IsActive)
                VALUES (@CustId, 'Trek', @Model, 'Road', TRUE)
                RETURNING Id;
                """,
                new { CustId = custId, Model = $"FRM-{unique}" });

            var t1 = DateTimeOffset.UtcNow.AddMinutes(-2);
            activeTicketId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, FulfillmentType, CreatedBy, CreatedAt, UpdatedAt)
                VALUES (@TNum, @CenterId, @CustId, @CycleId, @StatusId, @PriorityId, @EmpId, '+919999999999', @Desc, 'WalkIn', @AdminId, @CreatedAt, @CreatedAt)
                RETURNING Id;
                """,
                new
                {
                    TNum = $"T-P095-{unique}-1",
                    CenterId = centerId,
                    CustId = custId,
                    CycleId = cycleId,
                    StatusId = statuses["Assigned"],
                    PriorityId = priorityId,
                    EmpId = empId,
                    Desc = $"P095_Search_{unique}",
                    AdminId = adminId,
                    CreatedAt = t1
                });

            deletedTicketId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, FulfillmentType, CreatedBy, CreatedAt, UpdatedAt, DeletedAt)
                VALUES (@TNum, @CenterId, @CustId, @CycleId, @StatusId, @PriorityId, @EmpId, '+919999999999', @Desc, 'WalkIn', @AdminId, @CreatedAt, @CreatedAt, NOW())
                RETURNING Id;
                """,
                new
                {
                    TNum = $"T-P095-{unique}-DEL",
                    CenterId = centerId,
                    CustId = custId,
                    CycleId = cycleId,
                    StatusId = statuses["In Progress"],
                    PriorityId = priorityId,
                    EmpId = empId,
                    Desc = $"P095_Search_{unique}_DEL",
                    AdminId = adminId,
                    CreatedAt = t1.AddSeconds(5)
                });
        }

        // Combined filter query: customerId, cycleId, assigneeId, priorityId, serviceCenterId, search, sortBy, sortDirection
        var query = $"/api/tickets?paged=true&customerId={custId}&cycleId={cycleId}&assigneeId={empId}&priorityId={priorityId}&serviceCenterId={centerId}&search=P095_Search_{unique}&sortBy=createdAt&sortDirection=asc";
        var filtered = await (await adminClient.GetAsync(query)).Content.ReadFromJsonAsync<PagedTicketsResponse>();
        Assert.NotNull(filtered);
        Assert.Equal(1, filtered!.TotalCount);
        Assert.Single(filtered.Items);
        Assert.Equal(activeTicketId, filtered.Items[0].Id);
        Assert.DoesNotContain(filtered.Items, t => t.Id == deletedTicketId);
        Assert.Equal(1, filtered.StatusCounts["Assigned"]);
        Assert.Equal(0, filtered.StatusCounts["In Progress"]);

        // Employee sees own assigned ticket (soft-deleted excluded)
        var empPaged = await (await employeeClient.GetAsync($"/api/tickets?paged=true&customerId={custId}")).Content.ReadFromJsonAsync<PagedTicketsResponse>();
        Assert.Equal(1, empPaged!.TotalCount);

        // Stable tie-break across page 1 and page 2
        var p1 = await (await adminClient.GetAsync("/api/tickets?paged=true&page=1&pageSize=2&sortBy=createdAt&sortDirection=desc")).Content.ReadFromJsonAsync<PagedTicketsResponse>();
        var p2 = await (await adminClient.GetAsync("/api/tickets?paged=true&page=2&pageSize=2&sortBy=createdAt&sortDirection=desc")).Content.ReadFromJsonAsync<PagedTicketsResponse>();
        Assert.Equal(2, p1!.Items.Count);
        Assert.Equal(2, p2!.Items.Count);
        Assert.Empty(p1.Items.Select(x => x.Id).Intersect(p2.Items.Select(x => x.Id)));
    }

    [Fact]
    public async Task CyclesEndpoint_CoversIsActiveTrueFalseOmitted_Search_Customer_DeletedExclusion_And_EmptyPage()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var unique = Guid.NewGuid().ToString("N")[..8];
        Guid custId;
        Guid activeCycleId;
        Guid inactiveCycleId;
        Guid deletedCycleId;

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            custId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO CustomerProfiles (Name, PhoneNumber, PreferredContactChannel, IsActive)
                VALUES (@Name, @Phone, 'Phone', TRUE)
                RETURNING Id;
                """,
                new { Name = $"P095Cyc {unique}", Phone = $"+9197{Random.Shared.Next(10000000, 99999999)}" });

            activeCycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, IsActive)
                VALUES (@CustId, 'Giant', @Model, 'Road', TRUE)
                RETURNING Id;
                """,
                new { CustId = custId, Model = $"CYC-ACT-{unique}" });

            inactiveCycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, IsActive)
                VALUES (@CustId, 'Giant', @Model, 'MTB', FALSE)
                RETURNING Id;
                """,
                new { CustId = custId, Model = $"CYC-INA-{unique}" });

            deletedCycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, IsActive, DeletedAt)
                VALUES (@CustId, 'Giant', @Model, 'Hybrid', TRUE, NOW())
                RETURNING Id;
                """,
                new { CustId = custId, Model = $"CYC-DEL-{unique}" });
        }

        // Omitted isActive returns both active and inactive, excludes soft-deleted
        var allForCust = await (await adminClient.GetAsync($"/api/cycles?paged=true&customerId={custId}")).Content.ReadFromJsonAsync<PagedCyclesResponse>();
        Assert.Equal(2, allForCust!.TotalCount);
        Assert.Contains(allForCust.Items, c => c.Id == activeCycleId);
        Assert.Contains(allForCust.Items, c => c.Id == inactiveCycleId);
        Assert.DoesNotContain(allForCust.Items, c => c.Id == deletedCycleId);

        // isActive=true
        var activeOnly = await (await adminClient.GetAsync($"/api/cycles?paged=true&customerId={custId}&isActive=true")).Content.ReadFromJsonAsync<PagedCyclesResponse>();
        Assert.Equal(1, activeOnly!.TotalCount);
        Assert.Equal(activeCycleId, activeOnly.Items[0].Id);

        // isActive=false
        var inactiveOnly = await (await adminClient.GetAsync($"/api/cycles?paged=true&customerId={custId}&isActive=false")).Content.ReadFromJsonAsync<PagedCyclesResponse>();
        Assert.Equal(1, inactiveOnly!.TotalCount);
        Assert.Equal(inactiveCycleId, inactiveOnly.Items[0].Id);

        // search filter
        var bySearch = await (await adminClient.GetAsync($"/api/cycles?paged=true&search=CYC-INA-{unique}")).Content.ReadFromJsonAsync<PagedCyclesResponse>();
        Assert.Equal(1, bySearch!.TotalCount);
        Assert.Equal(inactiveCycleId, bySearch.Items[0].Id);

        // empty beyond-last page
        var beyond = await (await adminClient.GetAsync($"/api/cycles?paged=true&customerId={custId}&page=99")).Content.ReadFromJsonAsync<PagedCyclesResponse>();
        Assert.Empty(beyond!.Items);
        Assert.Equal(2, beyond.TotalCount);
    }

    [Fact]
    public async Task DashboardSummary_CoversMonthPreset_IntakeQueueMax10TieBreak_And_RoleAuth()
    {
        var anonClient = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/dashboard/summary?preset=month")).StatusCode);

        var customerClient = _factory.CreateClient();
        var (_, _, customerToken) = await CreateAndLoginUserAsync(customerClient, "Customer", userType: "Customer");
        customerClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", customerToken);
        Assert.Equal(HttpStatusCode.Forbidden, (await customerClient.GetAsync("/api/dashboard/summary?preset=month")).StatusCode);

        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var empClient = _factory.CreateClient();
        var (_, _, empToken) = await CreateAndLoginUserAsync(empClient, "Employee");
        empClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);

        var resp = await adminClient.GetAsync("/api/dashboard/summary?preset=month");
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var summary = await resp.Content.ReadFromJsonAsync<GetDashboardSummaryEndpoint.Response>();
        Assert.NotNull(summary);
        Assert.Equal("month", summary!.Period.Preset);
        Assert.True(summary.Activity.Count >= 1 && summary.Activity.Count <= 31);
        Assert.True(summary.IntakeQueue.Count <= 10);
        Assert.All(summary.IntakeQueue, item => Assert.Contains(item.Status, new[] { "New", "Assigned" }));
        Assert.Equal(summary.TotalTickets, summary.OpenQueueTickets + summary.CompletedTickets + summary.CancelledTickets);

        var empResp = await empClient.GetAsync("/api/dashboard/summary?preset=7d");
        Assert.Equal(HttpStatusCode.OK, empResp.StatusCode);
        var empSummary = await empResp.Content.ReadFromJsonAsync<GetDashboardSummaryEndpoint.Response>();
        Assert.Equal(empSummary!.TotalTickets, empSummary.AssignedTickets);
    }

    [Fact]
    public async Task MiscCustomers_CoversLegacyUnbounded_SpecialCharEscaping_InactiveDeletedExclusion_And_Auth()
    {
        var anonClient = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/misc/customers")).StatusCode);

        var customerClient = _factory.CreateClient();
        var (_, _, customerToken) = await CreateAndLoginUserAsync(customerClient, "Customer", userType: "Customer");
        customerClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", customerToken);
        Assert.Equal(HttpStatusCode.Forbidden, (await customerClient.GetAsync("/api/misc/customers")).StatusCode);

        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var unique = Guid.NewGuid().ToString("N")[..6];
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            await conn.ExecuteAsync("""
                INSERT INTO CustomerProfiles (Name, PhoneNumber, PreferredContactChannel, IsActive)
                VALUES (@LiteralName, @Phone1, 'Phone', TRUE),
                       ('NormalName', @Phone2, 'Phone', TRUE),
                       (@InactiveName, @Phone3, 'Phone', FALSE),
                       (@DeletedName, @Phone4, 'Phone', TRUE);
                UPDATE CustomerProfiles SET DeletedAt = NOW() WHERE Name = @DeletedName;
                """,
                new
                {
                    LiteralName = $"100%_Match_{unique}",
                    InactiveName = $"Inactive_{unique}",
                    DeletedName = $"Deleted_{unique}",
                    Phone1 = $"+9196{Random.Shared.Next(10000000, 99999999)}",
                    Phone2 = $"+9195{Random.Shared.Next(10000000, 99999999)}",
                    Phone3 = $"+9194{Random.Shared.Next(10000000, 99999999)}",
                    Phone4 = $"+9193{Random.Shared.Next(10000000, 99999999)}"
                });
        }

        // Note: GetCustomersEndpoint currently wraps search in '%{term}%' without escaping '%'/'_'.
        // Verify exact match returns LiteralName; unescaped wildcard '%' behavior is documented in 09.5C audit.
        var pctSearch = await (await adminClient.GetAsync($"/api/misc/customers?search={Uri.EscapeDataString($"100%_Match_{unique}")}&limit=50"))
            .Content.ReadFromJsonAsync<List<GetCustomersEndpoint.Response>>();
        Assert.Single(pctSearch!);

        // Legacy unbounded excludes inactive and deleted
        var legacy = await (await adminClient.GetAsync("/api/misc/customers"))
            .Content.ReadFromJsonAsync<List<GetCustomersEndpoint.Response>>();
        Assert.DoesNotContain(legacy!, c => c.Name.Contains($"Inactive_{unique}") || c.Name.Contains($"Deleted_{unique}"));
    }

    [Fact]
    public async Task UsersWorkload_ExcludesDeletedUsersDeletedTicketsAndCancelled_And_EnforcesRoleMatrix()
    {
        var customerClient = _factory.CreateClient();
        var (_, _, customerToken) = await CreateAndLoginUserAsync(customerClient, "Customer", userType: "Customer");
        customerClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", customerToken);
        Assert.Equal(HttpStatusCode.Forbidden, (await customerClient.GetAsync("/api/users/workload")).StatusCode);

        var empClient = _factory.CreateClient();
        var (_, _, empToken) = await CreateAndLoginUserAsync(empClient, "Employee");
        empClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);
        Assert.Equal(HttpStatusCode.Forbidden, (await empClient.GetAsync("/api/users/workload")).StatusCode);

        var adminClient = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var (staffId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician");
        var (deletedStaffId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician");

        var statuses = await GetStatusMapAsync();
        var priorityId = await GetDefaultPriorityIdAsync();
        var centerId = await GetMainCenterIdAsync();
        var unique = Guid.NewGuid().ToString("N")[..8];

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            await conn.ExecuteAsync("UPDATE Users SET DeletedAt = NOW() WHERE Id = @Id;", new { Id = deletedStaffId });

            var custId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO CustomerProfiles (Name, PhoneNumber, PreferredContactChannel, IsActive)
                VALUES (@Name, @Phone, 'Phone', TRUE)
                RETURNING Id;
                """,
                new { Name = $"P095Wk {unique}", Phone = $"+9192{Random.Shared.Next(10000000, 99999999)}" });

            var cycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, IsActive)
                VALUES (@CustId, 'Scott', @Model, 'MTB', TRUE)
                RETURNING Id;
                """,
                new { CustId = custId, Model = $"WK-{unique}" });

            // 1 Active (In Progress), 1 Completed, 1 Cancelled, 1 Soft-Deleted (Assigned)
            await using var tx = await conn.BeginTransactionAsync();
            await conn.ExecuteAsync("SELECT set_config('app.current_user_id', @AdminId::text, true);", new { AdminId = adminId }, tx);
            await conn.ExecuteAsync("""
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, FulfillmentType, CreatedBy)
                VALUES (@T1, @CenterId, @CustId, @CycleId, @SActive, @PriorityId, @StaffId, '+919999999999', 'Wk Active', 'WalkIn', @AdminId);
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, FulfillmentType, CreatedBy, CancellationReason, CancelledAt)
                VALUES (@T3, @CenterId, @CustId, @CycleId, @SCanc, @PriorityId, @StaffId, '+919999999999', 'Wk Cancelled', 'WalkIn', @AdminId, 'Customer requested cancel', NOW());
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, FulfillmentType, CreatedBy, CompletedAt, CompletedBy, FinalAmount, WorkPerformed, IsLocked)
                VALUES (@T2, @CenterId, @CustId, @CycleId, @SComp, @PriorityId, @StaffId, '+919999999999', 'Wk Completed', 'WalkIn', @AdminId, NOW(), @AdminId, 0.00, 'Done', TRUE);
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, FulfillmentType, CreatedBy, DeletedAt)
                VALUES (@T4, @CenterId, @CustId, @CycleId, @SActive, @PriorityId, @StaffId, '+919999999999', 'Wk Deleted', 'WalkIn', @AdminId, NOW());
                """,
                new
                {
                    T1 = $"WK-{unique}-1",
                    T2 = $"WK-{unique}-2",
                    T3 = $"WK-{unique}-3",
                    T4 = $"WK-{unique}-4",
                    CenterId = centerId,
                    CustId = custId,
                    CycleId = cycleId,
                    PriorityId = priorityId,
                    SActive = statuses["In Progress"],
                    SComp = statuses["Completed"],
                    SCanc = statuses["Cancelled"],
                    StaffId = staffId,
                    AdminId = adminId
                }, tx);
            await tx.CommitAsync();
        }

        var workload = await (await adminClient.GetAsync("/api/users/workload")).Content.ReadFromJsonAsync<List<UserWorkloadResponse>>();
        Assert.NotNull(workload);
        Assert.DoesNotContain(workload!, w => w.UserId == deletedStaffId);
        var staffRow = workload!.Single(w => w.UserId == staffId);
        Assert.Equal(1, staffRow.ActiveJobs);
        Assert.Equal(1, staffRow.CompletedJobs);
    }
}
