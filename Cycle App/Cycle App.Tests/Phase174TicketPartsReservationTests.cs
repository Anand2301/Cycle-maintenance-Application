using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase174TicketPartsReservationTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase174TicketPartsReservationTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private async Task<(Guid UserId, Guid MainCenterId, string Token)> CreateAndLoginStaffAsync(HttpClient client, string roleName)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var uniq = Guid.NewGuid().ToString("N")[..8];
        var email = $"p174_{roleName.ToLowerInvariant()}_{uniq}@example.com";
        var phone = $"+9197{Random.Shared.Next(10000000, 99999999)}";
        const string pass = "ValidPass123!";
        var hash = hasher.HashPassword(pass);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO public.Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
            VALUES ('P174', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE, 1)
            RETURNING Id;
            """, new { LastName = uniq, Email = email, Phone = phone, Hash = hash });

        var roleId = await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM public.Roles WHERE LOWER(Name) = LOWER(@RoleName);",
            new { RoleName = roleName });
        await conn.ExecuteAsync(
            "INSERT INTO public.UserRoles (UserId, RoleId) VALUES (@UserId, @RoleId);",
            new { UserId = userId, RoleId = roleId });

        var mainCenterId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'MAIN';");
        await conn.ExecuteAsync(
            "INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@UserId, @CenterId, TRUE);",
            new { UserId = userId, CenterId = mainCenterId });

        var loginResp = await client.PostAsJsonAsync("/api/auth/login", new { login = email, password = pass });
        loginResp.EnsureSuccessStatusCode();
        var payload = await loginResp.Content.ReadFromJsonAsync<JsonElement>();
        return (userId, mainCenterId, payload.GetProperty("accessToken").GetString()!);
    }

    private static HttpRequestMessage AuthReq(HttpMethod method, string url, string token, object? body = null)
    {
        var req = new HttpRequestMessage(method, url);
        req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        if (body is not null) req.Content = JsonContent.Create(body);
        return req;
    }

    private async Task<(Guid CustomerId, Guid CycleId, Guid StatusId, Guid PriorityId)> SeedCustomerCycleAsync(Guid centerId, Guid actorId)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var uniq = Guid.NewGuid().ToString("N")[..8];
        var custId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO public.CustomerProfiles (Name, PhoneNumber, IsActive)
            VALUES (@Name, @Phone, TRUE)
            RETURNING Id;
            """, new { Name = $"P174 Cust {uniq}", Phone = $"+9196{Random.Shared.Next(10000000, 99999999)}" });

        var cycleId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO public.Cycles (CustomerId, Brand, Model, SerialNumber, BicycleType, IsActive)
            VALUES (@CustId, 'Trek', 'FX2', @Serial, 'Hybrid', TRUE)
            RETURNING Id;
            """, new { CustId = custId, Serial = $"P174-{uniq}" });

        var statusId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE IsTerminal = FALSE ORDER BY DisplayOrder ASC LIMIT 1;");
        var priorityId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Priorities ORDER BY DisplayOrder ASC LIMIT 1;");
        return (custId, cycleId, statusId, priorityId);
    }

    private async Task<(Guid SupplierId, Guid ProductId)> SetupStockedPartAsync(HttpClient client, string adminToken, int qty1, decimal cost1, int qty2 = 0, decimal cost2 = 0)
    {
        var uniq = Guid.NewGuid().ToString("N")[..8];
        var supResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/suppliers", adminToken, new
        {
            name = $"P174 Sup {uniq}",
            phone = $"+9195{Random.Shared.Next(10000000, 99999999)}",
            address = "Test Address"
        }));
        supResp.EnsureSuccessStatusCode();
        var supId = (await supResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();

        var partResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"P174 Brake Pad {uniq}",
            sku = $"P174-{uniq}",
            hsnSacCode = "8714",
            purchaseCost = cost1,
            sellingPrice = 250m,
            gstRate = 5m
        }));
        partResp.EnsureSuccessStatusCode();
        var partId = (await partResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();

        async Task PostPurchase(int q, decimal c)
        {
            var purResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases", adminToken, new
            {
                supplierId = supId,
                purchaseDate = "2026-12-20",
                taxEligibility = "Ineligible",
                items = new[] { new { productId = partId, quantity = q, enteredUnitCost = c, taxMode = "Exclusive", gstRate = 0m } }
            }));
            purResp.EnsureSuccessStatusCode();
            var purId = (await purResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
            var postResp = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/purchases/{purId}/post", adminToken, new
            {
                paymentMethod = "Cash",
                idempotencyKey = Guid.NewGuid().ToString("N")
            }));
            postResp.EnsureSuccessStatusCode();
        }

        await PostPurchase(qty1, cost1);
        if (qty2 > 0) await PostPurchase(qty2, cost2);

        return (supId, partId);
    }

    [Fact]
    public async Task H1_FullLifecycle_Reserve_ConfirmPartialUse_ReleaseOnCancel_AutoInvoice_WipAndCogsReconcile()
    {
        using var client = _factory.CreateClient();
        var (adminId, centerId, adminTok) = await CreateAndLoginStaffAsync(client, "Admin");
        var (techId, _, techTok) = await CreateAndLoginStaffAsync(client, "Technician");
        var (_, partId) = await SetupStockedPartAsync(client, adminTok, 10, 150m, 20, 180m);
        var (custId, cycleId, statusId, priorityId) = await SeedCustomerCycleAsync(centerId, adminId);

        // Save Ticket A requesting 2 -> Physical 30, Reserved 2, Available 28
        var tAResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/tickets", adminTok, new
        {
            customerId = custId,
            cycleId,
            statusId,
            priorityId,
            assigneeId = techId,
            contactPhone = "+919600001111",
            description = "Ticket A",
            parts = new[] { new { productId = partId, quantity = 2 } }
        }));
        Assert.Equal(HttpStatusCode.OK, tAResp.StatusCode);
        var tAJson = await tAResp.Content.ReadFromJsonAsync<JsonElement>();
        var ticketAId = tAJson.GetProperty("id").GetGuid();
        var lineAId = tAJson.GetProperty("parts")[0].GetProperty("id").GetGuid();

        // Save Ticket B requesting 5 -> Physical 30, Reserved 7, Available 23
        var tBResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/tickets", adminTok, new
        {
            customerId = custId,
            cycleId,
            statusId,
            priorityId,
            assigneeId = techId,
            contactPhone = "+919600001112",
            description = "Ticket B",
            parts = new[] { new { productId = partId, quantity = 5 } }
        }));
        Assert.Equal(HttpStatusCode.OK, tBResp.StatusCode);
        var ticketBId = (await tBResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();

        // Tech confirms 1 used, then remaining 1 used -> Physical 28, Reserved 5, Available 23
        var key1 = Guid.NewGuid().ToString("N");
        var u1 = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketAId}/parts/{lineAId}/confirm-use", techTok, new { quantity = 1, idempotencyKey = key1 }));
        Assert.Equal(HttpStatusCode.OK, u1.StatusCode);

        // Retry with same idempotencyKey -> replay without double deduction
        var u1Retry = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketAId}/parts/{lineAId}/confirm-use", techTok, new { quantity = 1, idempotencyKey = key1 }));
        Assert.Equal(HttpStatusCode.OK, u1Retry.StatusCode);
        Assert.True((await u1Retry.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("usageEvent").GetProperty("idempotentReplay").GetBoolean());

        var u2 = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketAId}/parts/{lineAId}/confirm-use", techTok, new { quantity = 1, idempotencyKey = Guid.NewGuid().ToString("N") }));
        Assert.Equal(HttpStatusCode.OK, u2.StatusCode);

        // Cancel Ticket B -> releases 5 -> Physical 28, Reserved 0, Available 28
        var cancelB = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketBId}/cancel", adminTok, new { cancellationReason = "Customer cancelled" }));
        Assert.Equal(HttpStatusCode.OK, cancelB.StatusCode);

        // Transition Ticket A to Ready for Collection before completion
        using (var s = _factory.Services.CreateScope())
        {
            var db2 = s.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn2 = await db2.CreateOpenConnectionAsync();
            var readyId = await conn2.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE Name = 'Ready for Collection';");
            await conn2.ExecuteAsync("UPDATE public.Tickets SET StatusId = @ReadyId WHERE Id = @Id;", new { ReadyId = readyId, Id = ticketAId });
        }

        // Complete Ticket A -> auto-populate invoice -> issue -> pay
        var compA = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketAId}/complete", adminTok, new { finalAmount = 525m }));
        Assert.Equal(HttpStatusCode.OK, compA.StatusCode);

        var draftResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", adminTok, new
        {
            ticketId = ticketAId,
            taxMode = "Exclusive",
            items = Array.Empty<object>()
        }));
        Assert.Equal(HttpStatusCode.Created, draftResp.StatusCode);
        var draftJson = await draftResp.Content.ReadFromJsonAsync<JsonElement>();
        var invId = draftJson.GetProperty("id").GetGuid();
        Assert.Equal(500m, draftJson.GetProperty("subTotal").GetDecimal());
        Assert.Equal(25m, draftJson.GetProperty("totalTaxAmount").GetDecimal());
        Assert.Equal(525m, draftJson.GetProperty("grandTotal").GetDecimal());

        var issueResp = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{invId}/issue", adminTok, new { }));
        Assert.Equal(HttpStatusCode.OK, issueResp.StatusCode);

        var payResp = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{invId}/payments", adminTok, new { amount = 525m, paymentMethod = "Cash" }));
        Assert.Equal(HttpStatusCode.OK, payResp.StatusCode);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var sci = await conn.QuerySingleAsync<(int OnHand, int Reserved, decimal Avg, decimal Val)>("""
            SELECT QuantityOnHand, ReservedQuantity, AverageUnitCost, TotalInventoryValue
            FROM public.ServiceCenterInventory
            WHERE ServiceCenterId = @CenterId AND ProductId = @PartId;
            """, new { CenterId = centerId, PartId = partId });
        Assert.Equal(28, sci.OnHand);
        Assert.Equal(0, sci.Reserved);
        Assert.Equal(170.0000m, sci.Avg);
        Assert.Equal(4760.00m, sci.Val);

        var unbalanced = await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.JournalEntries WHERE TotalDebit <> TotalCredit;");
        Assert.Equal(0, unbalanced);
    }

    [Fact]
    public async Task H2_ConcurrentCompetingReservations_AllowsOnlyOneWinner()
    {
        using var client = _factory.CreateClient();
        var (adminId, centerId, adminTok) = await CreateAndLoginStaffAsync(client, "Admin");
        var (techId, _, _) = await CreateAndLoginStaffAsync(client, "Technician");
        var (_, partId) = await SetupStockedPartAsync(client, adminTok, 1, 150m);
        var (custId, cycleId, statusId, priorityId) = await SeedCustomerCycleAsync(centerId, adminId);

        var task1 = client.SendAsync(AuthReq(HttpMethod.Post, "/api/tickets", adminTok, new
        {
            customerId = custId, cycleId, statusId, priorityId, assigneeId = techId,
            contactPhone = "+919600002221", description = "Race 1",
            parts = new[] { new { productId = partId, quantity = 1 } }
        }));
        var task2 = client.SendAsync(AuthReq(HttpMethod.Post, "/api/tickets", adminTok, new
        {
            customerId = custId, cycleId, statusId, priorityId, assigneeId = techId,
            contactPhone = "+919600002222", description = "Race 2",
            parts = new[] { new { productId = partId, quantity = 1 } }
        }));

        var results = await Task.WhenAll(task1, task2);
        var okCount = results.Count(r => r.StatusCode == HttpStatusCode.OK);
        var conflictCount = results.Count(r => r.StatusCode == HttpStatusCode.Conflict);
        Assert.Equal(1, okCount);
        Assert.Equal(1, conflictCount);
    }

    [Fact]
    public async Task H3_H4_AuthOnlyAssignedTech_EarlyIssueAndPostIssueReconcile_And_MismatchFlagged()
    {
        using var client = _factory.CreateClient();
        var (adminId, centerId, adminTok) = await CreateAndLoginStaffAsync(client, "Admin");
        var (techId, _, techTok) = await CreateAndLoginStaffAsync(client, "Technician");
        var (_, _, otherTechTok) = await CreateAndLoginStaffAsync(client, "Technician");
        var (_, partId) = await SetupStockedPartAsync(client, adminTok, 5, 100m);
        var (custId, cycleId, statusId, priorityId) = await SeedCustomerCycleAsync(centerId, adminId);

        var tResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/tickets", adminTok, new
        {
            customerId = custId, cycleId, statusId, priorityId, assigneeId = techId,
            contactPhone = "+919600003331", description = "Early issue test",
            parts = new[] { new { productId = partId, quantity = 2 } }
        }));
        var tJson = await tResp.Content.ReadFromJsonAsync<JsonElement>();
        var ticketId = tJson.GetProperty("id").GetGuid();
        var lineId = tJson.GetProperty("parts")[0].GetProperty("id").GetGuid();

        // Admin and unassigned tech cannot confirm physical use
        var adminUse = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketId}/parts/{lineId}/confirm-use", adminTok, new { quantity = 1, idempotencyKey = "k-adm" }));
        Assert.Equal(HttpStatusCode.Forbidden, adminUse.StatusCode);
        var otherUse = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketId}/parts/{lineId}/confirm-use", otherTechTok, new { quantity = 1, idempotencyKey = "k-oth" }));
        Assert.Equal(HttpStatusCode.Forbidden, otherUse.StatusCode);

        // Early issue BEFORE use: invoice succeeds, stock stays 5 physical / 2 reserved
        var draftResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", adminTok, new { ticketId, taxMode = "Exclusive", items = Array.Empty<object>() }));
        Assert.Equal(HttpStatusCode.Created, draftResp.StatusCode);
        var invId = (await draftResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
        var issueResp = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{invId}/issue", adminTok, new { }));
        Assert.Equal(HttpStatusCode.OK, issueResp.StatusCode);

        // Tech confirms 1 unit used post-issue, then ticket completes (releasing remaining 1 -> mismatch flagged!)
        var use1 = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketId}/parts/{lineId}/confirm-use", techTok, new { quantity = 1, idempotencyKey = "k-post-1" }));
        Assert.Equal(HttpStatusCode.OK, use1.StatusCode);

        using (var s = _factory.Services.CreateScope())
        {
            var db2 = s.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn2 = await db2.CreateOpenConnectionAsync();
            var readyId = await conn2.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE Name = 'Ready for Collection';");
            await conn2.ExecuteAsync("UPDATE public.Tickets SET StatusId = @ReadyId WHERE Id = @Id;", new { ReadyId = readyId, Id = ticketId });
        }

        var comp = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketId}/complete", adminTok, new { finalAmount = 525m }));
        Assert.Equal(HttpStatusCode.OK, comp.StatusCode);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var flags = await conn.QuerySingleAsync<(bool HasPending, bool HasConflict)>(
            "SELECT HasPendingPartConsumption, HasReconciliationConflict FROM public.Invoices WHERE Id = @Id;",
            new { Id = invId });
        Assert.True(flags.HasPending);
        Assert.True(flags.HasConflict);
    }
}
