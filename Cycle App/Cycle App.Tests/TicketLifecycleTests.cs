using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Cycle_App.Data;
using Cycle_App.Features.Customers.CreateCustomer;
using Cycle_App.Features.Tickets.CancelTicket;
using Cycle_App.Features.Tickets.CreateTicket;
using Cycle_App.Features.Tickets.UpdateTicket;
using CycleMaintenance.Features.Cycles.CreateCycle;
using CycleMaintenance.Features.Tickets.GetTicket;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class TicketLifecycleTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public TicketLifecycleTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private async Task<(Guid UserId, string Email, string Token)> CreateAndLoginStaffAsync(
        HttpClient client,
        string roleName,
        bool assignMainCenter = true,
        bool assignSecondaryCenter = false)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"tkt_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
            VALUES ('Ticket', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE)
            RETURNING Id;
            """,
            new { LastName = unique, Email = email, Phone = phone, Hash = hash });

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

        if (assignSecondaryCenter)
        {
            await conn.ExecuteAsync("""
                INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary)
                SELECT @UserId, Id, @IsPrimary FROM ServiceCenters WHERE Code = 'TEST_SECONDARY';
                """,
                new { UserId = userId, IsPrimary = !assignMainCenter });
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

    private async Task<Guid> GetServiceCenterIdAsync(string code)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        return await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM ServiceCenters WHERE Code = @Code AND IsActive = TRUE;",
            new { Code = code });
    }

    private async Task<(Guid CustomerId, Guid CycleId, string Phone)> CreateCustomerAndCycleAsync(HttpClient client)
    {
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var custResp = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = $"Cust {Guid.NewGuid():N}"[..16],
            PhoneNumber = phone
        });
        Assert.Equal(HttpStatusCode.OK, custResp.StatusCode);
        var cust = await custResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();

        var cycResp = await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = cust!.Id,
            Brand = "Trek",
            Model = "FX 2",
            SerialNumber = $"TKT-{Guid.NewGuid():N}"[..16]
        });
        Assert.Equal(HttpStatusCode.OK, cycResp.StatusCode);
        var cyc = await cycResp.Content.ReadFromJsonAsync<CreateCycleResponse>();
        return (cust.Id, cyc!.Id, phone);
    }

    [Fact]
    public async Task Ticket_Create_UnassignedDefaultsToNewAndMain_And_AssignedToEmployeeOrTechnicianSucceeds()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");
        var (empId, _, empToken) = await CreateAndLoginStaffAsync(client, "Employee");
        var (techId, _, _) = await CreateAndLoginStaffAsync(client, "Technician");

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var (custId, cycleId, phone) = await CreateCustomerAndCycleAsync(client);
        var priorityId = await GetDefaultPriorityIdAsync();
        var newStatusId = await GetStatusIdAsync("New");
        var assignedStatusId = await GetStatusIdAsync("Assigned");
        var mainId = await GetServiceCenterIdAsync("MAIN");

        // 1. Unassigned creation with omitted StatusId & ServiceCenterId -> defaults to New & MAIN; overposting ignored
        var createNew = await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = custId,
            CycleId = cycleId,
            PriorityId = priorityId,
            ContactPhone = phone,
            Description = "Brake tune-up",
            IsLocked = true,
            FinalAmount = 999.99m
        });
        Assert.Equal(HttpStatusCode.OK, createNew.StatusCode);
        var t1 = await createNew.Content.ReadFromJsonAsync<CreateTicketResponse>();
        Assert.Equal(newStatusId, t1!.StatusId);
        Assert.Equal(mainId, t1.ServiceCenterId);
        Assert.False(t1.IsLocked);
        Assert.Null(t1.AssigneeId);

        // 2. Assigned creation to Technician role user
        var createAssignedTech = await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = custId,
            CycleId = cycleId,
            StatusId = assignedStatusId,
            PriorityId = priorityId,
            AssigneeId = techId,
            ContactPhone = phone,
            Description = "Wheel true"
        });
        Assert.Equal(HttpStatusCode.OK, createAssignedTech.StatusCode);
        var t2 = await createAssignedTech.Content.ReadFromJsonAsync<CreateTicketResponse>();
        Assert.Equal(techId, t2!.AssigneeId);

        // 3. Non-Admin self-assignment succeeds, while assigning to another technician returns 403
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);
        var selfAssign = await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = custId,
            CycleId = cycleId,
            StatusId = assignedStatusId,
            PriorityId = priorityId,
            AssigneeId = empId,
            ContactPhone = phone
        });
        Assert.Equal(HttpStatusCode.OK, selfAssign.StatusCode);

        var assignOther = await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = custId,
            CycleId = cycleId,
            StatusId = assignedStatusId,
            PriorityId = priorityId,
            AssigneeId = techId,
            ContactPhone = phone
        });
        Assert.Equal(HttpStatusCode.Forbidden, assignOther.StatusCode);

        // Verify canonical triggers created exactly 1 TicketStatusHistory row and 1 active LeadMechanic row for t2
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        Assert.Equal(1, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM TicketStatusHistory WHERE TicketId = @Id;", new { t2.Id }));
        Assert.Equal(1, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM TicketAssignments WHERE TicketId = @Id AND Status = 'Active' AND AssignmentRole = 'LeadMechanic';", new { t2.Id }));
    }

    [Fact]
    public async Task Ticket_Create_RejectsInvalidReferences_Ownership_InitialStatuses_And_IneligibleAssignees()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");
        var (noCenterEmpId, _, _) = await CreateAndLoginStaffAsync(client, "Employee", assignMainCenter: false);
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var (cust1Id, cycle1Id, phone1) = await CreateCustomerAndCycleAsync(client);
        var (cust2Id, _, _) = await CreateCustomerAndCycleAsync(client);
        var priorityId = await GetDefaultPriorityIdAsync();
        var assignedStatusId = await GetStatusIdAsync("Assigned");
        var inProgressStatusId = await GetStatusIdAsync("In Progress");
        var completedStatusId = await GetStatusIdAsync("Completed");

        // Ownership mismatch -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = cust2Id,
            CycleId = cycle1Id,
            PriorityId = priorityId,
            ContactPhone = phone1
        })).StatusCode);

        // Invalid initial statuses -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = cust1Id,
            CycleId = cycle1Id,
            StatusId = inProgressStatusId,
            PriorityId = priorityId,
            ContactPhone = phone1
        })).StatusCode);

        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = cust1Id,
            CycleId = cycle1Id,
            StatusId = completedStatusId,
            PriorityId = priorityId,
            ContactPhone = phone1
        })).StatusCode);

        // Assigned without assignee -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = cust1Id,
            CycleId = cycle1Id,
            StatusId = assignedStatusId,
            PriorityId = priorityId,
            ContactPhone = phone1
        })).StatusCode);

        // Assignee missing service centre membership -> 403
        Assert.Equal(HttpStatusCode.Forbidden, (await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = cust1Id,
            CycleId = cycle1Id,
            StatusId = assignedStatusId,
            PriorityId = priorityId,
            AssigneeId = noCenterEmpId,
            ContactPhone = phone1
        })).StatusCode);

        // Invalid service centre -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = cust1Id,
            CycleId = cycle1Id,
            ServiceCenterId = Guid.NewGuid(),
            PriorityId = priorityId,
            ContactPhone = phone1
        })).StatusCode);

        // Invalid priority -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = cust1Id,
            CycleId = cycle1Id,
            PriorityId = Guid.NewGuid(),
            ContactPhone = phone1
        })).StatusCode);

        // Legacy NULL Brand/SerialNumber cycle still supported
        Guid legacyCycleId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            legacyCycleId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, SerialNumber)
                VALUES (@CustId, NULL, 'Legacy Model', NULL)
                RETURNING Id;
                """,
                new { CustId = cust1Id });
        }

        var legacyResp = await client.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = cust1Id,
            CycleId = legacyCycleId,
            PriorityId = priorityId,
            ContactPhone = phone1
        });
        Assert.Equal(HttpStatusCode.OK, legacyResp.StatusCode);
    }

    [Fact]
    public async Task Ticket_Retrieval_EnforcesRoleVisibility_And_PreservesHistoryAfterDeactivation()
    {
        using var anonClient = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/tickets")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/tickets/assigned")).StatusCode);

        using var custClient = _factory.CreateClient();
        var (_, _, customerToken) = await CreateAndLoginStaffAsync(custClient, "Customer", assignMainCenter: false);
        custClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", customerToken);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/tickets")).StatusCode);

        using var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginStaffAsync(adminClient, "Admin");
        var (emp1Id, _, emp1Token) = await CreateAndLoginStaffAsync(adminClient, "Employee");
        var (emp2Id, _, emp2Token) = await CreateAndLoginStaffAsync(adminClient, "Employee");

        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var (custId, cycleId, phone) = await CreateCustomerAndCycleAsync(adminClient);
        var priorityId = await GetDefaultPriorityIdAsync();
        var assignedStatusId = await GetStatusIdAsync("Assigned");

        var t1Resp = await adminClient.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = custId,
            CycleId = cycleId,
            StatusId = assignedStatusId,
            PriorityId = priorityId,
            AssigneeId = emp1Id,
            ContactPhone = phone,
            Description = "Emp1 Ticket"
        });
        var t1 = await t1Resp.Content.ReadFromJsonAsync<CreateTicketResponse>();

        var t2Resp = await adminClient.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = custId,
            CycleId = cycleId,
            StatusId = assignedStatusId,
            PriorityId = priorityId,
            AssigneeId = emp2Id,
            ContactPhone = phone,
            Description = "Emp2 Ticket"
        });
        var t2 = await t2Resp.Content.ReadFromJsonAsync<CreateTicketResponse>();

        // Emp1 sees only t1 on /api/tickets; individual GET /api/tickets/{id} is Admin-only (401 anon, 403 staff, 200 Admin)
        using var anonDetailClient = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonDetailClient.GetAsync($"/api/tickets/{t1!.Id}")).StatusCode);

        using var emp1Client = _factory.CreateClient();
        emp1Client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", emp1Token);
        var emp1List = await emp1Client.GetFromJsonAsync<List<GetTicketResponse>>("/api/tickets");
        Assert.Contains(emp1List!, t => t.Id == t1.Id);
        Assert.DoesNotContain(emp1List!, t => t.Id == t2!.Id);

        Assert.Equal(HttpStatusCode.Forbidden, (await emp1Client.GetAsync($"/api/tickets/{t1.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await emp1Client.GetAsync($"/api/tickets/{t2!.Id}")).StatusCode);

        Assert.Equal(HttpStatusCode.OK, (await adminClient.GetAsync($"/api/tickets/{t1.Id}")).StatusCode);

        // Cancel t1 and soft-deactivate customer + bicycle -> Admin still sees historical ticket t1
        Assert.Equal(HttpStatusCode.OK, (await adminClient.PostAsJsonAsync($"/api/tickets/{t1.Id}/cancel", new { CancellationReason = "Test archive" })).StatusCode);
        // Also cancel t2 so customer/cycle can be soft-deactivated
        Assert.Equal(HttpStatusCode.OK, (await adminClient.PostAsJsonAsync($"/api/tickets/{t2!.Id}/cancel", new { CancellationReason = "Test archive 2" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await adminClient.DeleteAsync($"/api/cycles/{cycleId}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await adminClient.DeleteAsync($"/api/customers/{custId}")).StatusCode);

        var histTicket = await adminClient.GetFromJsonAsync<GetTicketResponse>($"/api/tickets/{t1.Id}");
        Assert.NotNull(histTicket);
        Assert.Equal("Cancelled", histTicket!.Status);
        Assert.Equal("Trek", histTicket.Brand);
    }

    [Fact]
    public async Task Ticket_Updates_EnforceTransitionMatrix_NoDuplicateHistory_And_ReassignmentRules()
    {
        using var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginStaffAsync(adminClient, "Admin");
        var (emp1Id, _, emp1Token) = await CreateAndLoginStaffAsync(adminClient, "Employee");
        var (emp2Id, _, _) = await CreateAndLoginStaffAsync(adminClient, "Employee");

        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var (custId, cycleId, phone) = await CreateCustomerAndCycleAsync(adminClient);
        var priorityId = await GetDefaultPriorityIdAsync();

        var newId = await GetStatusIdAsync("New");
        var assignedId = await GetStatusIdAsync("Assigned");
        var inProgressId = await GetStatusIdAsync("In Progress");
        var onHoldId = await GetStatusIdAsync("On Hold");
        var qcId = await GetStatusIdAsync("Quality Check");
        var readyId = await GetStatusIdAsync("Ready for Collection");
        var completedId = await GetStatusIdAsync("Completed");
        var deliveredId = await GetStatusIdAsync("Delivered");
        var cancelledId = await GetStatusIdAsync("Cancelled");

        var createResp = await adminClient.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = custId,
            CycleId = cycleId,
            PriorityId = priorityId,
            ContactPhone = phone
        });
        var ticket = await createResp.Content.ReadFromJsonAsync<CreateTicketResponse>();

        // Invalid transition New -> Quality Check => 409
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PutAsJsonAsync($"/api/tickets/{ticket!.Id}", new { StatusId = qcId })).StatusCode);

        // New -> Assigned (requires assignee)
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = assignedId })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await adminClient.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = assignedId, AssigneeId = emp1Id })).StatusCode);

        // Non-Admin cannot reassign -> 403, but can transition Assigned -> In Progress
        using var emp1Client = _factory.CreateClient();
        emp1Client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", emp1Token);
        Assert.Equal(HttpStatusCode.Forbidden, (await emp1Client.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { AssigneeId = emp2Id })).StatusCode);

        // Same-status update modifies Description without duplicating TicketStatusHistory
        Assert.Equal(HttpStatusCode.OK, (await emp1Client.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = assignedId, Description = "Checked intake" })).StatusCode);

        // Full approved transition chain
        Assert.Equal(HttpStatusCode.OK, (await emp1Client.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = inProgressId })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await emp1Client.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = onHoldId })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await emp1Client.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = inProgressId })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await emp1Client.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = qcId })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await emp1Client.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = readyId })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await emp1Client.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = qcId })).StatusCode);

        // Reject Completed / Delivered / Cancelled via generic PUT -> 409
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = completedId })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = deliveredId })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = cancelledId })).StatusCode);

        // Admin reassignment to emp2 preserves history in TicketAssignments
        Assert.Equal(HttpStatusCode.OK, (await adminClient.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { AssigneeId = emp2Id })).StatusCode);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        // Initial New + 7 actual transitions = 8 history rows (same-status update did not duplicate)
        Assert.Equal(8, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM TicketStatusHistory WHERE TicketId = @Id;", new { ticket.Id }));
        Assert.Equal(1, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM TicketAssignments WHERE TicketId = @Id AND UserId = @Emp2 AND Status = 'Active';", new { ticket.Id, Emp2 = emp2Id }));
        Assert.Equal(1, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM TicketAssignments WHERE TicketId = @Id AND UserId = @Emp1 AND Status = 'Reassigned';", new { ticket.Id, Emp1 = emp1Id }));
    }

    [Fact]
    public async Task Ticket_Cancel_AdminOnly_RequiresReason_And_BlocksLockedOrReopen()
    {
        using var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginStaffAsync(adminClient, "Admin");
        var (empId, _, empToken) = await CreateAndLoginStaffAsync(adminClient, "Employee");

        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var (custId, cycleId, phone) = await CreateCustomerAndCycleAsync(adminClient);
        var priorityId = await GetDefaultPriorityIdAsync();
        var assignedId = await GetStatusIdAsync("Assigned");
        var inProgressId = await GetStatusIdAsync("In Progress");

        var createResp = await adminClient.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = custId,
            CycleId = cycleId,
            StatusId = assignedId,
            PriorityId = priorityId,
            AssigneeId = empId,
            ContactPhone = phone
        });
        var ticket = await createResp.Content.ReadFromJsonAsync<CreateTicketResponse>();

        // Non-Admin cancel -> 403
        using var empClient = _factory.CreateClient();
        empClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);
        Assert.Equal(HttpStatusCode.Forbidden, (await empClient.PostAsJsonAsync($"/api/tickets/{ticket!.Id}/cancel", new { CancellationReason = "No auth" })).StatusCode);

        // Blank reason -> 400; missing ticket -> 404
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.PostAsJsonAsync($"/api/tickets/{ticket.Id}/cancel", new { CancellationReason = "   " })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await adminClient.PostAsJsonAsync($"/api/tickets/{Guid.NewGuid()}/cancel", new { CancellationReason = "Missing" })).StatusCode);

        // Valid cancel -> 200
        var cancelResp = await adminClient.PostAsJsonAsync($"/api/tickets/{ticket.Id}/cancel", new { CancellationReason = "Customer declined quote" });
        Assert.Equal(HttpStatusCode.OK, cancelResp.StatusCode);
        var cancelled = await cancelResp.Content.ReadFromJsonAsync<CancelTicketResponse>();
        Assert.Equal("Cancelled", cancelled!.Status);
        Assert.Equal("Customer declined quote", cancelled.CancellationReason);

        // Repeated cancel & PUT reopen -> 409
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PostAsJsonAsync($"/api/tickets/{ticket.Id}/cancel", new { CancellationReason = "Again" })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PutAsJsonAsync($"/api/tickets/{ticket.Id}", new { StatusId = inProgressId })).StatusCode);

        // Assignment history preserved
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        Assert.Equal(1, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM TicketAssignments WHERE TicketId = @Id;", new { ticket.Id }));
    }

    [Fact]
    public async Task Concurrent_TicketCreation_Versus_CustomerAndBicycleDeactivation_MaintainsInvariants()
    {
        for (var i = 0; i < 3; i++)
        {
            using var client1 = _factory.CreateClient();
            using var client2 = _factory.CreateClient();
            var (_, _, adminToken) = await CreateAndLoginStaffAsync(client1, "Admin");
            client1.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
            client2.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

            var (custId, cycleId, phone) = await CreateCustomerAndCycleAsync(client1);
            var priorityId = await GetDefaultPriorityIdAsync();

            var gate = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
            var tCreate = Task.Run(async () =>
            {
                await gate.Task;
                return await client1.PostAsJsonAsync("/api/tickets", new
                {
                    CustomerId = custId,
                    CycleId = cycleId,
                    PriorityId = priorityId,
                    ContactPhone = phone
                });
            });
            var tDelete = Task.Run(async () =>
            {
                await gate.Task;
                return i % 2 == 0
                    ? await client2.DeleteAsync($"/api/cycles/{cycleId}")
                    : await client2.DeleteAsync($"/api/customers/{custId}");
            });

            gate.SetResult();
            await Task.WhenAll(tCreate, tDelete);

            var createStatus = (await tCreate).StatusCode;
            var deleteStatus = (await tDelete).StatusCode;

            // Either ticket created first (200) and delete blocked (409), OR delete succeeded first (204) and create blocked (404)
            Assert.True(
                (createStatus == HttpStatusCode.OK && deleteStatus == HttpStatusCode.Conflict) ||
                (createStatus == HttpStatusCode.NotFound && deleteStatus == HttpStatusCode.NoContent),
                $"Unexpected race outcome: create={createStatus}, delete={deleteStatus}");
        }
    }

    [Fact]
    public async Task Concurrent_TicketAssignment_Versus_TechDeactivation_RoleRemoval_And_CenterRemoval()
    {
        var secondaryId = await GetServiceCenterIdAsync("TEST_SECONDARY");
        var mainId = await GetServiceCenterIdAsync("MAIN");
        var priorityId = await GetDefaultPriorityIdAsync();
        var assignedId = await GetStatusIdAsync("Assigned");

        foreach (var mode in new[] { "deactivate", "remove_role", "remove_center" })
        {
            using var client1 = _factory.CreateClient();
            using var client2 = _factory.CreateClient();
            var (_, _, adminToken) = await CreateAndLoginStaffAsync(client1, "Admin", assignMainCenter: true, assignSecondaryCenter: true);
            var (techId, techEmail, _) = await CreateAndLoginStaffAsync(client1, "Employee", assignMainCenter: true, assignSecondaryCenter: true);

            client1.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
            client2.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

            var (custId, cycleId, phone) = await CreateCustomerAndCycleAsync(client1);

            Guid adminRoleId;
            using (var scope = _factory.Services.CreateScope())
            {
                var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
                await using var conn = await db.CreateOpenConnectionAsync();
                adminRoleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE Name = 'Admin';");
            }

            var gate = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
            var tAssign = Task.Run(async () =>
            {
                await gate.Task;
                return await client1.PostAsJsonAsync("/api/tickets", new
                {
                    CustomerId = custId,
                    CycleId = cycleId,
                    ServiceCenterId = secondaryId,
                    StatusId = assignedId,
                    PriorityId = priorityId,
                    AssigneeId = techId,
                    ContactPhone = phone
                });
            });

            var tMutateTech = Task.Run(async () =>
            {
                await gate.Task;
                return mode switch
                {
                    "deactivate" => await client2.DeleteAsync($"/api/users/{techId}"),
                    "remove_role" => await client2.PutAsJsonAsync($"/api/users/{techId}", new
                    {
                        FirstName = "NoTechRole",
                        Email = techEmail,
                        PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
                        IsActive = true,
                        RoleIds = new[] { adminRoleId }
                    }),
                    _ => await client2.PutAsJsonAsync($"/api/users/{techId}", new
                    {
                        FirstName = "RemovedCenter",
                        Email = techEmail,
                        PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
                        IsActive = true,
                        ServiceCenterIds = new[] { mainId },
                        PrimaryServiceCenterId = mainId
                    })
                };
            });

            gate.SetResult();
            await Task.WhenAll(tAssign, tMutateTech);

            var assignStatus = (await tAssign).StatusCode;
            var mutateStatus = (await tMutateTech).StatusCode;

            Assert.True(
                (assignStatus == HttpStatusCode.OK && mutateStatus == HttpStatusCode.Conflict) ||
                (assignStatus is HttpStatusCode.BadRequest or HttpStatusCode.Forbidden && mutateStatus is HttpStatusCode.OK or HttpStatusCode.NoContent),
                $"Unexpected {mode} race outcome: assign={assignStatus}, mutate={mutateStatus}");
        }
    }

    [Fact]
    public async Task Concurrent_CompetingReassignments_And_UpdateVersusCancel_MaintainDbInvariants()
    {
        using var client1 = _factory.CreateClient();
        using var client2 = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginStaffAsync(client1, "Admin");
        var (emp1Id, _, _) = await CreateAndLoginStaffAsync(client1, "Employee");
        var (emp2Id, _, _) = await CreateAndLoginStaffAsync(client1, "Employee");

        client1.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        client2.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var (custId, cycleId, phone) = await CreateCustomerAndCycleAsync(client1);
        var priorityId = await GetDefaultPriorityIdAsync();
        var assignedId = await GetStatusIdAsync("Assigned");
        var inProgressId = await GetStatusIdAsync("In Progress");

        var createResp = await client1.PostAsJsonAsync("/api/tickets", new
        {
            CustomerId = custId,
            CycleId = cycleId,
            PriorityId = priorityId,
            ContactPhone = phone
        });
        var ticket = await createResp.Content.ReadFromJsonAsync<CreateTicketResponse>();

        // 1. Competing reassignments -> both succeed cleanly and DB has exactly 1 active LeadMechanic
        var gate1 = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var r1 = Task.Run(async () =>
        {
            await gate1.Task;
            return await client1.PutAsJsonAsync($"/api/tickets/{ticket!.Id}", new { StatusId = assignedId, AssigneeId = emp1Id });
        });
        var r2 = Task.Run(async () =>
        {
            await gate1.Task;
            return await client2.PutAsJsonAsync($"/api/tickets/{ticket!.Id}", new { StatusId = assignedId, AssigneeId = emp2Id });
        });
        gate1.SetResult();
        await Task.WhenAll(r1, r2);
        Assert.Equal(HttpStatusCode.OK, (await r1).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await r2).StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            Assert.Equal(1, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM TicketAssignments WHERE TicketId = @Id AND AssignmentRole = 'LeadMechanic' AND Status = 'Active';", new { ticket!.Id }));
        }

        // 2. Concurrent update vs cancel -> cancel succeeds (200), update either ran before (200) or rejected after (409)
        var gate2 = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var uTask = Task.Run(async () =>
        {
            await gate2.Task;
            return await client1.PutAsJsonAsync($"/api/tickets/{ticket!.Id}", new { StatusId = inProgressId });
        });
        var cTask = Task.Run(async () =>
        {
            await gate2.Task;
            return await client2.PostAsJsonAsync($"/api/tickets/{ticket!.Id}/cancel", new { CancellationReason = "Race cancel" });
        });
        gate2.SetResult();
        await Task.WhenAll(uTask, cTask);

        Assert.Equal(HttpStatusCode.OK, (await cTask).StatusCode);
        Assert.True((await uTask).StatusCode is HttpStatusCode.OK or HttpStatusCode.Conflict);
    }
}
