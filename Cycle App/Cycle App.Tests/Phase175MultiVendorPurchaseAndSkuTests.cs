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
public class Phase175MultiVendorPurchaseAndSkuTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase175MultiVendorPurchaseAndSkuTests(ApiIntegrationTests.TestWebAppFactory factory)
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
        var email = $"p175_{roleName.ToLowerInvariant()}_{uniq}@example.com";
        var phone = $"+9196{Random.Shared.Next(10000000, 99999999)}";
        const string pass = "ValidPass123!";
        var hash = hasher.HashPassword(pass);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO public.Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
            VALUES ('P175', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE, 1)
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
        if (body is not null)
        {
            req.Content = JsonContent.Create(body);
        }
        return req;
    }

    [Fact]
    public async Task MandatorySkuAndHsn_DuplicateNormalizedSkuConflict_SharedHsnAllowed_AndManagerBlocked()
    {
        var client = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");
        var (_, _, managerToken) = await CreateAndLoginStaffAsync(client, "Manager");
        var uniq = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();
        var sku1 = $"SV{uniq}A";
        var sku2 = $"SV{uniq}B";

        // Missing/invalid SKU or HSN -> 400 BadRequest
        Assert.Equal(HttpStatusCode.BadRequest, (await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Missing SKU {uniq}",
            sku = "   ",
            hsnSacCode = "8714",
            purchaseCost = 100m,
            sellingPrice = 200m
        }))).StatusCode);

        Assert.Equal(HttpStatusCode.BadRequest, (await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Bad HSN {uniq}",
            sku = $"BAD{uniq}",
            hsnSacCode = "12AB",
            purchaseCost = 100m,
            sellingPrice = 200m
        }))).StatusCode);

        // Manager cannot create parts with codes -> 403 Forbidden
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", managerToken, new
        {
            name = $"Mgr Part {uniq}",
            sku = $"MGR{uniq}",
            hsnSacCode = "8714",
            purchaseCost = 100m,
            sellingPrice = 200m
        }))).StatusCode);

        // Valid creation with manual SKU & shared HSN
        var p1Resp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Brake Pad {uniq}",
            sku = sku1,
            hsnSacCode = "8714",
            purchaseCost = 150m,
            sellingPrice = 250m,
            gstRate = 5m,
            purchaseTaxRate = 18m
        }));
        Assert.Equal(HttpStatusCode.Created, p1Resp.StatusCode);
        var p1 = await p1Resp.Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(sku1, p1.GetProperty("sku").GetString());
        Assert.Equal("8714", p1.GetProperty("hsnSacCode").GetString());
        Assert.Equal(18m, p1.GetProperty("purchaseTaxRate").GetDecimal());

        // Case/whitespace-insensitive duplicate SKU -> 409 Conflict
        var dupSkuResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Other Brake Pad {uniq}",
            sku = $"  {sku1.ToLowerInvariant()}  ",
            hsnSacCode = "8714",
            purchaseCost = 150m,
            sellingPrice = 250m
        }));
        Assert.Equal(HttpStatusCode.Conflict, dupSkuResp.StatusCode);

        // Different SKU sharing the same HSN 8714 -> 201 Created
        var p2Resp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Chain {uniq}",
            sku = sku2,
            hsnSacCode = "8714",
            purchaseCost = 200m,
            sellingPrice = 350m
        }));
        Assert.Equal(HttpStatusCode.Created, p2Resp.StatusCode);
    }

    [Fact]
    public async Task OptionalSupplierPurchase_AndPurchaseRegister_LeftJoinPreserved()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");
        var uniq = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();

        var partResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Optional Sup Part {uniq}",
            sku = $"OS{uniq}",
            hsnSacCode = "871499",
            purchaseCost = 120m,
            sellingPrice = 200m,
            gstRate = 0m
        }));
        partResp.EnsureSuccessStatusCode();
        var partId = (await partResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();

        var draftResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = (Guid?)null,
            supplierReference = $"OPT-{uniq}",
            items = new[]
            {
                new { productId = partId, quantity = 5, enteredUnitCost = 120m, taxMode = "Exclusive", gstRate = 0m }
            }
        }));
        Assert.Equal(HttpStatusCode.Created, draftResp.StatusCode);
        var draft = await draftResp.Content.ReadFromJsonAsync<JsonElement>();
        var purchaseId = draft.GetProperty("id").GetGuid();
        Assert.Equal("Not specified", draft.GetProperty("supplierName").GetString());

        var postResp = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/purchases/{purchaseId}/post", adminToken, new
        {
            paymentMethod = "Cash",
            idempotencyKey = $"opt-post-{uniq}"
        }));
        postResp.EnsureSuccessStatusCode();

        // Verify Purchase Register still returns the purchase with LEFT JOIN
        var today = DateOnly.FromDateTime(DateTime.UtcNow).ToString("yyyy-MM-dd");
        var regResp = await client.SendAsync(AuthReq(HttpMethod.Get, $"/api/accounts/purchase-register?serviceCenterId={mainCenterId}&fromDate={today}&toDate={today}", adminToken));
        regResp.EnsureSuccessStatusCode();
        var reg = await regResp.Content.ReadFromJsonAsync<JsonElement>();
        var items = reg.GetProperty("items").EnumerateArray().ToList();
        Assert.Contains(items, i => i.GetProperty("id").GetGuid() == purchaseId && i.GetProperty("suppliername").GetString() == "Not specified");
    }

    [Fact]
    public async Task MultiVendorIncomingBatch_SharedSku_Wac_GstOverride_Idempotency_AndServiceConsumption()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");
        var uniq = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();

        var supAResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/suppliers", adminToken, new { name = $"Vendor A {uniq}", phone = "+919611110001" }));
        var supBResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/suppliers", adminToken, new { name = $"Vendor B {uniq}", phone = "+919611110002" }));
        var supAId = (await supAResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
        var supBId = (await supBResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();

        async Task<Guid> CreatePart(string name, string sku, decimal cost, decimal price, decimal gst)
        {
            var r = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
            {
                name,
                sku,
                hsnSacCode = "8714",
                purchaseCost = cost,
                sellingPrice = price,
                gstRate = gst
            }));
            r.EnsureSuccessStatusCode();
            return (await r.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
        }

        var pSharedId = await CreatePart($"Brake Pad {uniq}", $"SV009-{uniq}", 150m, 250m, 5m);
        var pOtherId = await CreatePart($"Chain {uniq}", $"SV010-{uniq}", 100m, 180m, 12m);

        var batchKey = $"batch-{uniq}";
        var batchPayload = new
        {
            serviceCenterId = mainCenterId,
            batchIdempotencyKey = batchKey,
            groups = new object[]
            {
                new
                {
                    groupKey = "vendor-a",
                    supplierId = supAId,
                    supplierReference = $"VA-{uniq}",
                    taxEligibility = "Eligible",
                    items = new[]
                    {
                        new { productId = pSharedId, quantity = 10, enteredUnitCost = 150m, taxMode = "Exclusive", gstRate = 0m }
                    }
                },
                new
                {
                    groupKey = "vendor-b",
                    supplierId = supBId,
                    supplierReference = $"VB-{uniq}",
                    taxEligibility = "Eligible",
                    items = new object[]
                    {
                        new { productId = pSharedId, quantity = 15, enteredUnitCost = 180m, taxMode = "Exclusive", gstRate = 18m },
                        new { productId = pOtherId, quantity = 5, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 12m }
                    }
                }
            }
        };

        var createBatchResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch", adminToken, batchPayload));
        Assert.Equal(HttpStatusCode.Created, createBatchResp.StatusCode);
        var batch = await createBatchResp.Content.ReadFromJsonAsync<JsonElement>();
        var batchId = batch.GetProperty("incomingBatchId").GetGuid();
        Assert.Equal(2, batch.GetProperty("totalGroups").GetInt32());
        Assert.False(batch.GetProperty("idempotentReplay").GetBoolean());

        // Idempotent replay of batch draft creation
        var replayBatchResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch", adminToken, batchPayload));
        Assert.Equal(HttpStatusCode.OK, replayBatchResp.StatusCode);
        var replayBatch = await replayBatchResp.Content.ReadFromJsonAsync<JsonElement>();
        Assert.True(replayBatch.GetProperty("idempotentReplay").GetBoolean());
        Assert.Equal(batchId, replayBatch.GetProperty("incomingBatchId").GetGuid());

        // Post batch atomically
        var postBatchResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch/post", adminToken, new
        {
            incomingBatchId = batchId,
            paymentMethod = "UPI",
            paymentReference = $"UTR-{uniq}",
            idempotencyKey = $"post-{batchId}"
        }));
        Assert.Equal(HttpStatusCode.OK, postBatchResp.StatusCode);
        var postedBatch = await postBatchResp.Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(2, postedBatch.GetProperty("postedCount").GetInt32());
        Assert.False(postedBatch.GetProperty("idempotentReplay").GetBoolean());

        // Idempotent replay of batch post
        var postReplayResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch/post", adminToken, new
        {
            incomingBatchId = batchId,
            paymentMethod = "UPI"
        }));
        Assert.Equal(HttpStatusCode.OK, postReplayResp.StatusCode);
        Assert.True((await postReplayResp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("idempotentReplay").GetBoolean());

        // Verify WAC = (10*150 + 15*180) / 25 = 4200 / 25 = 168.00, SellingPrice remains 250.00
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            var inv = await conn.QuerySingleAsync<(int Qty, decimal AvgCost, decimal TotalVal)>(
                "SELECT QuantityOnHand, AverageUnitCost, TotalInventoryValue FROM public.ServiceCenterInventory WHERE ServiceCenterId = @C AND ProductId = @P;",
                new { C = mainCenterId, P = pSharedId });
            Assert.Equal(25, inv.Qty);
            Assert.Equal(168.00m, inv.AvgCost);
            Assert.Equal(4200.00m, inv.TotalVal);

            var sellingPrice = await conn.QuerySingleAsync<decimal>(
                "SELECT UnitPrice FROM public.Products WHERE Id = @P;",
                new { P = pSharedId });
            Assert.Equal(250.00m, sellingPrice);
        }

        // Consume 2 units via Phase 17.4 ticket -> confirm-use -> complete -> invoice -> verify COGS = 336, remaining = 23
        Guid custId, cycId, statusId, priorityId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            custId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO public.CustomerProfiles (Name, PhoneNumber, IsActive)
                VALUES (@Name, @Phone, TRUE)
                RETURNING Id;
                """, new { Name = $"P175 Cust {uniq}", Phone = $"+9195{Random.Shared.Next(10000000, 99999999)}" });

            cycId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO public.Cycles (CustomerId, Brand, Model, SerialNumber, BicycleType, IsActive)
                VALUES (@CustId, 'Trek', 'Marlin 5', @Serial, 'MTB', TRUE)
                RETURNING Id;
                """, new { CustId = custId, Serial = $"FRM175{uniq}" });

            statusId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE IsTerminal = FALSE ORDER BY DisplayOrder ASC LIMIT 1;");
            priorityId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Priorities ORDER BY DisplayOrder ASC LIMIT 1;");
        }

        var (techId, _, techToken) = await CreateAndLoginStaffAsync(client, "Technician");
        var ticketResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/tickets", adminToken, new
        {
            customerId = custId,
            cycleId = cycId,
            statusId,
            priorityId,
            assigneeId = techId,
            contactPhone = "+919500001111",
            description = "Brake pad replacement",
            parts = new[] { new { productId = pSharedId, quantity = 2 } }
        }));
        ticketResp.EnsureSuccessStatusCode();
        var ticketJson = await ticketResp.Content.ReadFromJsonAsync<JsonElement>();
        var ticketId = ticketJson.GetProperty("id").GetGuid();
        var lineId = ticketJson.GetProperty("parts")[0].GetProperty("id").GetGuid();

        (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketId}/parts/{lineId}/confirm-use", techToken, new
        {
            quantity = 2,
            idempotencyKey = Guid.NewGuid().ToString("N")
        }))).EnsureSuccessStatusCode();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var readyId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE Name = 'Ready for Collection';");
            await conn.ExecuteAsync("UPDATE public.Tickets SET StatusId = @ReadyId WHERE Id = @Id;", new { ReadyId = readyId, Id = ticketId });
        }

        (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketId}/complete", adminToken, new { finalAmount = 525m }))).EnsureSuccessStatusCode();

        // Generate and issue invoice
        var invDraftResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", adminToken, new
        {
            ticketId,
            taxMode = "Exclusive",
            additionalServiceCharge = 0m
        }));
        invDraftResp.EnsureSuccessStatusCode();
        var draftInv = await invDraftResp.Content.ReadFromJsonAsync<JsonElement>();
        var invId = draftInv.GetProperty("id").GetGuid();
        Assert.Equal(500.00m, draftInv.GetProperty("taxableAmount").GetDecimal());
        Assert.Equal(25.00m, draftInv.GetProperty("totalTaxAmount").GetDecimal());
        Assert.Equal(525.00m, draftInv.GetProperty("grandTotal").GetDecimal());

        var invIssueResp = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{invId}/issue", adminToken, new { }));
        invIssueResp.EnsureSuccessStatusCode();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();

            var invAfter = await conn.QuerySingleAsync<(int Qty, decimal TotalVal)>(
                "SELECT QuantityOnHand, TotalInventoryValue FROM public.ServiceCenterInventory WHERE ServiceCenterId = @C AND ProductId = @P;",
                new { C = mainCenterId, P = pSharedId });
            Assert.Equal(23, invAfter.Qty);
            Assert.Equal(3864.00m, invAfter.TotalVal);

            var cogs = await conn.QuerySingleAsync<decimal>(
                "SELECT COALESCE(TotalCostSnapshot, 0) FROM public.InvoiceItems WHERE InvoiceId = @I AND ProductId = @P;",
                new { I = invId, P = pSharedId });
            Assert.Equal(336.00m, cogs);
        }
    }

    [Fact]
    public async Task IncomingBatch_AtomicRollback_WhenOneGroupContainsInactiveProduct()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, adminToken) = await CreateAndLoginStaffAsync(client, "Admin");
        var uniq = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();

        var p1Resp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Active Part {uniq}",
            sku = $"ACT{uniq}",
            hsnSacCode = "8714",
            purchaseCost = 50m,
            sellingPrice = 90m
        }));
        var p1Id = (await p1Resp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();

        var p2Resp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"Inactive Part {uniq}",
            sku = $"INA{uniq}",
            hsnSacCode = "8714",
            purchaseCost = 50m,
            sellingPrice = 90m
        }));
        var p2Id = (await p2Resp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
        (await client.SendAsync(AuthReq(HttpMethod.Delete, $"/api/parts/{p2Id}", adminToken))).EnsureSuccessStatusCode();

        var failResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases/batch", adminToken, new
        {
            serviceCenterId = mainCenterId,
            batchIdempotencyKey = $"fail-batch-{uniq}",
            groups = new object[]
            {
                new
                {
                    groupKey = "g1",
                    items = new[] { new { productId = p1Id, quantity = 2, enteredUnitCost = 50m, taxMode = "Exclusive", gstRate = 0m } }
                },
                new
                {
                    groupKey = "g2",
                    items = new[] { new { productId = p2Id, quantity = 2, enteredUnitCost = 50m, taxMode = "Exclusive", gstRate = 0m } }
                }
            }
        }));
        Assert.Equal(HttpStatusCode.BadRequest, failResp.StatusCode);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        var count = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM public.Purchases WHERE BatchIdempotencyKey = @Key;",
            new { Key = $"fail-batch-{uniq}" });
        Assert.Equal(0, count);
    }
}
