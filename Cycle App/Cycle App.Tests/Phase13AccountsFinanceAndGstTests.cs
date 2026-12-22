using System.IO.Compression;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using Cycle_App.Data;
using CycleMaintenance.Features.Billing.CreateInvoice;
using CycleMaintenance.Features.Parts.CreatePart;
using CycleMaintenance.Features.Purchases.CreatePurchase;
using CycleMaintenance.Features.Suppliers.CreateSupplier;
using CycleMaintenance.Services.Accounts;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase13AccountsFinanceAndGstTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase13AccountsFinanceAndGstTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private async Task<(Guid UserId, Guid CenterId, string Token)> CreateAndLoginUserAsync(
        HttpClient client,
        string roleName)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"p13_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
            VALUES ('P13', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE, 1)
            RETURNING Id;
            """, new { LastName = unique, Email = email, Phone = phone, Hash = hash });

        var roleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE LOWER(Name) = LOWER(@RoleName);", new { RoleName = roleName });
        await conn.ExecuteAsync("INSERT INTO UserRoles (UserId, RoleId) VALUES (@UserId, @RoleId);", new { UserId = userId, RoleId = roleId });

        var centerId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM ServiceCenters WHERE Code = 'MAIN';");
        await conn.ExecuteAsync("INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@UserId, @CenterId, TRUE);", new { UserId = userId, CenterId = centerId });

        var loginResp = await client.PostAsJsonAsync("/api/auth/login", new { login = email, password });
        loginResp.EnsureSuccessStatusCode();
        var payload = await loginResp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, centerId, payload!.AccessToken);
    }

    private async Task<Guid> CreateIsolatedCenterAsync(Guid adminId)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        var code = $"P13_{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
        return await conn.QuerySingleAsync<Guid>("""
            INSERT INTO ServiceCenters (Code, Name, Address, City, State, PostalCode, Country, PhoneNumber, Email, Timezone, IsActive)
            VALUES (@Code, @Name, '100 Finance Way', 'Bengaluru', 'Karnataka', '560001', 'India', '+919876543210', 'p13@test.local', 'Asia/Kolkata', TRUE)
            RETURNING Id;
            """, new { Code = code, Name = $"Center {code}" });
    }

    private async Task<Guid> CreateTicketAsync(Guid centerId, Guid actorId)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        var unique = Guid.NewGuid().ToString("N")[..8];
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var customerId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO CustomerProfiles (Name, PhoneNumber, Email, IsActive)
            VALUES (@Name, @Phone, @Email, TRUE) RETURNING Id;
            """, new { Name = $"P13 Cust {unique}", Phone = phone, Email = $"p13c_{unique}@test.local" });
        var cycleId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Cycles (CustomerId, Brand, Model, SerialNumber, IsActive)
            VALUES (@CustomerId, 'Giant', 'Escape', @Sn, TRUE) RETURNING Id;
            """, new { CustomerId = customerId, Sn = $"SN-{unique}" });
        var statusId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Statuses WHERE Name = 'New' LIMIT 1;");
        var priorityId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Priorities LIMIT 1;");

        return await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, ContactPhone, Description, CreatedBy)
            VALUES (@Num, @CenterId, @CustomerId, @CycleId, @StatusId, @PriorityId, @Phone, 'Overhaul', @ActorId)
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
    public void SpreadsheetSanitizer_NeutralizesFormulaInjection()
    {
        Assert.Equal("'=SUM(A1)", AccountsExportBuilder.SanitizeSpreadsheetCell("=SUM(A1)"));
        Assert.Equal("'+1+1", AccountsExportBuilder.SanitizeSpreadsheetCell("+1+1"));
        Assert.Equal("'-100", AccountsExportBuilder.SanitizeSpreadsheetCell("-100"));
        Assert.Equal("'@cmd", AccountsExportBuilder.SanitizeSpreadsheetCell("@cmd"));
        Assert.Equal("Normal Text", AccountsExportBuilder.SanitizeSpreadsheetCell("Normal Text"));
    }

    [Fact]
    public async Task EndToEnd_FinancialReconciliation_And_Exports()
    {
        var client = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var (_, _, techToken) = await CreateAndLoginUserAsync(client, "Technician");
        var centerId = await CreateIsolatedCenterAsync(adminId);
        var unique = Guid.NewGuid().ToString("N")[..6];

        // 1. Purchase 10 @ 150 (Eligible 0% => 1500 inventory, 1500 Cash out)
        var sup = await (await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/suppliers", adminToken, new { name = $"P13 Sup {unique}", phone = "+919866661111" })))
            .Content.ReadFromJsonAsync<CreateSupplierEndpoint.Response>();
        var part = await (await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/parts", adminToken, new { name = $"P13 Part {unique}", sku = $"P13-P-{unique}", hsnSacCode = "8714", purchaseCost = 150m, sellingPrice = 250m })))
            .Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();
        var pur = await (await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/purchases", adminToken, new
        {
            serviceCenterId = centerId,
            supplierId = sup!.Id,
            taxEligibility = "Eligible",
            items = new[] { new { productId = part!.Id, quantity = 10, enteredUnitCost = 150m, taxMode = "Exclusive", gstRate = 0m } }
        }))).Content.ReadFromJsonAsync<CreatePurchaseEndpoint.Response>();
        await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/purchases/{pur!.Id}/post", adminToken, new { paymentMethod = "Cash" }));

        // 2. Ticket Advance 200 (UPI) + Invoice (500+90 svc, 500+60 parts = 1150) + Issue + Final 950 (Cash)
        var ticketId = await CreateTicketAsync(centerId, adminId);
        await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/tickets/{ticketId}/advances", adminToken, new { paymentMethod = "UPI", amount = 200m }));
        var inv = await (await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/invoices", adminToken, new
        {
            ticketId,
            taxMode = "Exclusive",
            items = new object[]
            {
                new { itemType = "Service", description = "Service", quantity = 1, unitPrice = 500m, discountAmount = 0m, gstRate = 18m },
                new { itemType = "Part", description = part.Name, quantity = 2, unitPrice = 250m, discountAmount = 0m, gstRate = 12m, productId = part.Id }
            }
        }))).Content.ReadFromJsonAsync<CreateInvoiceEndpoint.Response>();
        await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{inv!.Id}/issue", adminToken, new { }));
        await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{inv.Id}/payments", adminToken, new { paymentMethod = "Cash", amount = 950m }));

        // 3. Record Expense 100 (Cash, idempotent)
        var cats = await (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/accounts/expense-categories", adminToken)))
            .Content.ReadFromJsonAsync<List<dynamic>>();
        Guid catId = Guid.Parse((string)cats![0].GetProperty("id").GetString());
        var expKey = $"exp-{unique}";
        var exp1 = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/accounts/expenses", adminToken, new
        {
            serviceCenterId = centerId,
            categoryId = catId,
            description = "Workshop cleaning",
            amount = 100m,
            paymentMethod = "Cash",
            idempotencyKey = expKey
        }));
        Assert.Equal(HttpStatusCode.Created, exp1.StatusCode);

        var expReplay = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/accounts/expenses", adminToken, new
        {
            serviceCenterId = centerId,
            categoryId = catId,
            description = "Workshop cleaning",
            amount = 100m,
            paymentMethod = "Cash",
            idempotencyKey = expKey
        }));
        Assert.Equal(HttpStatusCode.OK, expReplay.StatusCode);

        // 4. Verify Dashboard, P&L, Trial Balance, Balance Sheet, Cash Flow
        var dash = await (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/accounts/dashboard?period=fy&serviceCenterId={centerId}", adminToken)))
            .Content.ReadFromJsonAsync<AccountsDashboardDto>();
        Assert.Equal(1000.00m, dash!.RecordedSalesExclTax);
        Assert.Equal(100.00m, dash.RecordedExpenses);
        Assert.Equal(1200.00m, dash.KnownStockValue);
        Assert.Equal(0.00m, dash.OutstandingReceivable);
        Assert.Equal(150.00m, dash.OutputTaxProvisional);
        Assert.Equal(700.00m, dash.GrossRecordedProfit);
        Assert.Equal(600.00m, dash.NetRecordedProfit);

        var tb = await (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/accounts/trial-balance?period=fy&serviceCenterId={centerId}", adminToken)))
            .Content.ReadFromJsonAsync<TrialBalanceDto>();
        Assert.True(tb!.IsBalanced);
        Assert.Equal(0, tb.HeaderLineDiscrepancyCount);
        Assert.Equal(tb.TotalClosingDebit, tb.TotalClosingCredit);

        var bs = await (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/accounts/balance-sheet?period=fy&serviceCenterId={centerId}", adminToken)))
            .Content.ReadFromJsonAsync<BalanceSheetDto>();
        Assert.True(bs!.IsBalanced);
        Assert.Equal(bs.TotalAssets, bs.TotalLiabilities + bs.TotalEquity);

        var cf = await (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/accounts/cash-flow?period=fy&serviceCenterId={centerId}", adminToken)))
            .Content.ReadFromJsonAsync<CashFlowDto>();
        Assert.Equal(-450.00m, cf!.NetMovement);

        // 5. Verify XLSX & PDF exports + Admin-only authorization
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/accounts/dashboard", techToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/accounts/export?report=trial-balance&format=xlsx", techToken))).StatusCode);

        var xlsxResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/accounts/export?report=trial-balance&format=xlsx&period=fy&serviceCenterId={centerId}", adminToken));
        Assert.Equal(HttpStatusCode.OK, xlsxResp.StatusCode);
        var xlsxBytes = await xlsxResp.Content.ReadAsByteArrayAsync();
        Assert.Equal((byte)'P', xlsxBytes[0]);
        Assert.Equal((byte)'K', xlsxBytes[1]);
        using (var zip = new ZipArchive(new MemoryStream(xlsxBytes), ZipArchiveMode.Read))
        {
            Assert.NotNull(zip.GetEntry("xl/worksheets/sheet1.xml"));
        }

        var pdfResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/accounts/export?report=profit-loss&format=pdf&period=fy&serviceCenterId={centerId}", adminToken));
        Assert.Equal(HttpStatusCode.OK, pdfResp.StatusCode);
        var pdfText = Encoding.ASCII.GetString(await pdfResp.Content.ReadAsByteArrayAsync());
        Assert.StartsWith("%PDF-1.4", pdfText);
        Assert.Contains("600.00", pdfText);
    }

    [Fact]
    public async Task UnknownCostBlocksProfit_And_ExpenseFaultRollsBackAtomically()
    {
        using var faultFactory = _factory.WithWebHostBuilder(b => b.ConfigureServices(s =>
            s.AddSingleton<IExpensePostingHook>(new FaultingExpenseHook())));

        var client = _factory.CreateClient();
        var (adminId, _, adminToken) = await CreateAndLoginUserAsync(client, "Admin");
        var centerId = await CreateIsolatedCenterAsync(adminId);
        var unique = Guid.NewGuid().ToString("N")[..6];

        var part = await (await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/parts", adminToken, new { name = $"P13 Unk {unique}", sku = $"P13-U-{unique}", hsnSacCode = "8714", purchaseCost = 100m, sellingPrice = 200m })))
            .Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await conn.ExecuteAsync("""
                INSERT INTO public.InventoryTransactions (ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter, Notes, CreatedByUserId)
                VALUES (@CenterId, @ProductId, 'ManualAdjustment', 5, 0, 'Pre-existing unvalued', @ActorId);
                UPDATE public.ServiceCenterInventory
                SET ValuationStatus = 'Unknown', AverageUnitCost = NULL, TotalInventoryValue = NULL
                WHERE ServiceCenterId = @CenterId AND ProductId = @ProductId;
                """, new { CenterId = centerId, ProductId = part!.Id, ActorId = adminId });
        }

        var dash = await (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/accounts/dashboard?period=fy&serviceCenterId={centerId}", adminToken)))
            .Content.ReadFromJsonAsync<AccountsDashboardDto>();
        Assert.True(dash!.Completeness.ProfitBlocked);
        Assert.Null(dash.GrossRecordedProfit);
        Assert.Null(dash.NetRecordedProfit);

        // Faulty expense leaves zero rows
        var cats = await (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/accounts/expense-categories", adminToken)))
            .Content.ReadFromJsonAsync<List<dynamic>>();
        Guid catId = Guid.Parse((string)cats![0].GetProperty("id").GetString());

        var faultClient = faultFactory.CreateClient();
        var (_, _, faultToken) = await CreateAndLoginUserAsync(faultClient, "Admin");
        var faultResp = await faultClient.SendAsync(AuthRequest(HttpMethod.Post, "/api/accounts/expenses", faultToken, new
        {
            serviceCenterId = centerId,
            categoryId = catId,
            description = "Should rollback",
            amount = 50m,
            paymentMethod = "Cash"
        }));
        Assert.Equal(HttpStatusCode.InternalServerError, faultResp.StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            Assert.Equal(0, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.Expenses WHERE ServiceCenterId = @CenterId;", new { CenterId = centerId }));
        }
    }

    private sealed class FaultingExpenseHook : IExpensePostingHook
    {
        public void BeforeExpenseCommit(Guid expenseId) =>
            throw new ApplicationException("Simulated fault before expense commit.");
    }
}
