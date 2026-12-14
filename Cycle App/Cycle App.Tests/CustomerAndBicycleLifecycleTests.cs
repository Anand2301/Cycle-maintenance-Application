using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Cycle_App.Data;
using Cycle_App.Features.Customers.CreateCustomer;
using Cycle_App.Features.Cycles.GetCycleServiceInfo;
using CycleMaintenance.Features.Customers;
using CycleMaintenance.Features.Cycles.CreateCycle;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class CustomerAndBicycleLifecycleTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public CustomerAndBicycleLifecycleTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private async Task<(Guid UserId, string Token)> CreateAndLoginUserAsync(HttpClient client, string roleName)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"p33_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
            VALUES ('Phase33', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE)
            RETURNING Id;
            """,
            new { LastName = unique, Email = email, Phone = phone, Hash = hash });

        await conn.ExecuteAsync("""
            INSERT INTO UserRoles (UserId, RoleId)
            SELECT @UserId, Id FROM Roles WHERE Name = @RoleName;
            """,
            new { UserId = userId, RoleName = roleName });

        var resp = await client.PostAsJsonAsync("/api/auth/login", new { Login = email, Password = password });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var payload = await resp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, payload!.AccessToken);
    }

    [Fact]
    public async Task Customer_CreateRetrieveUpdate_And_PhoneEmailNormalization_Succeed()
    {
        using var client = _factory.CreateClient();
        var (_, token) = await CreateAndLoginUserAsync(client, "Employee");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var raw10Digit = $"9{Random.Shared.Next(100000000, 999999999)}";
        var rawEmail = $"  CUST_{Guid.NewGuid():N}@Example.COM  ";

        var createResp = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "  Asha Rider  ",
            PhoneNumber = raw10Digit,
            Email = rawEmail,
            Address = "12 MG Road"
        });
        Assert.Equal(HttpStatusCode.OK, createResp.StatusCode);
        var created = await createResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();
        Assert.NotNull(created);
        Assert.Equal("Asha Rider", created!.Name);
        Assert.Equal($"+91{raw10Digit}", created.PhoneNumber);
        Assert.Equal(rawEmail.Trim().ToLowerInvariant(), created.Email);
        Assert.Equal("WhatsApp", created.PreferredContactChannel);
        Assert.True(created.IsActive);

        var getResp = await client.GetAsync($"/api/customers/{created.Id}");
        Assert.Equal(HttpStatusCode.OK, getResp.StatusCode);
        var fetched = await getResp.Content.ReadFromJsonAsync<CustomerDetailResponse>();
        Assert.Equal(created.Id, fetched!.Id);

        // Update with null Email/Notes clears optional fields; overposted fields are ignored
        var updateResp = await client.PutAsJsonAsync($"/api/customers/{created.Id}", new
        {
            Name = "Asha Updated",
            PhoneNumber = raw10Digit,
            Email = (string?)null,
            Address = "45 Indiranagar",
            PreferredContactChannel = "Phone",
            Notes = (string?)null,
            CustomerCode = "FORGED-CODE",
            IsActive = false
        });
        Assert.Equal(HttpStatusCode.OK, updateResp.StatusCode);
        var updated = await updateResp.Content.ReadFromJsonAsync<CustomerDetailResponse>();
        Assert.Equal("Asha Updated", updated!.Name);
        Assert.Null(updated.Email);
        Assert.Equal("Phone", updated.PreferredContactChannel);
        Assert.NotEqual("FORGED-CODE", updated.CustomerCode);
        Assert.True(updated.IsActive);
        Assert.NotNull(updated.UpdatedAt);

        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync($"/api/customers/{Guid.NewGuid()}")).StatusCode);
    }

    [Fact]
    public async Task Customer_Validation_And_DuplicatePhoneEmail_Return400And409()
    {
        using var client = _factory.CreateClient();
        var (_, token) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        // Invalid phone -> 400
        var badPhone = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "Bad Phone",
            PhoneNumber = "123"
        });
        Assert.Equal(HttpStatusCode.BadRequest, badPhone.StatusCode);

        // Invalid channel -> 400
        var badChannel = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "Bad Channel",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            PreferredContactChannel = "Telegram"
        });
        Assert.Equal(HttpStatusCode.BadRequest, badChannel.StatusCode);

        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var email = $"dupcust_{Guid.NewGuid():N}@example.com";
        var ok = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "First Customer",
            PhoneNumber = phone,
            Email = email
        });
        Assert.Equal(HttpStatusCode.OK, ok.StatusCode);

        // Duplicate phone -> 409
        var dupPhone = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "Dup Phone",
            PhoneNumber = phone
        });
        Assert.Equal(HttpStatusCode.Conflict, dupPhone.StatusCode);

        // Duplicate email (case-insensitive) -> 409
        var dupEmail = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "Dup Email",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Email = email.ToUpperInvariant()
        });
        Assert.Equal(HttpStatusCode.Conflict, dupEmail.StatusCode);
    }

    [Fact]
    public async Task Customer_ListSearchPaginationSorting_And_SqlInjectionSafe()
    {
        using var client = _factory.CreateClient();
        var (_, token) = await CreateAndLoginUserAsync(client, "Technician");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var tag = Guid.NewGuid().ToString("N")[..8];
        foreach (var suffix in new[] { "Alpha", "Beta", "Gamma" })
        {
            var resp = await client.PostAsJsonAsync("/api/customers", new
            {
                Name = $"PageCust {tag} {suffix}",
                PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}"
            });
            Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        }

        var page1 = await client.GetFromJsonAsync<PagedCustomersResponse>(
            $"/api/customers?Search={tag}&SortBy=name&SortDir=desc&Page=1&PageSize=2");
        Assert.NotNull(page1);
        Assert.Equal(3, page1!.TotalCount);
        Assert.Equal(2, page1.Items.Count);
        Assert.EndsWith("Gamma", page1.Items[0].Name);
        Assert.EndsWith("Beta", page1.Items[1].Name);

        var page2 = await client.GetFromJsonAsync<PagedCustomersResponse>(
            $"/api/customers?Search={tag}&SortBy=name&SortDir=desc&Page=2&PageSize=2");
        Assert.Single(page2!.Items);
        Assert.EndsWith("Alpha", page2.Items[0].Name);

        // SQL-injection-like search string is parameterized safely
        var sqli = await client.GetFromJsonAsync<PagedCustomersResponse>(
            "/api/customers?Search=%27%20OR%201%3D1%20--&SortBy=invalidCol;DROP");
        Assert.NotNull(sqli);
        Assert.Empty(sqli!.Items);
    }

    [Fact]
    public async Task Customer_SoftDelete_BlocksOpenTickets_PreservesLinkedCycles_And_RepeatedDeleteReturns404()
    {
        using var client = _factory.CreateClient();
        var (adminId, token) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var custPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var custResp = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "Cust To Deactivate",
            PhoneNumber = custPhone
        });
        var customer = await custResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();

        var cycleResp = await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = customer!.Id,
            Brand = "Trek",
            Model = "Domane",
            SerialNumber = $"SN-{Guid.NewGuid():N}"[..16]
        });
        Assert.Equal(HttpStatusCode.OK, cycleResp.StatusCode);
        var cycle = await cycleResp.Content.ReadFromJsonAsync<CreateCycleResponse>();

        Guid ticketId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            ticketId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Tickets (
                    ServiceCenterId, CustomerId, CycleId, ContactPhone, StatusId, PriorityId, CreatedBy
                )
                SELECT
                    (SELECT Id FROM ServiceCenters WHERE Code = 'MAIN'),
                    @CustomerId,
                    @CycleId,
                    @Phone,
                    (SELECT Id FROM Statuses WHERE Name = 'New'),
                    (SELECT Id FROM Priorities LIMIT 1),
                    @AdminId
                RETURNING Id;
                """,
                new { CustomerId = customer.Id, CycleId = cycle!.Id, Phone = custPhone, AdminId = adminId });
        }

        // Open ticket blocks soft-deactivation -> 409
        Assert.Equal(HttpStatusCode.Conflict, (await client.DeleteAsync($"/api/customers/{customer.Id}")).StatusCode);

        // Move ticket to Cancelled (terminal)
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await using var tx = await conn.BeginTransactionWithActorAsync(adminId);
            await conn.ExecuteAsync("""
                UPDATE Tickets
                SET StatusId = (SELECT Id FROM Statuses WHERE Name = 'Cancelled'),
                    CancellationReason = 'Phase 03.3 customer delete test'
                WHERE Id = @TicketId;
                """,
                new { TicketId = ticketId },
                transaction: tx);
            await tx.CommitAsync();
        }

        // First DELETE -> 204, repeated DELETE -> 404, GET/PUT -> 404
        Assert.Equal(HttpStatusCode.NoContent, (await client.DeleteAsync($"/api/customers/{customer.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.DeleteAsync($"/api/customers/{customer.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync($"/api/customers/{customer.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.PutAsJsonAsync($"/api/customers/{customer.Id}", new
        {
            Name = "Revive",
            PhoneNumber = custPhone
        })).StatusCode);

        // Linked cycle and ticket history remain preserved in DB
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            Assert.Equal(1, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM Cycles WHERE Id = @Id;", new { Id = cycle.Id }));
            Assert.Equal(1, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM Tickets WHERE Id = @Id;", new { Id = ticketId }));
        }
    }

    [Fact]
    public async Task Bicycle_Create_RequiresBrandModelSerial_ValidatesCustomer_And_EnforcesSerialUniqueness()
    {
        using var client = _factory.CreateClient();
        var (_, token) = await CreateAndLoginUserAsync(client, "Employee");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var custResp = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "Cycle Owner",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}"
        });
        var customer = await custResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();

        // Missing Brand, Model, SerialNumber individually -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = customer!.Id,
            Brand = "   ",
            Model = "FX 3",
            SerialNumber = "SN-1"
        })).StatusCode);

        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = customer.Id,
            Brand = "Trek",
            Model = "",
            SerialNumber = "SN-2"
        })).StatusCode);

        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = customer.Id,
            Brand = "Trek",
            Model = "FX 3",
            SerialNumber = "  "
        })).StatusCode);

        // Missing/non-existent customer -> 404
        Assert.Equal(HttpStatusCode.NotFound, (await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = Guid.NewGuid(),
            Brand = "Trek",
            Model = "FX 3",
            SerialNumber = $"SN-{Guid.NewGuid():N}"[..16]
        })).StatusCode);

        // Inactive customer -> 400
        Guid inactiveCustId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            inactiveCustId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO CustomerProfiles (Name, PhoneNumber, IsActive)
                VALUES ('Inactive Owner', @Phone, FALSE)
                RETURNING Id;
                """,
                new { Phone = $"+919{Random.Shared.Next(100000000, 999999999)}" });
        }

        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = inactiveCustId,
            Brand = "Trek",
            Model = "FX 3",
            SerialNumber = $"SN-{Guid.NewGuid():N}"[..16]
        })).StatusCode);

        // Valid creation with optional specs omitted
        var serial = $"sn-{Guid.NewGuid().ToString("N")[..10]}";
        var okCreate = await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = customer.Id,
            Brand = "Giant",
            Model = "Escape 3",
            SerialNumber = serial
        });
        Assert.Equal(HttpStatusCode.OK, okCreate.StatusCode);
        var created = await okCreate.Content.ReadFromJsonAsync<CreateCycleResponse>();
        Assert.Equal("Giant", created!.Brand);
        Assert.Equal("Other", created.BicycleType);
        Assert.NotEqual(Guid.Empty, created.QrToken);

        // Duplicate serial (case-insensitive + whitespace) -> 409
        var dupSerial = await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = customer.Id,
            Brand = "Giant",
            Model = "Escape 2",
            SerialNumber = $"  {serial.ToUpperInvariant()}  "
        });
        Assert.Equal(HttpStatusCode.Conflict, dupSerial.StatusCode);
    }

    [Fact]
    public async Task Bicycle_LegacyNullBrandSerial_Readable_FullUpdateValidates_And_PreservesQrAndCustomerId()
    {
        using var client = _factory.CreateClient();
        var (_, token) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var custResp = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "Legacy Owner",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}"
        });
        var customer = await custResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();

        Guid legacyCycleId;
        Guid originalQrToken;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var row = await conn.QuerySingleAsync<(Guid Id, Guid QrToken)>("""
                INSERT INTO Cycles (CustomerId, Brand, Model, SerialNumber)
                VALUES (@CustomerId, NULL, 'Legacy Roadster', NULL)
                RETURNING Id, QrToken;
                """,
                new { CustomerId = customer!.Id });
            legacyCycleId = row.Id;
            originalQrToken = row.QrToken;
        }

        // Readable via GET /api/cycles/{id}, GET /api/cycles?CustomerId=..., and service-info
        var byId = await client.GetFromJsonAsync<GetCyclesResponse>($"/api/cycles/{legacyCycleId}");
        Assert.NotNull(byId);
        Assert.Null(byId!.Brand);
        Assert.Null(byId.SerialNumber);

        var list = await client.GetFromJsonAsync<List<GetCyclesResponse>>($"/api/cycles?CustomerId={customer!.Id}");
        Assert.Contains(list!, c => c.Id == legacyCycleId && c.Brand == null);

        var svcInfo = await client.GetFromJsonAsync<GetCycleServiceInfoResponse>($"/api/cycles/{legacyCycleId}/service-info");
        Assert.NotNull(svcInfo);
        Assert.Null(svcInfo!.Brand);

        // Full PUT requires Brand and SerialNumber -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PutAsJsonAsync($"/api/cycles/{legacyCycleId}", new
        {
            Brand = "",
            Model = "Legacy Roadster",
            SerialNumber = "NEW-SN-1"
        })).StatusCode);

        // Reassigning CustomerId via PUT -> 409
        var newSerial = $"LEG-{Guid.NewGuid().ToString("N")[..8]}";
        Assert.Equal(HttpStatusCode.Conflict, (await client.PutAsJsonAsync($"/api/cycles/{legacyCycleId}", new
        {
            CustomerId = Guid.NewGuid(),
            Brand = "Hercules",
            Model = "Legacy Roadster",
            SerialNumber = newSerial
        })).StatusCode);

        // Valid full PUT preserves QrToken & CustomerId
        var okUpdate = await client.PutAsJsonAsync($"/api/cycles/{legacyCycleId}", new
        {
            Brand = "Hercules",
            Model = "Legacy Roadster Pro",
            SerialNumber = newSerial,
            BicycleType = "Hybrid",
            Colour = "Matte Black"
        });
        Assert.Equal(HttpStatusCode.OK, okUpdate.StatusCode);
        var updated = await okUpdate.Content.ReadFromJsonAsync<GetCyclesResponse>();
        Assert.Equal("Hercules", updated!.Brand);
        Assert.Equal(originalQrToken, updated.QrToken);
        Assert.Equal(customer.Id, updated.CustomerId);
    }

    [Fact]
    public async Task Bicycle_SoftDelete_BlocksOpenTickets_PreservesHistory_And_RepeatedDeleteReturns404()
    {
        using var client = _factory.CreateClient();
        var (adminId, token) = await CreateAndLoginUserAsync(client, "Admin");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var custPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var custResp = await client.PostAsJsonAsync("/api/customers", new
        {
            Name = "Cycle Delete Owner",
            PhoneNumber = custPhone
        });
        var customer = await custResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();

        var cycleResp = await client.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = customer!.Id,
            Brand = "Cannondale",
            Model = "Quick 4",
            SerialNumber = $"CD-{Guid.NewGuid():N}"[..16]
        });
        var cycle = await cycleResp.Content.ReadFromJsonAsync<CreateCycleResponse>();

        Guid ticketId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            ticketId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Tickets (
                    ServiceCenterId, CustomerId, CycleId, ContactPhone, StatusId, PriorityId, CreatedBy
                )
                SELECT
                    (SELECT Id FROM ServiceCenters WHERE Code = 'MAIN'),
                    @CustomerId,
                    @CycleId,
                    @Phone,
                    (SELECT Id FROM Statuses WHERE Name = 'In Progress'),
                    (SELECT Id FROM Priorities LIMIT 1),
                    @AdminId
                RETURNING Id;
                """,
                new { CustomerId = customer.Id, CycleId = cycle!.Id, Phone = custPhone, AdminId = adminId });
        }

        Assert.Equal(HttpStatusCode.Conflict, (await client.DeleteAsync($"/api/cycles/{cycle.Id}")).StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await using var tx = await conn.BeginTransactionWithActorAsync(adminId);
            await conn.ExecuteAsync("""
                UPDATE Tickets
                SET StatusId = (SELECT Id FROM Statuses WHERE Name = 'Cancelled'),
                    CancellationReason = 'Phase 03.3 bicycle delete test'
                WHERE Id = @TicketId;
                """,
                new { TicketId = ticketId },
                transaction: tx);
            await tx.CommitAsync();
        }

        Assert.Equal(HttpStatusCode.NoContent, (await client.DeleteAsync($"/api/cycles/{cycle.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.DeleteAsync($"/api/cycles/{cycle.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync($"/api/cycles/{cycle.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync($"/api/cycles/{cycle.Id}/service-info")).StatusCode);
    }

    [Fact]
    public async Task CustomerAndBicycle_DenyAnonymousAndCustomerRole_WhileAllowingStaff()
    {
        using var anonClient = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/customers")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/cycles")).StatusCode);

        using var custClient = _factory.CreateClient();
        var (_, customerToken) = await CreateAndLoginUserAsync(custClient, "Customer");
        custClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", customerToken);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/customers")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.PostAsJsonAsync("/api/customers", new { Name = "X", PhoneNumber = "+919876543210" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/cycles")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.PostAsJsonAsync("/api/cycles", new { CustomerId = Guid.NewGuid(), Brand = "B", Model = "M", SerialNumber = "S" })).StatusCode);

        // Phase 03.4 reconciliation: Employee and Technician cannot DELETE customers or bicycles (Admin only)
        using var adminClient = _factory.CreateClient();
        var (_, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var custResp = await adminClient.PostAsJsonAsync("/api/customers", new
        {
            Name = "Auth Delete Target",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}"
        });
        var cust = await custResp.Content.ReadFromJsonAsync<CreateCustomerResponse>();
        var cycResp = await adminClient.PostAsJsonAsync("/api/cycles", new
        {
            CustomerId = cust!.Id,
            Brand = "Trek",
            Model = "Marlin 5",
            SerialNumber = $"AUTH-{Guid.NewGuid():N}"[..16]
        });
        var cyc = await cycResp.Content.ReadFromJsonAsync<CreateCycleResponse>();

        foreach (var staffRole in new[] { "Employee", "Technician" })
        {
            using var staffClient = _factory.CreateClient();
            var (_, staffToken) = await CreateAndLoginUserAsync(staffClient, staffRole);
            staffClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", staffToken);
            Assert.Equal(HttpStatusCode.Forbidden, (await staffClient.DeleteAsync($"/api/customers/{cust.Id}")).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await staffClient.DeleteAsync($"/api/cycles/{cyc!.Id}")).StatusCode);
        }

        // Admin succeeds
        Assert.Equal(HttpStatusCode.NoContent, (await adminClient.DeleteAsync($"/api/cycles/{cyc!.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await adminClient.DeleteAsync($"/api/customers/{cust.Id}")).StatusCode);
    }
}
