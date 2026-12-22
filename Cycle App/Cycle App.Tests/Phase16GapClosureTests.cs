using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.ClientPortal;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase16GapClosureTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase16GapClosureTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed class FailingCustomerOtpSender : ICustomerOtpSender
    {
        public bool IsConfigured => true;
        public string ProviderName => "TestFailing";

        public Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
            string maskedPhone, string normalizedPhone, string otpCode, CancellationToken ct)
            => Task.FromResult<(bool, string?, string?)>((false, null, "Simulated provider outage"));
    }

    private sealed record LoginPayload(string AccessToken);

    private static HttpRequestMessage AuthReq(HttpMethod method, string url, string token, object? body = null)
    {
        var req = new HttpRequestMessage(method, url);
        req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        if (body is not null) req.Content = JsonContent.Create(body);
        return req;
    }

    private async Task<(Guid UserId, Guid CenterId, string Token)> CreateAdminAsync(HttpClient client)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var centerId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'MAIN';");
        var roleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Admin';");
        var userId = Guid.NewGuid();
        var email = $"p16_{userId:N}@test.local";
        var phone = $"+9191{Random.Shared.Next(10000000, 99999999)}";
        var hash = hasher.HashPassword("StrongP@ssword123!");

        await conn.ExecuteAsync("""
            INSERT INTO public.Users (Id, Email, PhoneNumber, PasswordHash, FirstName, LastName, UserType, IsActive, EmailVerifiedAt, PhoneVerifiedAt)
            VALUES (@UserId, @Email, @Phone, @Hash, 'P16', 'Admin', 'Staff', TRUE, NOW(), NOW());
            INSERT INTO public.UserRoles (UserId, RoleId) VALUES (@UserId, @RoleId);
            INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@UserId, @CenterId, TRUE);
            """, new { UserId = userId, Email = email, Phone = phone, Hash = hash, RoleId = roleId, CenterId = centerId });

        var loginResp = await client.PostAsJsonAsync("/api/auth/login", new { login = email, password = "StrongP@ssword123!" });
        loginResp.EnsureSuccessStatusCode();
        var payload = await loginResp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, centerId, payload!.AccessToken);
    }

    [Fact]
    public async Task OptionalNullFilters_PurchasesAndInvoices_Return200Without42P08()
    {
        var client = _factory.CreateClient();
        var (_, _, token) = await CreateAdminAsync(client);

        var purResp = await client.SendAsync(AuthReq(HttpMethod.Get, "/api/purchases?page=1&pageSize=20", token));
        Assert.Equal(HttpStatusCode.OK, purResp.StatusCode);

        var invResp = await client.SendAsync(AuthReq(HttpMethod.Get, "/api/invoices?page=1&pageSize=20", token));
        Assert.Equal(HttpStatusCode.OK, invResp.StatusCode);
    }

    [Fact]
    public async Task FailedOtpSend_SupersedesChallenge_PreventingVerification()
    {
        var failingFactory = _factory.WithWebHostBuilder(builder =>
        {
            builder.ConfigureServices(services =>
            {
                services.AddScoped<ICustomerOtpSender, FailingCustomerOtpSender>();
            });
        });

        using var scope = failingFactory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var customerId = Guid.NewGuid();
        var phone = $"+9192{Random.Shared.Next(10000000, 99999999)}";
        await conn.ExecuteAsync("""
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive, NotificationOptIn)
            VALUES (@Id, 'P16 FailOtp', @Phone, TRUE, TRUE);
            """, new { Id = customerId, Phone = phone });

        var client = failingFactory.CreateClient();
        var reqResp = await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone });
        Assert.Equal(HttpStatusCode.ServiceUnavailable, reqResp.StatusCode);

        var activeChallenges = await conn.QuerySingleAsync<int>("""
            SELECT COUNT(*) FROM public.CustomerOtpChallenges
            WHERE CustomerId = @CustomerId AND ConsumedAt IS NULL AND SupersededAt IS NULL;
            """, new { CustomerId = customerId });
        Assert.Equal(0, activeChallenges);
    }

    [Fact]
    public async Task NotificationsAndReminders_AreDeduplicated_AndNeverFabricatedForNullDueDate()
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var notifier = scope.ServiceProvider.GetRequiredService<CustomerNotificationService>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var centerId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'MAIN';");
        var statusNew = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE Name = 'New';");
        var priorityId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Priorities LIMIT 1;");
        var adminId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Users WHERE UserType = 'Staff' AND DeletedAt IS NULL LIMIT 1;");

        var customerId = Guid.NewGuid();
        var phone = $"+9193{Random.Shared.Next(10000000, 99999999)}";
        var cycleDueId = Guid.NewGuid();
        var cycleNullId = Guid.NewGuid();
        var ticketId = Guid.NewGuid();

        await conn.ExecuteAsync("""
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive, NotificationOptIn)
            VALUES (@CustomerId, 'P16 Notify', @Phone, TRUE, TRUE);
            INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, NextServiceDueDate, IsActive)
            VALUES (@CycleDueId, @CustomerId, 'Trek', 'FX2', CURRENT_DATE + 3, TRUE),
                   (@CycleNullId, @CustomerId, 'Giant', 'Escape', NULL, TRUE);
            INSERT INTO public.Tickets (Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, ContactPhone, Description, CreatedBy)
            VALUES (@TicketId, @TicketNumber, @CenterId, @CustomerId, @CycleDueId, @StatusId, @PriorityId, @Phone, 'Check', @AdminId);
            """, new
        {
            CustomerId = customerId,
            Phone = phone,
            CycleDueId = cycleDueId,
            CycleNullId = cycleNullId,
            TicketId = ticketId,
            TicketNumber = $"TKT-P16-{Random.Shared.Next(10000, 99999)}",
            CenterId = centerId,
            StatusId = statusNew,
            PriorityId = priorityId,
            AdminId = adminId
        });

        await notifier.EnqueueTicketStatusNotificationAsync(conn, null, ticketId, "In Progress", CancellationToken.None);
        await notifier.EnqueueTicketStatusNotificationAsync(conn, null, ticketId, "In Progress", CancellationToken.None);
        await notifier.EnsureDueDateRemindersAsync(conn, customerId, CancellationToken.None);
        await notifier.EnsureDueDateRemindersAsync(conn, customerId, CancellationToken.None);

        var statusCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM public.NotificationLogs WHERE CustomerId = @CustomerId AND NotificationType = 'TicketStatus' AND Status = 'Queued';",
            new { CustomerId = customerId });
        var reminderCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM public.NotificationLogs WHERE CustomerId = @CustomerId AND NotificationType = 'ServiceReminder' AND Status = 'Queued';",
            new { CustomerId = customerId });

        Assert.Equal(1, statusCount);
        Assert.Equal(1, reminderCount);
    }

    [Fact]
    public async Task StageE_FinancialFixture_ReconcilesExactTotals_AndJournalBalance()
    {
        var client = _factory.CreateClient();
        var (adminId, centerId, token) = await CreateAdminAsync(client);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var partId = Guid.NewGuid();
        var serviceId = Guid.NewGuid();
        var supplierId = Guid.NewGuid();
        var customerId = Guid.NewGuid();
        var cycleId = Guid.NewGuid();
        var ticketId = Guid.NewGuid();
        var statusReady = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE Name = 'Ready for Collection';");
        var priorityId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Priorities LIMIT 1;");
        var expCatId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ExpenseCategories LIMIT 1;");

        await conn.ExecuteAsync("""
            INSERT INTO public.Products (Id, Name, Sku, UnitPrice, PurchaseTaxRate, IsActive)
            VALUES (@PartId, @PartName, @Sku, 250.00, 0.00, TRUE);
            INSERT INTO public.Services (Id, Name, BasePrice, IsActive)
            VALUES (@ServiceId, @SvcName, 500.00, TRUE);
            INSERT INTO public.Suppliers (Id, Name, Phone, IsActive, CreatedBy)
            VALUES (@SupplierId, @SupName, '+919400000001', TRUE, @AdminId);
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive)
            VALUES (@CustomerId, 'P16 FinanceCust', @CustPhone, TRUE);
            INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, IsActive)
            VALUES (@CycleId, @CustomerId, 'Scott', 'Sub', TRUE);
            INSERT INTO public.Tickets (Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, CreatedBy)
            VALUES (@TicketId, @TktNum, @CenterId, @CustomerId, @CycleId, @StatusId, @PriorityId, @AdminId, @CustPhone, 'Stage E fixture', @AdminId);
            """, new
        {
            PartId = partId,
            PartName = $"P16 Chain {partId:N}"[..20],
            Sku = $"SKU-P16-{Random.Shared.Next(10000, 99999)}",
            ServiceId = serviceId,
            SvcName = $"P16 Tuneup {serviceId:N}"[..20],
            SupplierId = supplierId,
            SupName = $"Sup P16 {Random.Shared.Next(1000, 9999)}",
            AdminId = adminId,
            CustomerId = customerId,
            CustPhone = $"+9194{Random.Shared.Next(10000000, 99999999)}",
            CycleId = cycleId,
            TicketId = ticketId,
            TktNum = $"TKT-E-{Random.Shared.Next(10000, 99999)}",
            CenterId = centerId,
            StatusId = statusReady,
            PriorityId = priorityId
        });

        // 1. Purchase 10 @ 150 = 1500 (0% purchase tax for clean fixture baseline)
        var createPur = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/purchases", token, new
        {
            serviceCenterId = centerId,
            supplierId,
            purchaseDate = DateOnly.FromDateTime(DateTime.UtcNow).ToString("yyyy-MM-dd"),
            taxEligibility = "Eligible",
            items = new[] { new { productId = partId, quantity = 10, enteredUnitCost = 150m, taxMode = "Exclusive", gstRate = 0m } }
        }));
        Assert.True(createPur.StatusCode == HttpStatusCode.Created, await createPur.Content.ReadAsStringAsync());
        var purDoc = JsonDocument.Parse(await createPur.Content.ReadAsStringAsync());
        var purId = purDoc.RootElement.GetProperty("id").GetGuid();

        var postPur = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/purchases/{purId}/post", token, new
        {
            paymentMethod = "Cash",
            idempotencyKey = $"p16-pur-{purId}"
        }));
        Assert.Equal(HttpStatusCode.OK, postPur.StatusCode);

        // 2. Advance 200 UPI
        var advResp = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/tickets/{ticketId}/advances", token, new
        {
            amount = 200m,
            paymentMethod = "UPI",
            idempotencyKey = $"p16-adv-{ticketId}"
        }));
        Assert.Equal(HttpStatusCode.Created, advResp.StatusCode);

        // 3. Draft & Issue invoice: Service 500 + 18% tax (90) + 2 Parts @ 250 + 12% tax (60) = 1150
        var invCreate = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", token, new
        {
            ticketId,
            items = new object[]
            {
                new { itemType = "Service", serviceId, description = "Tuneup", quantity = 1, unitPrice = 500m, discountAmount = 0m, gstRate = 18m },
                new { itemType = "Part", productId = partId, description = "Chain", quantity = 2, unitPrice = 250m, discountAmount = 0m, gstRate = 12m }
            }
        }));
        Assert.Equal(HttpStatusCode.Created, invCreate.StatusCode);
        var invDoc = JsonDocument.Parse(await invCreate.Content.ReadAsStringAsync());
        var invId = invDoc.RootElement.GetProperty("id").GetGuid();

        var invIssue = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{invId}/issue", token, new
        {
            idempotencyKey = $"p16-iss-{invId}"
        }));
        Assert.Equal(HttpStatusCode.OK, invIssue.StatusCode);

        // 4. Final Cash settlement 950
        var payResp = await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{invId}/payments", token, new
        {
            amount = 950m,
            paymentMethod = "Cash",
            idempotencyKey = $"p16-pay-{invId}"
        }));
        Assert.True(payResp.StatusCode == HttpStatusCode.OK, await payResp.Content.ReadAsStringAsync());

        // 5. Expense 100 Cash
        var expResp = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/accounts/expenses", token, new
        {
            categoryId = expCatId,
            expenseDate = DateOnly.FromDateTime(DateTime.UtcNow).ToString("yyyy-MM-dd"),
            description = "P16 Stage E Shop Expense",
            amount = 100m,
            paymentMethod = "Cash",
            idempotencyKey = $"p16-exp-{ticketId}"
        }));
        Assert.Equal(HttpStatusCode.Created, expResp.StatusCode);

        // Verify Inventory remaining = 8 @ 150 = 1200
        var invRow = await conn.QuerySingleAsync<(decimal Qty, decimal AvgCost, decimal TotalVal)>("""
            SELECT QuantityOnHand, AverageUnitCost, TotalInventoryValue
            FROM public.ServiceCenterInventory
            WHERE ServiceCenterId = @CenterId AND ProductId = @PartId;
            """, new { CenterId = centerId, PartId = partId });
        Assert.Equal(8m, invRow.Qty);
        Assert.Equal(150m, invRow.AvgCost);
        Assert.Equal(1200m, invRow.TotalVal);

        // Verify all posted JournalEntries created by this fixture balance (SUM(Debit) = SUM(Credit))
        var unbalanced = await conn.QuerySingleAsync<int>("""
            SELECT COUNT(*) FROM (
                SELECT JournalEntryId, SUM(DebitAmount) AS D, SUM(CreditAmount) AS C
                FROM public.JournalEntryLines
                GROUP BY JournalEntryId
                HAVING SUM(DebitAmount) <> SUM(CreditAmount)
            ) t;
            """);
        Assert.Equal(0, unbalanced);
    }
}
