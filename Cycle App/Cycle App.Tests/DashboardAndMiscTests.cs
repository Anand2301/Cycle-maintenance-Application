using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Cycle_App.Data;
using Cycle_App.Features.Customers.CreateCustomer;
using Cycle_App.Features.Cycles.CreateCycle;
using Cycle_App.Features.Dashboard.GetSummary;
using Cycle_App.Features.Dashboard.GetTickets;
using Cycle_App.Features.Misc.GetCustomerCycles;
using Cycle_App.Features.Misc.GetCustomers;
using Cycle_App.Features.Misc.GetCycles;
using Cycle_App.Features.Misc.GetGroups;
using Cycle_App.Features.Misc.GetPriorities;
using Cycle_App.Features.Misc.GetRoles;
using Cycle_App.Features.Misc.GetStatuses;
using Cycle_App.Features.Misc.GetUsers;
using Cycle_App.Features.Tickets.CompleteTicket;
using Cycle_App.Features.Tickets.CreateTicket;
using CycleMaintenance.Features.Cycles.CreateCycle;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class DashboardAndMiscTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public DashboardAndMiscTests(ApiIntegrationTests.TestWebAppFactory factory)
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
        var email = $"dm_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
            VALUES ('Dash', @LastName, @Email, @Phone, @Hash, @UserType, TRUE)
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

    [Fact]
    public async Task Dashboard_AuthorizationAndRoleScoping_MasksPiiAndPreservesHistoricalTickets()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var techAClient = _factory.CreateClient();
        var (techAId, _, techAToken) = await CreateAndLoginUserAsync(techAClient, "Technician");
        techAClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techAToken);

        var empBClient = _factory.CreateClient();
        var (empBId, _, empBToken) = await CreateAndLoginUserAsync(empBClient, "Employee");
        empBClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empBToken);

        var custClient = _factory.CreateClient();
        var (_, _, custToken) = await CreateAndLoginUserAsync(custClient, "Customer", assignMainCenter: false, userType: "Customer");
        custClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", custToken);

        var anonClient = _factory.CreateClient();

        // Anonymous -> 401; Customer -> 403
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/dashboard/summary")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/dashboard/tickets")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/dashboard/summary")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/dashboard/tickets")).StatusCode);

        // Create 2 tickets: one Quality Check for TechA, one Completed for EmpB
        var unique = Guid.NewGuid().ToString("N")[..8];
        var phoneA = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var custAResp = await adminClient.PostAsJsonAsync("/api/customers", new CreateCustomerRequest
        {
            Name = $"DashCust {unique}",
            PhoneNumber = phoneA,
            Email = $"dc_{unique}@example.com"
        });
        Assert.Equal(HttpStatusCode.OK, custAResp.StatusCode);
        var custA = await custAResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();

        var cycAResp = await adminClient.PostAsJsonAsync("/api/cycles", new CreateCycleRequest
        {
            CustomerId = custA!.Id,
            Brand = "Trek",
            Model = $"Domane-{unique}",
            SerialNumber = $"SN-D-{unique}"
        });
        Assert.Equal(HttpStatusCode.OK, cycAResp.StatusCode);
        var cycA = await cycAResp.Content.ReadFromJsonAsync<CreateCycleResponse>();

        var assignedId = await GetStatusIdAsync("Assigned");
        var inProgressId = await GetStatusIdAsync("In Progress");
        var qcId = await GetStatusIdAsync("Quality Check");
        var readyId = await GetStatusIdAsync("Ready for Collection");
        var priorityId = await GetDefaultPriorityIdAsync();

        var tktAResp = await adminClient.PostAsJsonAsync("/api/tickets", new CreateTicketRequest
        {
            CustomerId = custA.Id,
            CycleId = cycA!.Id,
            StatusId = assignedId,
            PriorityId = priorityId,
            AssigneeId = techAId,
            ContactPhone = phoneA,
            ContactEmail = $"dc_{unique}@example.com",
            Description = $"TechA QC {unique}"
        });
        Assert.Equal(HttpStatusCode.OK, tktAResp.StatusCode);
        var tktA = await tktAResp.Content.ReadFromJsonAsync<CreateTicketResponse>();
        await adminClient.PutAsJsonAsync($"/api/tickets/{tktA!.Id}", new { StatusId = inProgressId });
        await adminClient.PutAsJsonAsync($"/api/tickets/{tktA.Id}", new { StatusId = qcId });

        var tktBResp = await adminClient.PostAsJsonAsync("/api/tickets", new CreateTicketRequest
        {
            CustomerId = custA.Id,
            CycleId = cycA.Id,
            StatusId = assignedId,
            PriorityId = priorityId,
            AssigneeId = empBId,
            ContactPhone = phoneA,
            Description = $"EmpB Complete {unique}"
        });
        Assert.Equal(HttpStatusCode.OK, tktBResp.StatusCode);
        var tktB = await tktBResp.Content.ReadFromJsonAsync<CreateTicketResponse>();
        foreach (var st in new[] { inProgressId, qcId, readyId })
        {
            await adminClient.PutAsJsonAsync($"/api/tickets/{tktB!.Id}", new { StatusId = st });
        }
        await adminClient.PostAsJsonAsync($"/api/tickets/{tktB!.Id}/complete", new CompleteTicketRequest { FinalAmount = 200m });

        // TechA summary counts Quality Check as PendingTickets = 1, CompletedTickets = 0
        var techASum = await (await techAClient.GetAsync("/api/dashboard/summary")).Content.ReadFromJsonAsync<GetDashboardSummaryEndpoint.Response>();
        Assert.Equal("Employee", techASum!.Role);
        Assert.Equal(1, techASum.AssignedTickets);
        Assert.Equal(1, techASum.PendingTickets);
        Assert.Equal(0, techASum.CompletedTickets);

        // EmpB summary counts CompletedTickets = 1, PendingTickets = 0
        var empBSum = await (await empBClient.GetAsync("/api/dashboard/summary")).Content.ReadFromJsonAsync<GetDashboardSummaryEndpoint.Response>();
        Assert.Equal("Employee", empBSum!.Role);
        Assert.Equal(1, empBSum.AssignedTickets);
        Assert.Equal(0, empBSum.PendingTickets);
        Assert.Equal(1, empBSum.CompletedTickets);

        // Admin summary
        var adminSum = await (await adminClient.GetAsync("/api/dashboard/summary")).Content.ReadFromJsonAsync<GetDashboardSummaryEndpoint.Response>();
        Assert.Equal("Admin", adminSum!.Role);
        Assert.True(adminSum.TotalTickets >= 2);
        Assert.True(adminSum.TotalCustomers >= 1);
        Assert.True(adminSum.TotalCycles >= 1);

        // Dashboard tickets: TechA sees only tktA with masked ContactPhone/ContactEmail; Admin sees up to 10 with ContactPhone
        var techATickets = await (await techAClient.GetAsync("/api/dashboard/tickets")).Content.ReadFromJsonAsync<List<GetDashboardTicketsEndpoint.Response>>();
        Assert.Single(techATickets!);
        Assert.Equal(tktA.Id, techATickets![0].Id);
        Assert.Null(techATickets[0].ContactPhone);
        Assert.Null(techATickets[0].ContactEmail);

        var adminTickets = await (await adminClient.GetAsync("/api/dashboard/tickets")).Content.ReadFromJsonAsync<List<GetDashboardTicketsEndpoint.Response>>();
        Assert.Contains(adminTickets!, t => t.Id == tktA.Id && t.ContactPhone == phoneA);
    }

    [Fact]
    public async Task MiscLookups_AuthorizationAndActiveFiltering_ExcludeSoftDeletedEntities()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var custClient = _factory.CreateClient();
        var (_, _, custToken) = await CreateAndLoginUserAsync(custClient, "Customer", assignMainCenter: false, userType: "Customer");
        custClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", custToken);

        var anonClient = _factory.CreateClient();

        // Anonymous -> 401; Customer -> 403 on misc lookups
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/misc/statuses")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/misc/statuses")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/misc/priorities")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/misc/cycles")).StatusCode);

        // Reference lookups return active rows
        var statuses = await (await adminClient.GetAsync("/api/misc/statuses")).Content.ReadFromJsonAsync<List<GetStatusesEndpoint.Response>>();
        Assert.Contains(statuses!, s => s.Name == "Ready for Collection");
        var priorities = await (await adminClient.GetAsync("/api/misc/priorities")).Content.ReadFromJsonAsync<List<GetPrioritiesEndpoint.Response>>();
        Assert.NotEmpty(priorities!);
        var roles = await (await adminClient.GetAsync("/api/misc/roles")).Content.ReadFromJsonAsync<List<GetRolesEndpoint.Response>>();
        Assert.Contains(roles!, r => r.Name == "Technician");
        var groups = await (await adminClient.GetAsync("/api/misc/groups")).Content.ReadFromJsonAsync<List<GetGroupsEndpoint.Response>>();
        Assert.NotNull(groups);
        var users = await (await adminClient.GetAsync("/api/misc/users")).Content.ReadFromJsonAsync<List<GetUsersEndpoint.Response>>();
        Assert.NotNull(users);

        // Create & soft-deactivate a customer and cycle; misc lookups must exclude them.
        var unique = Guid.NewGuid().ToString("N")[..8];
        var cResp = await adminClient.PostAsJsonAsync("/api/customers", new CreateCustomerRequest
        {
            Name = $"MiscCust {unique}",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}"
        });
        var cust = await cResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();

        var cyResp = await adminClient.PostAsJsonAsync("/api/cycles", new CreateCycleRequest
        {
            CustomerId = cust!.Id,
            Brand = "Bianchi",
            Model = $"Oltre-{unique}",
            SerialNumber = $"SN-M-{unique}"
        });
        var cyc = await cyResp.Content.ReadFromJsonAsync<CreateCycleResponse>();

        var cyclesBefore = await (await adminClient.GetAsync("/api/misc/cycles")).Content.ReadFromJsonAsync<List<GetCyclesEndpoint.Response>>();
        Assert.Contains(cyclesBefore!, c => c.Id == cyc!.Id);
        var custCyclesBefore = await (await adminClient.GetAsync($"/api/misc/customers/{cust.Id}/cycles")).Content.ReadFromJsonAsync<List<GetCustomerCyclesEndpoint.Response>>();
        Assert.Single(custCyclesBefore!);

        Assert.Equal(HttpStatusCode.NoContent, (await adminClient.DeleteAsync($"/api/cycles/{cyc!.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await adminClient.DeleteAsync($"/api/customers/{cust.Id}")).StatusCode);

        var customersAfter = await (await adminClient.GetAsync("/api/misc/customers")).Content.ReadFromJsonAsync<List<GetCustomersEndpoint.Response>>();
        Assert.DoesNotContain(customersAfter!, c => c.Id == cust.Id);
        var cyclesAfter = await (await adminClient.GetAsync("/api/misc/cycles")).Content.ReadFromJsonAsync<List<GetCyclesEndpoint.Response>>();
        Assert.DoesNotContain(cyclesAfter!, c => c.Id == cyc.Id);
        var custCyclesAfter = await (await adminClient.GetAsync($"/api/misc/customers/{cust.Id}/cycles")).Content.ReadFromJsonAsync<List<GetCustomerCyclesEndpoint.Response>>();
        Assert.Empty(custCyclesAfter!);
    }
}
