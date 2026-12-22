using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase176ConcurrencyTimingAndSecurityTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase176ConcurrencyTimingAndSecurityTests(ApiIntegrationTests.TestWebAppFactory factory)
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
        var email = $"p176_{roleName.ToLowerInvariant()}_{uniq}@example.com";
        var phone = $"+9194{Random.Shared.Next(10000000, 99999999)}";
        const string pass = "ValidPass123!";
        var hash = hasher.HashPassword(pass);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO public.Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
            VALUES ('P176', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE, 1)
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

    private async Task<(Guid CustomerId, Guid CycleId, Guid StatusId, Guid PriorityId)> SeedCustomerCycleAsync()
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var uniq = Guid.NewGuid().ToString("N")[..8];
        var custId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO public.CustomerProfiles (Name, PhoneNumber, IsActive)
            VALUES (@Name, @Phone, TRUE)
            RETURNING Id;
            """, new { Name = $"P176 Cust {uniq}", Phone = $"+9193{Random.Shared.Next(10000000, 99999999)}" });

        var cycleId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO public.Cycles (CustomerId, Brand, Model, SerialNumber, BicycleType, IsActive)
            VALUES (@CustId, 'Giant', 'Escape 3', @Serial, 'Hybrid', TRUE)
            RETURNING Id;
            """, new { CustId = custId, Serial = $"P176-{uniq}" });

        var statusId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE IsTerminal = FALSE ORDER BY DisplayOrder ASC LIMIT 1;");
        var priorityId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Priorities ORDER BY DisplayOrder ASC LIMIT 1;");
        return (custId, cycleId, statusId, priorityId);
    }

    [Fact]
    public async Task ConcurrentNormalizedSkuCreate_10Pairs_OnlyOneSucceedsPerPair()
    {
        var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");

        for (var i = 0; i < 10; i++)
        {
            var uniq = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();
            var baseSku = $"RACE{i}{uniq}";
            var t1 = client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
            {
                name = $"Race Part A {i} {uniq}",
                sku = baseSku,
                hsnSacCode = "8714",
                purchaseCost = 100m,
                sellingPrice = 200m
            }));
            var t2 = client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
            {
                name = $"Race Part B {i} {uniq}",
                sku = $"  {baseSku.ToLowerInvariant()}  ",
                hsnSacCode = "8714",
                purchaseCost = 100m,
                sellingPrice = 200m
            }));

            var results = await Task.WhenAll(t1, t2);
            Assert.Single(results, r => r.StatusCode == HttpStatusCode.Created);
            Assert.Single(results, r => r.StatusCode == HttpStatusCode.Conflict);
        }
    }

    [Fact]
    public async Task ConcurrentCompetingTicketsForLastUnit_10Rounds_OnlyOneWins()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");
        var (techId, _, _) = await CreateAndLoginStaffAsync(client, "Technician");
        var uniq = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();

        var partResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Contention Part {uniq}",
            sku = $"CNT{uniq}",
            hsnSacCode = "8714",
            purchaseCost = 100m,
            sellingPrice = 200m,
            gstRate = 5m
        }));
        partResp.EnsureSuccessStatusCode();
        var partId = (await partResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();

        // Stock exactly 10 units -> 10 rounds competing for 1 unit each would leave 0, so let's stock 10 units and compete 10 rounds of 1 unit vs 1 unit? Wait: each round competes for remaining=1 if we stock 10 and take 1? No, 10 rounds: stock 10 -> 9 left? Better: stock 10, in each round compete for (10 - i) units? Actually if 1 succeeds per round for 1 unit, after 10 rounds 0 left, but in round 0, 2 tickets for 1 unit both fit in 10! So in each round, compete for ALL remaining (10 - i) units!
        var batchResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch", adminToken, new
        {
            serviceCenterId = mainCenterId,
            groups = new[]
            {
                new
                {
                    groupKey = "g1",
                    items = new[] { new { productId = partId, quantity = 10, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 0m } }
                }
            }
        }));
        batchResp.EnsureSuccessStatusCode();
        var batchId = (await batchResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("incomingBatchId").GetGuid();
        (await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch/post", adminToken, new { incomingBatchId = batchId, paymentMethod = "Cash" }))).EnsureSuccessStatusCode();

        var (custId, cycleId, statusId, priorityId) = await SeedCustomerCycleAsync();

        // 10 rounds: each round two concurrent tickets request ALL 10 units (after round 0, release by cancelling the winner so 10 remain available for next round)
        for (var round = 0; round < 10; round++)
        {
            var r1 = client.SendAsync(AuthReq(HttpMethod.Post, "/api/tickets", adminToken, new
            {
                customerId = custId,
                cycleId,
                statusId,
                priorityId,
                assigneeId = techId,
                contactPhone = "+919300001111",
                description = $"Race R{round} A",
                parts = new[] { new { productId = partId, quantity = 10 } }
            }));
            var r2 = client.SendAsync(AuthReq(HttpMethod.Post, "/api/tickets", adminToken, new
            {
                customerId = custId,
                cycleId,
                statusId,
                priorityId,
                assigneeId = techId,
                contactPhone = "+919300001111",
                description = $"Race R{round} B",
                parts = new[] { new { productId = partId, quantity = 10 } }
            }));

            var res = await Task.WhenAll(r1, r2);
            Assert.Single(res, r => r.StatusCode == HttpStatusCode.OK);
            Assert.Single(res, r => r.StatusCode == HttpStatusCode.Conflict);

            var winner = res.First(r => r.StatusCode == HttpStatusCode.OK);
            var winId = (await winner.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
            (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{winId}/cancel", adminToken, new { cancellationReason = "Release for next race round" }))).EnsureSuccessStatusCode();
        }

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        var inv = await conn.QuerySingleAsync<(int OnHand, int Reserved)>(
            "SELECT QuantityOnHand, ReservedQuantity FROM public.ServiceCenterInventory WHERE ServiceCenterId = @C AND ProductId = @P;",
            new { C = mainCenterId, P = partId });
        Assert.Equal(10, inv.OnHand);
        Assert.Equal(0, inv.Reserved);
    }

    [Fact]
    public async Task EarlyIssueBeforeUsage_PendingCost_ThenPartialUseAndRelease_PreservesIssuedSnapshot()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");
        var (techId, _, techToken) = await CreateAndLoginStaffAsync(client, "Technician");
        var uniq = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();

        var partResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Early Bill Part {uniq}",
            sku = $"EBP{uniq}",
            hsnSacCode = "8714",
            purchaseCost = 168m,
            sellingPrice = 250m,
            gstRate = 5m
        }));
        var partId = (await partResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();

        var purResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = (Guid?)null,
            items = new[] { new { productId = partId, quantity = 25, enteredUnitCost = 168m, taxMode = "Exclusive", gstRate = 0m } }
        }));
        var purId = (await purResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
        (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/purchases/{purId}/post", adminToken, new { paymentMethod = "Cash" }))).EnsureSuccessStatusCode();

        var (custId, cycleId, statusId, priorityId) = await SeedCustomerCycleAsync();
        var tResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/tickets", adminToken, new
        {
            customerId = custId,
            cycleId,
            statusId,
            priorityId,
            assigneeId = techId,
            contactPhone = "+919300002222",
            description = "Early invoice timing check",
            parts = new[] { new { productId = partId, quantity = 2 } }
        }));
        tResp.EnsureSuccessStatusCode();
        var tJson = await tResp.Content.ReadFromJsonAsync<JsonElement>();
        var ticketId = tJson.GetProperty("id").GetGuid();
        var lineId = tJson.GetProperty("parts")[0].GetProperty("id").GetGuid();

        // Issue invoice early before usage
        var draftInvResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", adminToken, new
        {
            ticketId,
            taxMode = "Exclusive",
            additionalServiceCharge = 0m
        }));
        draftInvResp.EnsureSuccessStatusCode();
        var draftInv = await draftInvResp.Content.ReadFromJsonAsync<JsonElement>();
        var invId = draftInv.GetProperty("id").GetGuid();
        Assert.Equal(525.00m, draftInv.GetProperty("grandTotal").GetDecimal());

        (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{invId}/issue", adminToken, new { }))).EnsureSuccessStatusCode();

        // Verify physical 25, reserved 2, available 23
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var inv = await conn.QuerySingleAsync<(int OnHand, int Reserved)>(
                "SELECT QuantityOnHand, ReservedQuantity FROM public.ServiceCenterInventory WHERE ServiceCenterId = @C AND ProductId = @P;",
                new { C = mainCenterId, P = partId });
            Assert.Equal(25, inv.OnHand);
            Assert.Equal(2, inv.Reserved);
        }

        // Technician confirms 1 unit used, then cancel/release remaining 1
        (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketId}/parts/{lineId}/confirm-use", techToken, new
        {
            quantity = 1,
            idempotencyKey = Guid.NewGuid().ToString("N")
        }))).EnsureSuccessStatusCode();

        // Cancel ticket or complete to release unused 1 -> physical 24, reserved 0, COGS 168, issued invoice GrandTotal still 525
        (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketId}/cancel", adminToken, new { cancellationReason = "Partial use mismatch test" }))).EnsureSuccessStatusCode();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var invAfter = await conn.QuerySingleAsync<(int OnHand, int Reserved, decimal Val)>(
                "SELECT QuantityOnHand, ReservedQuantity, TotalInventoryValue FROM public.ServiceCenterInventory WHERE ServiceCenterId = @C AND ProductId = @P;",
                new { C = mainCenterId, P = partId });
            Assert.Equal(24, invAfter.OnHand);
            Assert.Equal(0, invAfter.Reserved);
            Assert.Equal(4032.00m, invAfter.Val);

            var invGrandTotal = await conn.QuerySingleAsync<decimal>("SELECT GrandTotal FROM public.Invoices WHERE Id = @I;", new { I = invId });
            Assert.Equal(525.00m, invGrandTotal);
        }
    }

    [Fact]
    public async Task RbacAndPrivacy_ManagerAndTechnicianBlockedFromCostsAndManualSkuCreate()
    {
        var client = _factory.CreateClient();
        var (_, _, mgrToken) = await CreateAndLoginStaffAsync(client, "Manager");
        var (_, _, techToken) = await CreateAndLoginStaffAsync(client, "Technician");

        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", mgrToken, new
        {
            name = "Mgr Blocked",
            sku = "MGR-BLK",
            hsnSacCode = "8714",
            purchaseCost = 100m,
            sellingPrice = 200m
        }))).StatusCode);

        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/purchases", mgrToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/accounts/trial-balance", mgrToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/purchases", techToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/accounts/trial-balance", techToken))).StatusCode);
    }

    [Fact]
    public async Task AnonymousSupplierAccounting_FailedBatchPostRollback_AndConcurrentBatchPostRace()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");
        var uniq = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();

        async Task<Guid> CreatePart(string name, string sku)
        {
            var r = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
            {
                name,
                sku,
                hsnSacCode = "8714",
                purchaseCost = 100m,
                sellingPrice = 200m,
                gstRate = 5m
            }));
            r.EnsureSuccessStatusCode();
            return (await r.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
        }

        var p1 = await CreatePart($"AnonAcct P1 {uniq}", $"AA1{uniq}");
        var p2 = await CreatePart($"AnonAcct P2 {uniq}", $"AA2{uniq}");

        // 1. Anonymous supplier purchase post + balanced accounting verification
        var anonDraft = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = (Guid?)null,
            taxEligibility = "Eligible",
            items = new[] { new { productId = p1, quantity = 4, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 0m } }
        }));
        anonDraft.EnsureSuccessStatusCode();
        var anonId = (await anonDraft.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();

        var anonPost = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/purchases/{anonId}/post", adminToken, new
        {
            paymentMethod = "Cash",
            idempotencyKey = $"anon-acct-{uniq}"
        }));
        anonPost.EnsureSuccessStatusCode();
        var anonJournalId = (await anonPost.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("journalEntryId").GetGuid();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var (dr, cr) = await conn.QuerySingleAsync<(decimal Dr, decimal Cr)>(
                "SELECT SUM(DebitAmount), SUM(CreditAmount) FROM public.JournalEntryLines WHERE JournalEntryId = @J;",
                new { J = anonJournalId });
            Assert.Equal(400.00m, dr);
            Assert.Equal(400.00m, cr);
        }

        // 2. Failed multi-vendor batch POST rollback (deactivate p2 after draft batch creation)
        var failBatchResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch", adminToken, new
        {
            serviceCenterId = mainCenterId,
            batchIdempotencyKey = $"fail-post-batch-{uniq}",
            groups = new object[]
            {
                new { groupKey = "g1", supplierId = (Guid?)null, items = new[] { new { productId = p1, quantity = 3, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 0m } } },
                new { groupKey = "g2", supplierId = (Guid?)null, items = new[] { new { productId = p2, quantity = 2, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 0m } } }
            }
        }));
        failBatchResp.EnsureSuccessStatusCode();
        var failBatch = await failBatchResp.Content.ReadFromJsonAsync<JsonElement>();
        var failBatchId = failBatch.GetProperty("incomingBatchId").GetGuid();

        (await client.SendAsync(AuthReq(HttpMethod.Delete, $"/api/parts/{p2}", adminToken))).EnsureSuccessStatusCode();

        var failPostResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch/post", adminToken, new
        {
            incomingBatchId = failBatchId,
            paymentMethod = "Cash"
        }));
        Assert.Equal(HttpStatusCode.BadRequest, failPostResp.StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            // Neither g1 nor g2 posted; p1 stock remains 4 (not 7)
            Assert.Equal(0, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.Purchases WHERE IncomingBatchId = @B AND Status = 'Posted';", new { B = failBatchId }));
            Assert.Equal(4, await conn.QuerySingleAsync<int>("SELECT QuantityOnHand FROM public.ServiceCenterInventory WHERE ServiceCenterId = @C AND ProductId = @P;", new { C = mainCenterId, P = p1 }));
        }

        // 3. Concurrent batch post vs individual group post race -> no duplicate posting or stock
        var raceBatchResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch", adminToken, new
        {
            serviceCenterId = mainCenterId,
            batchIdempotencyKey = $"race-post-batch-{uniq}",
            groups = new object[]
            {
                new { groupKey = "rg1", supplierId = (Guid?)null, items = new[] { new { productId = p1, quantity = 5, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 0m } } },
                new { groupKey = "rg2", supplierId = (Guid?)null, items = new[] { new { productId = p1, quantity = 6, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 0m } } }
            }
        }));
        raceBatchResp.EnsureSuccessStatusCode();
        var raceBatch = await raceBatchResp.Content.ReadFromJsonAsync<JsonElement>();
        var raceBatchId = raceBatch.GetProperty("incomingBatchId").GetGuid();
        var firstPurchaseId = raceBatch.GetProperty("groups")[0].GetProperty("purchaseId").GetGuid();

        var tBatch = client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch/post", adminToken, new
        {
            incomingBatchId = raceBatchId,
            paymentMethod = "Cash",
            idempotencyKey = $"race-b-{uniq}"
        }));
        var tSingle = client.SendAsync(AuthReq(HttpMethod.Post, $"/api/purchases/{firstPurchaseId}/post", adminToken, new
        {
            paymentMethod = "Cash",
            idempotencyKey = $"race-s-{uniq}"
        }));
        await Task.WhenAll(tBatch, tSingle);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var finalQty = await conn.QuerySingleAsync<int>("SELECT QuantityOnHand FROM public.ServiceCenterInventory WHERE ServiceCenterId = @C AND ProductId = @P;", new { C = mainCenterId, P = p1 });
            // Wait: if tSingle posted rg1 first (4+5=9), then tBatch sees mixed Draft/Posted (409) so rg2 stays Draft (9); if tBatch posted both first (4+5+6=15), tSingle is idempotent replay (15). Either way: EXACTLY 1 payment & 1 journal per posted purchase, never duplicated!
            var postedIds = (await conn.QueryAsync<Guid>("SELECT Id FROM public.Purchases WHERE IncomingBatchId = @B AND Status = 'Posted';", new { B = raceBatchId })).ToList();
            Assert.NotEmpty(postedIds);
            var expectedAdded = await conn.QuerySingleAsync<int>("SELECT COALESCE(SUM(pi.Quantity),0) FROM public.PurchaseItems pi WHERE pi.PurchaseId = ANY(@Ids);", new { Ids = postedIds.ToArray() });
            Assert.Equal(4 + expectedAdded, finalQty);
            Assert.Equal(postedIds.Count, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.PurchasePayments WHERE PurchaseId = ANY(@Ids);", new { Ids = postedIds.ToArray() }));
        }
    }
}
