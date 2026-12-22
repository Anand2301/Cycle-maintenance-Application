using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Cycle_App.Data;
using CycleMaintenance.Features.Inventory.GetInventory;
using CycleMaintenance.Features.Inventory.GetInventoryDetail;
using CycleMaintenance.Features.Inventory.UpdateInventoryThreshold;
using CycleMaintenance.Features.Parts.CreatePart;
using CycleMaintenance.Features.Purchases.CreatePurchase;
using CycleMaintenance.Features.Purchases.GetPurchase;
using CycleMaintenance.Features.Purchases.PostPurchase;
using CycleMaintenance.Features.Suppliers.CreateSupplier;
using CycleMaintenance.Features.Suppliers.DeleteSupplier;
using CycleMaintenance.Features.Suppliers.GetSuppliers;
using CycleMaintenance.Features.Suppliers.UpdateSupplier;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase11PurchasesAndInventoryTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase11PurchasesAndInventoryTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private async Task<(Guid UserId, Guid MainCenterId, Guid SecondaryCenterId, string Token)> CreateAndLoginUserAsync(
        HttpClient client,
        string roleName,
        string centerCode = "MAIN")
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"p11_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
            VALUES ('P11', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE, 1)
            RETURNING Id;
            """,
            new { LastName = unique, Email = email, Phone = phone, Hash = hash });

        var roleId = await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM Roles WHERE LOWER(Name) = LOWER(@RoleName);",
            new { RoleName = roleName });

        await conn.ExecuteAsync(
            "INSERT INTO UserRoles (UserId, RoleId) VALUES (@UserId, @RoleId);",
            new { UserId = userId, RoleId = roleId });

        var mainCenterId = await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM ServiceCenters WHERE Code = 'MAIN';");
        var secondaryCenterId = await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM ServiceCenters WHERE Code = 'TEST_SECONDARY';");
        var assignedCenterId = centerCode == "TEST_SECONDARY" ? secondaryCenterId : mainCenterId;

        await conn.ExecuteAsync(
            "INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@UserId, @CenterId, TRUE);",
            new { UserId = userId, CenterId = assignedCenterId });

        var loginResp = await client.PostAsJsonAsync("/api/auth/login", new { login = email, password });
        loginResp.EnsureSuccessStatusCode();
        var payload = await loginResp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, mainCenterId, secondaryCenterId, payload!.AccessToken);
    }

    private static HttpRequestMessage AuthRequest(HttpMethod method, string url, string token, object? body = null)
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
    public void TaxCalculator_SupportsInclusiveExclusiveAndCustomRates()
    {
        var inclusive = PurchaseTaxCalculator.CalculateLine(1, 165m, "Inclusive", 10m, "Eligible");
        Assert.Equal(150.00m, inclusive.BaseAmount);
        Assert.Equal(15.00m, inclusive.TaxAmount);
        Assert.Equal(165.00m, inclusive.GrossAmount);
        Assert.Equal(15.00m, inclusive.RecoverableTaxAmount);
        Assert.Equal(150.00m, inclusive.InventoryCostAmount);

        var exclusive = PurchaseTaxCalculator.CalculateLine(1, 150m, "Exclusive", 10m, "Eligible");
        Assert.Equal(150.00m, exclusive.BaseAmount);
        Assert.Equal(15.00m, exclusive.TaxAmount);
        Assert.Equal(165.00m, exclusive.GrossAmount);

        var customUnknown = PurchaseTaxCalculator.CalculateLine(2, 100m, "Exclusive", 5.5m, "Unknown");
        Assert.Equal(200.00m, customUnknown.BaseAmount);
        Assert.Equal(11.00m, customUnknown.TaxAmount);
        Assert.Equal(211.00m, customUnknown.GrossAmount);
        Assert.Equal(0.00m, customUnknown.RecoverableTaxAmount);
        Assert.Equal(0.00m, customUnknown.NonRecoverableTaxAmount);
        Assert.Equal(200.00m, customUnknown.InventoryCostAmount);
    }

    [Fact]
    public async Task Supplier_CrudAndDeactivation_PreservesHistoryAndBlocksNewPurchase()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");

        var unique = Guid.NewGuid().ToString("N")[..6];
        var createResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/suppliers", adminToken, new
        {
            name = $"P11 Supplier {unique}",
            phone = "+919876543210",
            address = "42 Workshop Lane"
        }));
        Assert.Equal(HttpStatusCode.Created, createResp.StatusCode);
        var created = await createResp.Content.ReadFromJsonAsync<CreateSupplierEndpoint.Response>();
        Assert.NotNull(created);
        Assert.True(created!.IsActive);

        var listResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/suppliers?search={unique}", adminToken));
        Assert.Equal(HttpStatusCode.OK, listResp.StatusCode);
        var list = await listResp.Content.ReadFromJsonAsync<GetSuppliersEndpoint.PagedResponse>();
        Assert.Single(list!.Items);

        var updateResp = await client.SendAsync(AuthRequest(HttpMethod.Put, $"/api/suppliers/{created.Id}", adminToken, new
        {
            name = $"P11 Supplier Updated {unique}",
            phone = "+919876543211",
            address = "43 Workshop Lane"
        }));
        Assert.Equal(HttpStatusCode.OK, updateResp.StatusCode);
        var updated = await updateResp.Content.ReadFromJsonAsync<UpdateSupplierEndpoint.Response>();
        Assert.Equal($"P11 Supplier Updated {unique}", updated!.Name);

        var deleteResp = await client.SendAsync(AuthRequest(HttpMethod.Delete, $"/api/suppliers/{created.Id}", adminToken));
        Assert.Equal(HttpStatusCode.OK, deleteResp.StatusCode);
        var deactivated = await deleteResp.Content.ReadFromJsonAsync<DeleteSupplierEndpoint.Response>();
        Assert.False(deactivated!.IsActive);

        var partResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"P11 Part {unique}",
            sku = $"P11-P-{unique}",
            hsnSacCode = "8714",
            purchaseCost = 100m,
            sellingPrice = 250m
        }));
        Assert.Equal(HttpStatusCode.Created, partResp.StatusCode);
        var part = await partResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();

        var draftFailResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = created.Id,
            items = new[] { new { productId = part!.Id, quantity = 5, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 12m } }
        }));
        Assert.Equal(HttpStatusCode.BadRequest, draftFailResp.StatusCode);
    }

    [Fact]
    public async Task PurchasePost_WacCalculation_Idempotency_JournalBalance_AndCataloguePricePreserved()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var unique = Guid.NewGuid().ToString("N")[..6];

        var supResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/suppliers", adminToken, new
        {
            name = $"P11 WAC Supplier {unique}",
            phone = "+919811112222"
        }));
        var supplier = await supResp.Content.ReadFromJsonAsync<CreateSupplierEndpoint.Response>();

        var partResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"P11 WAC Part {unique}",
            sku = $"P11-WAC-{unique}",
            hsnSacCode = "8714",
            purchaseCost = 140m,
            sellingPrice = 399m
        }));
        var part = await partResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();

        // 1. Purchase 10 units at 150 (Eligible 10% Exclusive => inventory cost = 1500, gross = 1650)
        var draft1Resp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = supplier!.Id,
            taxEligibility = "Eligible",
            items = new[] { new { productId = part!.Id, quantity = 10, enteredUnitCost = 150m, taxMode = "Exclusive", gstRate = 10m } }
        }));
        Assert.Equal(HttpStatusCode.Created, draft1Resp.StatusCode);
        var draft1 = await draft1Resp.Content.ReadFromJsonAsync<CreatePurchaseEndpoint.Response>();
        Assert.Equal(1500.00m, draft1!.SubTotalBase);
        Assert.Equal(150.00m, draft1.TotalTaxAmount);
        Assert.Equal(1650.00m, draft1.GrandTotal);

        var idempKey = $"p11-key-{unique}";
        var post1Resp = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/purchases/{draft1.Id}/post", adminToken, new
        {
            paymentMethod = "UPI",
            paymentReference = "UTR-1001",
            paidAmount = 1650.00m,
            idempotencyKey = idempKey
        }));
        Assert.Equal(HttpStatusCode.OK, post1Resp.StatusCode);
        var post1 = await post1Resp.Content.ReadFromJsonAsync<PostPurchaseEndpoint.Response>();
        Assert.False(post1!.IdempotentReplay);

        // Duplicate request with same idempotencyKey => 200 idempotent replay, no second stock/payment/journal
        var replayResp = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/purchases/{draft1.Id}/post", adminToken, new
        {
            paymentMethod = "UPI",
            paidAmount = 1650.00m,
            idempotencyKey = idempKey
        }));
        Assert.Equal(HttpStatusCode.OK, replayResp.StatusCode);
        var replay = await replayResp.Content.ReadFromJsonAsync<PostPurchaseEndpoint.Response>();
        Assert.True(replay!.IdempotentReplay);
        Assert.Equal(post1.JournalEntryId, replay.JournalEntryId);

        // Duplicate request with different key => 409 Conflict
        var conflictResp = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/purchases/{draft1.Id}/post", adminToken, new
        {
            paymentMethod = "Cash",
            idempotencyKey = "other-key"
        }));
        Assert.Equal(HttpStatusCode.Conflict, conflictResp.StatusCode);

        // 2. Purchase 20 units at 180 (Eligible 10% Exclusive => inventory cost = 3600)
        // Expected WAC: (1500 + 3600) / (10 + 20) = 5100 / 30 = 170.0000
        var draft2Resp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = supplier.Id,
            taxEligibility = "Eligible",
            items = new[] { new { productId = part.Id, quantity = 20, enteredUnitCost = 180m, taxMode = "Exclusive", gstRate = 10m } }
        }));
        var draft2 = await draft2Resp.Content.ReadFromJsonAsync<CreatePurchaseEndpoint.Response>();
        var post2Resp = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/purchases/{draft2!.Id}/post", adminToken, new
        {
            paymentMethod = "Cash"
        }));
        Assert.Equal(HttpStatusCode.OK, post2Resp.StatusCode);

        var invResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/inventory?serviceCenterId={mainCenterId}&search={unique}", adminToken));
        Assert.Equal(HttpStatusCode.OK, invResp.StatusCode);
        var inv = await invResp.Content.ReadFromJsonAsync<GetInventoryEndpoint.PagedResponse>();
        var item = Assert.Single(inv!.Items);
        Assert.Equal(30, item.QuantityOnHand);
        Assert.Equal(170.0000m, item.AverageUnitCost);
        Assert.Equal(5100.00m, item.TotalInventoryValue);
        Assert.Equal("Known", item.ValuationStatus);
        // Catalogue selling price must remain 399.00 (never overwritten by purchase)
        Assert.Equal(399.00m, item.SellingPrice);

        // Verify balanced journal & single payment in DB
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        var journal = await conn.QuerySingleAsync<(decimal TotalDebit, decimal TotalCredit)>(
            "SELECT TotalDebit, TotalCredit FROM public.JournalEntries WHERE Id = @Id;",
            new { Id = post1.JournalEntryId });
        Assert.Equal(1650.00m, journal.TotalDebit);
        Assert.Equal(1650.00m, journal.TotalCredit);

        var txCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM public.InventoryTransactions WHERE PurchaseId = @PurchaseId;",
            new { PurchaseId = draft1.Id });
        Assert.Equal(1, txCount);
    }

    [Fact]
    public async Task PurchasePost_RollbackOnFault_LeavesNoPartialWrites()
    {
        using var faultFactory = _factory.WithWebHostBuilder(builder =>
        {
            builder.ConfigureServices(services =>
            {
                services.AddSingleton<IPurchasePostingHook>(new FaultingPurchasePostingHook());
            });
        });

        var client = faultFactory.CreateClient();
        var (_, mainCenterId, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var unique = Guid.NewGuid().ToString("N")[..6];

        var supResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/suppliers", adminToken, new
        {
            name = $"P11 Fault Sup {unique}",
            phone = "+919822223333"
        }));
        var supplier = await supResp.Content.ReadFromJsonAsync<CreateSupplierEndpoint.Response>();

        var partResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"P11 Fault Part {unique}",
            sku = $"P11-FLT-{unique}",
            hsnSacCode = "8714",
            purchaseCost = 100m,
            sellingPrice = 200m
        }));
        var part = await partResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();

        var draftResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = supplier!.Id,
            items = new[] { new { productId = part!.Id, quantity = 5, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 12m } }
        }));
        var draft = await draftResp.Content.ReadFromJsonAsync<CreatePurchaseEndpoint.Response>();

        var postResp = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/purchases/{draft!.Id}/post", adminToken, new
        {
            paymentMethod = "Cash"
        }));
        Assert.Equal(HttpStatusCode.InternalServerError, postResp.StatusCode);

        // Verify zero partial writes
        var detailResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/purchases/{draft!.Id}", adminToken));
        var detail = await detailResp.Content.ReadFromJsonAsync<GetPurchaseEndpoint.Response>();
        Assert.Equal("Draft", detail!.Status);
        Assert.Null(detail.JournalEntryId);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        Assert.Equal(0, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.PurchasePayments WHERE PurchaseId = @Id;", new { draft.Id }));
        Assert.Equal(0, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.InventoryTransactions WHERE PurchaseId = @Id;", new { draft.Id }));
        Assert.Equal(0, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.ServiceCenterInventory WHERE ServiceCenterId = @C AND ProductId = @P;", new { C = mainCenterId, P = part.Id }));
    }

    [Fact]
    public async Task Inventory_LowStockAlert_NegativeStockBlocked_AndUnknownValuationPreserved()
    {
        var client = _factory.CreateClient();
        var (adminId, mainCenterId, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var unique = Guid.NewGuid().ToString("N")[..6];

        var supResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/suppliers", adminToken, new
        {
            name = $"P11 Alert Sup {unique}",
            phone = "+919833334444"
        }));
        var supplier = await supResp.Content.ReadFromJsonAsync<CreateSupplierEndpoint.Response>();

        var partResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"P11 Alert Part {unique}",
            sku = $"P11-ALT-{unique}",
            hsnSacCode = "8714",
            purchaseCost = 100m,
            sellingPrice = 200m
        }));
        var part = await partResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();

        // Post 3 units
        var draftResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = supplier!.Id,
            items = new[] { new { productId = part!.Id, quantity = 3, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 0m } }
        }));
        var draft = await draftResp.Content.ReadFromJsonAsync<CreatePurchaseEndpoint.Response>();
        await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/purchases/{draft!.Id}/post", adminToken, new { paymentMethod = "Cash" }));

        var invResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/inventory?serviceCenterId={mainCenterId}&search={unique}", adminToken));
        var inv = await invResp.Content.ReadFromJsonAsync<GetInventoryEndpoint.PagedResponse>();
        var row = Assert.Single(inv!.Items);
        Assert.Equal("LowStock", row.StockAlertStatus); // 3 <= default threshold 5

        // Update threshold to 2 => becomes InStock
        var threshResp = await client.SendAsync(AuthRequest(HttpMethod.Put, $"/api/inventory/{row.Id}/threshold", adminToken, new { reorderThreshold = 2 }));
        Assert.Equal(HttpStatusCode.OK, threshResp.StatusCode);
        var updatedThresh = await threshResp.Content.ReadFromJsonAsync<UpdateInventoryThresholdEndpoint.Response>();
        Assert.Equal("InStock", updatedThresh!.StockAlertStatus);

        // Attempt negative stock consumption (5 > 3) => blocked
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            var valService = scope.ServiceProvider.GetRequiredService<IInventoryValuationService>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await using var tx = await conn.BeginTransactionAsync();

            await Assert.ThrowsAsync<InsufficientStockException>(() =>
                valService.ConsumeStockAsync(conn, tx, mainCenterId, part.Id, 5, null, null, "NEG-TEST", adminId, CancellationToken.None));
            await tx.RollbackAsync();

            // Simulate pre-existing unknown valuation stock
            await conn.ExecuteAsync("""
                UPDATE public.ServiceCenterInventory
                SET ValuationStatus = 'Unknown', AverageUnitCost = NULL, TotalInventoryValue = NULL
                WHERE Id = @Id;
                """, new { row.Id });
        }

        // Verify profitReportingBlocked = true and unknown status preserved
        var invUnknownResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/inventory?serviceCenterId={mainCenterId}&search={unique}", adminToken));
        var invUnknown = await invUnknownResp.Content.ReadFromJsonAsync<GetInventoryEndpoint.PagedResponse>();
        Assert.True(invUnknown!.Summary.ProfitReportingBlocked);
        Assert.Equal("Unknown", Assert.Single(invUnknown.Items).ValuationStatus);
    }

    [Fact]
    public async Task RoleAndServiceCenterScope_BlocksNonAdminFinanceAndRedactsCosts()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, secondaryCenterId, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var (_, _, _, techToken) = await CreateAndLoginUserAsync(client, "Technician", "MAIN");
        var unique = Guid.NewGuid().ToString("N")[..6];

        // Technician blocked from suppliers & purchases
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/suppliers", techToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/purchases", techToken))).StatusCode);

        // Seed 1 purchase in MAIN so inventory row exists
        var supResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/suppliers", adminToken, new
        {
            name = $"P11 Scope Sup {unique}",
            phone = "+919844445555"
        }));
        var supplier = await supResp.Content.ReadFromJsonAsync<CreateSupplierEndpoint.Response>();
        var partResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/parts", adminToken, new
        {
            name = $"P11 Scope Part {unique}",
            sku = $"P11-SCP-{unique}",
            hsnSacCode = "8714",
            purchaseCost = 100m,
            sellingPrice = 200m
        }));
        var part = await partResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();
        var draftResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = supplier!.Id,
            items = new[] { new { productId = part!.Id, quantity = 4, enteredUnitCost = 100m, taxMode = "Exclusive", gstRate = 0m } }
        }));
        var draft = await draftResp.Content.ReadFromJsonAsync<CreatePurchaseEndpoint.Response>();
        await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/purchases/{draft!.Id}/post", adminToken, new { paymentMethod = "Cash" }));

        // Technician blocked from other service centre
        var otherCenterResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/inventory?serviceCenterId={secondaryCenterId}", techToken));
        Assert.Equal(HttpStatusCode.Forbidden, otherCenterResp.StatusCode);

        // Technician can read own center inventory with cost fields redacted
        var techInvResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/inventory?search={unique}", techToken));
        Assert.Equal(HttpStatusCode.OK, techInvResp.StatusCode);
        var techInv = await techInvResp.Content.ReadFromJsonAsync<GetInventoryEndpoint.PagedResponse>();
        Assert.Null(techInv!.Summary.TotalInventoryValue);
        var item = Assert.Single(techInv.Items);
        Assert.Null(item.AverageUnitCost);
        Assert.Null(item.TotalInventoryValue);

        // Detail endpoint also redacts costs for Technician
        var detailResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/inventory/{item.Id}", techToken));
        Assert.Equal(HttpStatusCode.OK, detailResp.StatusCode);
        var detail = await detailResp.Content.ReadFromJsonAsync<GetInventoryDetailEndpoint.Response>();
        Assert.Null(detail!.AverageUnitCost);
        Assert.Null(detail.TotalInventoryValue);
        Assert.All(detail.RecentTransactions, t =>
        {
            Assert.Null(t.UnitCost);
            Assert.Null(t.TotalCost);
        });
    }

    private sealed class FaultingPurchasePostingHook : IPurchasePostingHook
    {
        public void BeforeJournalInsert(Guid purchaseId)
        {
            throw new InvalidOperationException("Simulated fault before journal insert.");
        }
    }
}
