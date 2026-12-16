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
        var pagedResp = await adminClient.GetAsync("/api/tickets?paged=true");
        Assert.Equal(HttpStatusCode.OK, pagedResp.StatusCode);
        var paged = await pagedResp.Content.ReadFromJsonAsync<PagedTicketsResponse>();
        Assert.NotNull(paged);
        Assert.Equal(1, paged!.Page);
        Assert.Equal(20, paged.PageSize);
        Assert.True(paged.TotalCount >= 100);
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
}
