using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using Cycle_App.Data;
using CycleMaintenance.Features.Billing.CreateInvoice;
using CycleMaintenance.Features.Billing.GetInvoice;
using CycleMaintenance.Features.Billing.IssueInvoice;
using CycleMaintenance.Features.Billing.PayInvoice;
using CycleMaintenance.Features.Billing.RecordTicketAdvance;
using CycleMaintenance.Features.Inventory.GetInventory;
using CycleMaintenance.Features.Parts.CreatePart;
using CycleMaintenance.Features.Purchases.CreatePurchase;
using CycleMaintenance.Features.Suppliers.CreateSupplier;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase12BillingInvoicesAndPaymentsTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase12BillingInvoicesAndPaymentsTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private async Task<(Guid UserId, Guid MainCenterId, string Token)> CreateAndLoginUserAsync(
        HttpClient client,
        string roleName)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"p12_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
            VALUES ('P12', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE, 1)
            RETURNING Id;
            """, new { LastName = unique, Email = email, Phone = phone, Hash = hash });

        var roleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE LOWER(Name) = LOWER(@RoleName);", new { RoleName = roleName });
        await conn.ExecuteAsync("INSERT INTO UserRoles (UserId, RoleId) VALUES (@UserId, @RoleId);", new { UserId = userId, RoleId = roleId });

        var mainCenterId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM ServiceCenters WHERE Code = 'MAIN';");
        await conn.ExecuteAsync("INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@UserId, @CenterId, TRUE);", new { UserId = userId, CenterId = mainCenterId });

        var loginResp = await client.PostAsJsonAsync("/api/auth/login", new { login = email, password });
        loginResp.EnsureSuccessStatusCode();
        var payload = await loginResp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, mainCenterId, payload!.AccessToken);
    }

    private async Task<Guid> CreateTicketFixtureAsync(Guid centerId, Guid actorId)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var customerId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO CustomerProfiles (Name, PhoneNumber, Email, IsActive)
            VALUES (@Name, @Phone, @Email, TRUE)
            RETURNING Id;
            """, new { Name = $"P12 Cust {unique}", Phone = phone, Email = $"c_{unique}@test.local" });

        var cycleId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Cycles (CustomerId, Brand, Model, SerialNumber, IsActive)
            VALUES (@CustomerId, 'Trek', 'FX 3', @Sn, TRUE)
            RETURNING Id;
            """, new { CustomerId = customerId, Sn = $"SN-{unique}" });

        var statusId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Statuses WHERE Name = 'New' LIMIT 1;");
        var priorityId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Priorities LIMIT 1;");

        return await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, ContactPhone, Description, CreatedBy)
            VALUES (@Num, @CenterId, @CustomerId, @CycleId, @StatusId, @PriorityId, @Phone, 'Brake & chain service', @ActorId)
            RETURNING Id;
            """, new { Num = $"TKT-{unique}", CenterId = centerId, CustomerId = customerId, CycleId = cycleId, StatusId = statusId, PriorityId = priorityId, Phone = phone, ActorId = actorId });
    }

    private static HttpRequestMessage AuthRequest(HttpMethod method, string url, string token, object? body = null)
    {
        var req = new HttpRequestMessage(method, url);
        req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        if (body is not null) req.Content = JsonContent.Create(body);
        return req;
    }

    [Fact]
    public void BillingTaxCalculator_SupportsInclusiveExclusiveDiscountsAndRounding()
    {
        var exclusive = BillingTaxCalculator.CalculateLine(2, 250m, 50m, "Exclusive", 12m);
        Assert.Equal(250.00m, exclusive.StoredUnitPrice);
        Assert.Equal(50.00m, exclusive.StoredDiscountAmount);
        Assert.Equal(450.00m, exclusive.TaxableValue);
        Assert.Equal(54.00m, exclusive.TaxAmount);
        Assert.Equal(504.00m, exclusive.TotalAmount);

        var inclusive = BillingTaxCalculator.CalculateLine(1, 118m, 0m, "Inclusive", 18m);
        Assert.Equal(100.00m, inclusive.TaxableValue);
        Assert.Equal(18.00m, inclusive.TaxAmount);
        Assert.Equal(118.00m, inclusive.TotalAmount);
        Assert.Equal(inclusive.TaxableValue, (inclusive.StoredUnitPrice * 1) - inclusive.StoredDiscountAmount);
    }

    [Fact]
    public async Task EndToEnd_PurchaseToTicketConsumptionToInvoiceAdvanceSettlementAndPdf()
    {
        var client = _factory.CreateClient();
        var (adminId, mainCenterId, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var (_, _, techToken) = await CreateAndLoginUserAsync(client, "Technician");
        var unique = Guid.NewGuid().ToString("N")[..6];

        // 1. Purchase 10 units @ 150 (Eligible 0% => WAC = 150, Stock = 10, Value = 1500)
        var supResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/suppliers", adminToken, new { name = $"P12 Sup {unique}", phone = "+919855551111" }));
        var supplier = await supResp.Content.ReadFromJsonAsync<CreateSupplierEndpoint.Response>();

        var partResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/parts", adminToken, new { name = $"P12 Part {unique}", sku = $"P12-P-{unique}", hsnSacCode = "8714", purchaseCost = 150m, sellingPrice = 250m }));
        var part = await partResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();

        var purDraftResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = mainCenterId,
            supplierId = supplier!.Id,
            taxEligibility = "Eligible",
            items = new[] { new { productId = part!.Id, quantity = 10, enteredUnitCost = 150m, taxMode = "Exclusive", gstRate = 0m } }
        }));
        var purDraft = await purDraftResp.Content.ReadFromJsonAsync<CreatePurchaseEndpoint.Response>();
        await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/purchases/{purDraft!.Id}/post", adminToken, new { paymentMethod = "Cash" }));

        // 2. Create Ticket & Record Advance of 200 (UPI)
        var ticketId = await CreateTicketFixtureAsync(mainCenterId, adminId);
        var advResp = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/tickets/{ticketId}/advances", adminToken, new
        {
            paymentMethod = "UPI",
            amount = 200.00m,
            paymentReference = "UTR-ADV-1",
            idempotencyKey = $"adv-{unique}"
        }));
        Assert.Equal(HttpStatusCode.Created, advResp.StatusCode);
        var adv = await advResp.Content.ReadFromJsonAsync<RecordTicketAdvanceEndpoint.Response>();
        Assert.Equal(200.00m, adv!.Amount);

        // 3. Create Draft Invoice: Service 500 @ 18% (590) + Part 2x250 @ 12% (560) => GrandTotal 1150
        var invCreateResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/invoices", adminToken, new
        {
            ticketId,
            taxMode = "Exclusive",
            items = new object[]
            {
                new { itemType = "Service", description = "Full Tune-up", quantity = 1, unitPrice = 500m, discountAmount = 0m, gstRate = 18m },
                new { itemType = "Part", description = part.Name, quantity = 2, unitPrice = 250m, discountAmount = 0m, gstRate = 12m, productId = part.Id }
            }
        }));
        Assert.Equal(HttpStatusCode.Created, invCreateResp.StatusCode);
        var draftInv = await invCreateResp.Content.ReadFromJsonAsync<CreateInvoiceEndpoint.Response>();
        Assert.Equal(1150.00m, draftInv!.GrandTotal);

        // Duplicate active invoice for same ticket blocked (409)
        var dupInvResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/invoices", adminToken, new
        {
            ticketId,
            taxMode = "Exclusive",
            items = new[] { new { itemType = "Service", description = "Dup", quantity = 1, unitPrice = 100m, discountAmount = 0m, gstRate = 0m } }
        }));
        Assert.Equal(HttpStatusCode.Conflict, dupInvResp.StatusCode);

        // 4. Issue Invoice (idempotent)
        var issueKey = $"iss-{unique}";
        var issueResp = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{draftInv.Id}/issue", adminToken, new { idempotencyKey = issueKey }));
        Assert.Equal(HttpStatusCode.OK, issueResp.StatusCode);
        var issued = await issueResp.Content.ReadFromJsonAsync<IssueInvoiceEndpoint.Response>();
        Assert.Equal("PartiallyPaid", issued!.InvoiceStatus);
        Assert.Equal(200.00m, issued.AdvanceAppliedAmount);
        Assert.Equal(950.00m, issued.DueAmount);
        Assert.False(issued.HasUnknownCost);

        // Idempotent replay of issue
        var issueReplayResp = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{draftInv.Id}/issue", adminToken, new { idempotencyKey = issueKey }));
        var issueReplay = await issueReplayResp.Content.ReadFromJsonAsync<IssueInvoiceEndpoint.Response>();
        Assert.True(issueReplay!.IdempotentReplay);
        Assert.Equal(issued.InvoiceNumber, issueReplay.InvoiceNumber);

        // Issued invoice immutable (PUT -> 409)
        var editIssuedResp = await client.SendAsync(AuthRequest(HttpMethod.Put, $"/api/invoices/{draftInv.Id}", adminToken, new
        {
            taxMode = "Exclusive",
            items = new[] { new { itemType = "Service", description = "Tamper", quantity = 1, unitPrice = 100m, discountAmount = 0m, gstRate = 0m } }
        }));
        Assert.Equal(HttpStatusCode.Conflict, editIssuedResp.StatusCode);

        // 5. Reject overpayment & partial payment; accept exact remaining 950.00 Cash
        Assert.Equal(HttpStatusCode.BadRequest, (await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{draftInv.Id}/payments", adminToken, new { paymentMethod = "Cash", amount = 951.00m }))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{draftInv.Id}/payments", adminToken, new { paymentMethod = "Cash", amount = 500.00m }))).StatusCode);

        var payKey = $"pay-{unique}";
        var payResp = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{draftInv.Id}/payments", adminToken, new { paymentMethod = "Cash", amount = 950.00m, idempotencyKey = payKey }));
        Assert.Equal(HttpStatusCode.OK, payResp.StatusCode);
        var paid = await payResp.Content.ReadFromJsonAsync<PayInvoiceEndpoint.Response>();
        Assert.Equal("Paid", paid!.InvoiceStatus);
        Assert.Equal(0.00m, paid.DueAmount);

        // 6. Verify inventory deducted once (10 - 2 = 8, value = 1200)
        var invCheckResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/inventory?serviceCenterId={mainCenterId}&search={unique}", adminToken));
        var invCheck = await invCheckResp.Content.ReadFromJsonAsync<GetInventoryEndpoint.PagedResponse>();
        var stockItem = Assert.Single(invCheck!.Items);
        Assert.Equal(8, stockItem.QuantityOnHand);
        Assert.Equal(1200.00m, stockItem.TotalInventoryValue);

        // 7. Verify A4 PDF & Thermal Receipt content + Phase 17 Technician scoped billing (can list scoped, cannot collect payment)
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/invoices/{draftInv.Id}/pdf", techToken))).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/invoices", techToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{draftInv.Id}/payments", techToken, new { amount = 10m, paymentMethod = "Cash" }))).StatusCode);

        var pdfResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/invoices/{draftInv.Id}/pdf", adminToken));
        Assert.Equal(HttpStatusCode.OK, pdfResp.StatusCode);
        Assert.Equal("application/pdf", pdfResp.Content.Headers.ContentType?.MediaType);
        var pdfText = Encoding.ASCII.GetString(await pdfResp.Content.ReadAsByteArrayAsync());
        Assert.StartsWith("%PDF-1.4", pdfText);
        Assert.Contains(issued.InvoiceNumber, pdfText);
        Assert.Contains("1,150.00", pdfText);
        Assert.Contains("GRAND TOTAL", pdfText);
        Assert.Contains("AMOUNT IN WORDS", pdfText);

        var receiptResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/invoices/{draftInv.Id}/receipt", adminToken));
        Assert.Equal(HttpStatusCode.OK, receiptResp.StatusCode);
        var receiptText = Encoding.ASCII.GetString(await receiptResp.Content.ReadAsByteArrayAsync());
        Assert.StartsWith("%PDF-1.4", receiptText);
        Assert.Contains("ORDINARY RECEIPT", receiptText);
    }

    [Fact]
    public async Task IssueInvoice_BlocksInsufficientStock_RollsBackOnFault_AndPropagatesUnknownCost()
    {
        using var faultFactory = _factory.WithWebHostBuilder(b => b.ConfigureServices(s =>
            s.AddSingleton<IBillingPostingHook>(new FaultingBillingPostingHook())));

        var client = _factory.CreateClient();
        var (adminId, mainCenterId, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var unique = Guid.NewGuid().ToString("N")[..6];

        var partResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/parts", adminToken, new { name = $"P12 Edge Part {unique}", sku = $"P12-E-{unique}", hsnSacCode = "8714", purchaseCost = 100m, sellingPrice = 200m }));
        var part = await partResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();
        var ticketId = await CreateTicketFixtureAsync(mainCenterId, adminId);

        // Draft with 5 units when stock is 0 => issue fails with 409 Conflict
        var draftResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/invoices", adminToken, new
        {
            ticketId,
            taxMode = "Exclusive",
            items = new[] { new { itemType = "Part", description = part!.Name, quantity = 5, unitPrice = 200m, discountAmount = 0m, gstRate = 0m, productId = part.Id } }
        }));
        var draft = await draftResp.Content.ReadFromJsonAsync<CreateInvoiceEndpoint.Response>();
        var failIssue = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{draft!.Id}/issue", adminToken, new { }));
        Assert.Equal(HttpStatusCode.Conflict, failIssue.StatusCode);

        // Seed unknown-cost inventory (qty 5, ValuationStatus = 'Unknown') and issue => HasUnknownCost = true, 0 COGS journal
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await conn.ExecuteAsync("""
                INSERT INTO public.InventoryTransactions (ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter, Notes, CreatedByUserId)
                VALUES (@CenterId, @ProductId, 'ManualAdjustment', 5, 0, 'Pre-existing unvalued stock', @ActorId);
                UPDATE public.ServiceCenterInventory
                SET ValuationStatus = 'Unknown', AverageUnitCost = NULL, TotalInventoryValue = NULL
                WHERE ServiceCenterId = @CenterId AND ProductId = @ProductId;
                """, new { CenterId = mainCenterId, ProductId = part.Id, ActorId = adminId });
        }

        // Fault-injection client proves rollback leaves Draft untouched
        var faultClient = faultFactory.CreateClient();
        var (_, _, faultToken) = await CreateAndLoginUserAsync(faultClient, "Admin");
        var faultIssue = await faultClient.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{draft.Id}/issue", faultToken, new { }));
        Assert.Equal(HttpStatusCode.InternalServerError, faultIssue.StatusCode);

        var stillDraft = await (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/invoices/{draft.Id}", adminToken)))
            .Content.ReadFromJsonAsync<GetInvoiceEndpoint.Response>();
        Assert.Equal("Draft", stillDraft!.InvoiceStatus);

        // Normal issue succeeds with HasUnknownCost = true and CogsJournalEntryId = null
        var okIssue = await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{draft.Id}/issue", adminToken, new { }));
        Assert.Equal(HttpStatusCode.OK, okIssue.StatusCode);
        var issued = await okIssue.Content.ReadFromJsonAsync<IssueInvoiceEndpoint.Response>();
        Assert.True(issued!.HasUnknownCost);

        var detail = await (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/invoices/{draft.Id}", adminToken)))
            .Content.ReadFromJsonAsync<GetInvoiceEndpoint.Response>();
        Assert.Null(detail!.CogsJournalEntryId);
    }

    private sealed class FaultingBillingPostingHook : IBillingPostingHook
    {
        public void BeforeInvoiceIssueCommit(Guid invoiceId) =>
            throw new InvalidOperationException("Simulated fault before invoice issue commit.");
    }
}
