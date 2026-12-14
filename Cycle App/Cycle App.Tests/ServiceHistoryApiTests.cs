using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Cycle_App.Data;
using Cycle_App.Features.Customers.CreateCustomer;
using Cycle_App.Features.Cycles.CreateCycle;
using CycleMaintenance.Features.Cycles.CreateCycle;
using Cycle_App.Features.Cycles.GetCycleServiceInfo;
using Cycle_App.Features.ServiceHistory;
using Cycle_App.Features.Tickets.CompleteTicket;
using Cycle_App.Features.Tickets.CreateTicket;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class ServiceHistoryApiTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public ServiceHistoryApiTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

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
        var email = $"sh_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
            VALUES ('Hist', @LastName, @Email, @Phone, @Hash, @UserType, TRUE)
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

    private async Task<(Guid CustomerId, Guid CycleId, Guid TicketId, Guid ServiceHistoryId)> CreateAndCompleteTicketAsync(
        HttpClient adminClient,
        Guid assigneeId,
        decimal finalAmount,
        string description,
        string brand = "Cannondale",
        string? customerPhoneOverride = null)
    {
        var unique = Guid.NewGuid().ToString("N")[..8];
        var phone = customerPhoneOverride ?? $"+919{Random.Shared.Next(100000000, 999999999)}";
        var custResp = await adminClient.PostAsJsonAsync("/api/customers", new CreateCustomerRequest
        {
            Name = $"Hist Cust {unique}",
            PhoneNumber = phone,
            Email = $"hcust_{unique}@example.com"
        });
        Assert.Equal(HttpStatusCode.OK, custResp.StatusCode);
        var cust = await custResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();

        var cycResp = await adminClient.PostAsJsonAsync("/api/cycles", new CreateCycleRequest
        {
            CustomerId = cust!.Id,
            Brand = brand,
            Model = $"Synapse-{unique}",
            SerialNumber = $"SN-SH-{unique}"
        });
        Assert.Equal(HttpStatusCode.OK, cycResp.StatusCode);
        var cyc = await cycResp.Content.ReadFromJsonAsync<CreateCycleResponse>();

        return await CreateAndCompleteTicketForExistingAsync(adminClient, cust.Id, cyc!.Id, phone, assigneeId, finalAmount, description);
    }

    private async Task<(Guid CustomerId, Guid CycleId, Guid TicketId, Guid ServiceHistoryId)> CreateAndCompleteTicketForExistingAsync(
        HttpClient adminClient,
        Guid customerId,
        Guid cycleId,
        string contactPhone,
        Guid assigneeId,
        decimal finalAmount,
        string description)
    {
        var assignedId = await GetStatusIdAsync("Assigned");
        var inProgressId = await GetStatusIdAsync("In Progress");
        var qcId = await GetStatusIdAsync("Quality Check");
        var readyId = await GetStatusIdAsync("Ready for Collection");
        var priorityId = await GetDefaultPriorityIdAsync();

        var tktResp = await adminClient.PostAsJsonAsync("/api/tickets", new CreateTicketRequest
        {
            CustomerId = customerId,
            CycleId = cycleId,
            StatusId = assignedId,
            PriorityId = priorityId,
            AssigneeId = assigneeId,
            ContactPhone = contactPhone,
            Description = description
        });
        Assert.Equal(HttpStatusCode.OK, tktResp.StatusCode);
        var tkt = await tktResp.Content.ReadFromJsonAsync<CreateTicketResponse>();

        foreach (var statusId in new[] { inProgressId, qcId, readyId })
        {
            var putResp = await adminClient.PutAsJsonAsync($"/api/tickets/{tkt!.Id}", new { StatusId = statusId });
            Assert.Equal(HttpStatusCode.OK, putResp.StatusCode);
        }

        var cmpResp = await adminClient.PostAsJsonAsync($"/api/tickets/{tkt!.Id}/complete", new CompleteTicketRequest
        {
            FinalAmount = finalAmount,
            Diagnosis = $"Diagnosis for {description}",
            WorkPerformed = $"Work for {description}"
        });
        Assert.Equal(HttpStatusCode.OK, cmpResp.StatusCode);
        var cmp = await cmpResp.Content.ReadFromJsonAsync<CompleteTicketResponse>();

        return (customerId, cycleId, tkt.Id, cmp!.ServiceHistoryId);
    }

    [Fact]
    public async Task ServiceHistory_AuthorizationAndRoleScoping_MasksPhoneForStaffAndRejectsUnauthorized()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var techAClient = _factory.CreateClient();
        var (techAId, _, techAToken) = await CreateAndLoginUserAsync(techAClient, "Technician");
        techAClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techAToken);

        var techBClient = _factory.CreateClient();
        var (techBId, _, techBToken) = await CreateAndLoginUserAsync(techBClient, "Employee");
        techBClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techBToken);

        var custClient = _factory.CreateClient();
        var (_, _, custToken) = await CreateAndLoginUserAsync(custClient, "Customer", assignMainCenter: false, userType: "Customer");
        custClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", custToken);

        var anonClient = _factory.CreateClient();

        var uniquePhoneA = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var (custAId, cycAId, tktAId, shAId) = await CreateAndCompleteTicketAsync(adminClient, techAId, 450m, "TechA brake service", "Trek", uniquePhoneA);
        var (_, _, _, shBId) = await CreateAndCompleteTicketAsync(adminClient, techBId, 850m, "TechB wheel true", "Giant");

        // Anonymous -> 401 on all 3 routes
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/service-history")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync($"/api/cycles/{cycAId}/service-history")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync($"/api/customers/{custAId}/service-history")).StatusCode);

        // Customer -> 403 on all 3 routes
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/service-history")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync($"/api/cycles/{cycAId}/service-history")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync($"/api/customers/{custAId}/service-history")).StatusCode);

        // Admin sees both records and full CustomerPhone
        var adminListResp = await adminClient.GetAsync($"/api/service-history?cycleId={cycAId}");
        Assert.Equal(HttpStatusCode.OK, adminListResp.StatusCode);
        var adminList = await adminListResp.Content.ReadFromJsonAsync<PagedServiceHistoryResponse>();
        Assert.Single(adminList!.Items);
        Assert.Equal(shAId, adminList.Items[0].Id);
        Assert.Equal(uniquePhoneA, adminList.Items[0].CustomerPhone);

        // TechA sees only shAId and CustomerPhone is masked (null)
        var techAListResp = await techAClient.GetAsync("/api/service-history?pageSize=100");
        Assert.Equal(HttpStatusCode.OK, techAListResp.StatusCode);
        var techAList = await techAListResp.Content.ReadFromJsonAsync<PagedServiceHistoryResponse>();
        Assert.Contains(techAList!.Items, x => x.Id == shAId && x.TicketId == tktAId && x.CustomerPhone is null);
        Assert.DoesNotContain(techAList.Items, x => x.Id == shBId);

        // TechB querying cycle A gets 200 OK with empty items (scoped out, not 404)
        var techBCycleAResp = await techBClient.GetAsync($"/api/cycles/{cycAId}/service-history");
        Assert.Equal(HttpStatusCode.OK, techBCycleAResp.StatusCode);
        var techBCycleA = await techBCycleAResp.Content.ReadFromJsonAsync<PagedServiceHistoryResponse>();
        Assert.Empty(techBCycleA!.Items);
        Assert.Equal(0, techBCycleA.TotalCount);

        // Missing cycleId / customerId -> 404 NotFound
        Assert.Equal(HttpStatusCode.NotFound, (await adminClient.GetAsync($"/api/cycles/{Guid.NewGuid()}/service-history")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await adminClient.GetAsync($"/api/customers/{Guid.NewGuid()}/service-history")).StatusCode);
    }

    [Fact]
    public async Task ServiceHistory_PreservesImmutableSnapshotsAfterEditsAndSoftDeactivation_And_UpdatesCycleServiceInfo()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var empClient = _factory.CreateClient();
        var (techId, _, empToken) = await CreateAndLoginUserAsync(empClient, "Employee");
        empClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);

        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var (custId, cycId, ticket1Id, sh1Id) = await CreateAndCompleteTicketAsync(adminClient, techId, 300m, "First service", "Merida", phone);
        var (_, _, ticket2Id, sh2Id) = await CreateAndCompleteTicketForExistingAsync(adminClient, custId, cycId, phone, techId, 900m, "Second service");

        // Mutate customer & cycle live records, then soft-deactivate both.
        var newPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var custPut = await adminClient.PutAsJsonAsync($"/api/customers/{custId}", new
        {
            Name = "Mutated Customer Name",
            PhoneNumber = newPhone
        });
        Assert.Equal(HttpStatusCode.OK, custPut.StatusCode);

        var cycPut = await adminClient.PutAsJsonAsync($"/api/cycles/{cycId}", new
        {
            Brand = "MutatedBrand",
            Model = "MutatedModel",
            SerialNumber = $"SN-MUT-{Guid.NewGuid().ToString("N")[..8]}"
        });
        Assert.Equal(HttpStatusCode.OK, cycPut.StatusCode);

        // Check GetCycleServiceInfoEndpoint (Admin gets PreviousServices from ServiceHistory; Employee does not)
        var adminInfoResp = await adminClient.GetAsync($"/api/cycles/{cycId}/service-info");
        Assert.Equal(HttpStatusCode.OK, adminInfoResp.StatusCode);
        var adminInfo = await adminInfoResp.Content.ReadFromJsonAsync<GetCycleServiceInfoResponse>();
        Assert.Equal(2, adminInfo!.PreviousServices.Count);
        Assert.Contains(adminInfo.PreviousServices, s => s.TicketId == ticket1Id && s.Description == "First service");
        Assert.Contains(adminInfo.PreviousServices, s => s.TicketId == ticket2Id && s.Description == "Second service");

        var empInfoResp = await empClient.GetAsync($"/api/cycles/{cycId}/service-info");
        Assert.Equal(HttpStatusCode.OK, empInfoResp.StatusCode);
        var empInfo = await empInfoResp.Content.ReadFromJsonAsync<GetCycleServiceInfoResponse>();
        Assert.Empty(empInfo!.PreviousServices);

        // Soft-deactivate cycle and customer; ServiceHistory APIs must still return preserved immutable snapshots.
        Assert.Equal(HttpStatusCode.NoContent, (await adminClient.DeleteAsync($"/api/cycles/{cycId}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await adminClient.DeleteAsync($"/api/customers/{custId}")).StatusCode);

        var cycHistResp = await adminClient.GetAsync($"/api/cycles/{cycId}/service-history?page=1&pageSize=1");
        Assert.Equal(HttpStatusCode.OK, cycHistResp.StatusCode);
        var cycHist = await cycHistResp.Content.ReadFromJsonAsync<PagedServiceHistoryResponse>();
        Assert.Equal(2, cycHist!.TotalCount);
        Assert.Single(cycHist.Items);
        Assert.Equal(sh2Id, cycHist.Items[0].Id);
        Assert.Equal("Merida", cycHist.Items[0].CycleBrand);
        Assert.Equal(phone, cycHist.Items[0].CustomerPhone);

        var custHistResp = await adminClient.GetAsync($"/api/customers/{custId}/service-history");
        Assert.Equal(HttpStatusCode.OK, custHistResp.StatusCode);
        var custHist = await custHistResp.Content.ReadFromJsonAsync<PagedServiceHistoryResponse>();
        Assert.Equal(2, custHist!.TotalCount);
        Assert.Contains(custHist.Items, x => x.Id == sh1Id && x.FinalAmount == 300m);
        Assert.Contains(custHist.Items, x => x.Id == sh2Id && x.FinalAmount == 900m);

        // Filtering & sorting on /api/service-history
        var sortedResp = await adminClient.GetAsync($"/api/service-history?customerId={custId}&sortBy=finalAmount&sortDirection=asc");
        Assert.Equal(HttpStatusCode.OK, sortedResp.StatusCode);
        var sorted = await sortedResp.Content.ReadFromJsonAsync<PagedServiceHistoryResponse>();
        Assert.Equal(2, sorted!.Items.Count);
        Assert.Equal(300m, sorted.Items[0].FinalAmount);
        Assert.Equal(900m, sorted.Items[1].FinalAmount);
    }

    [Fact]
    public async Task ServiceHistory_LegacyNullBrandAndSerial_ReturnsNullInApiResponse()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        var (techId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        Guid custId;
        Guid cycleId;
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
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
                new { Name = $"LegHist {unique}", Phone = phone });
            cycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, SerialNumber)
                VALUES (@CustomerId, NULL, @Model, NULL)
                RETURNING Id;
                """,
                new { CustomerId = custId, Model = $"LegModel-{unique}" });
        }

        await CreateAndCompleteTicketForExistingAsync(adminClient, custId, cycleId, phone, techId, 175m, "Legacy service");

        var resp = await adminClient.GetAsync($"/api/cycles/{cycleId}/service-history");
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var payload = await resp.Content.ReadFromJsonAsync<PagedServiceHistoryResponse>();
        Assert.Single(payload!.Items);
        Assert.Null(payload.Items[0].CycleBrand);
        Assert.Null(payload.Items[0].CycleSerialNumber);
        Assert.Equal(175m, payload.Items[0].FinalAmount);
    }
}
