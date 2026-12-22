using System.Collections.Concurrent;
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
public class Phase17PolicyIntegrationTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase17PolicyIntegrationTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed class DualChannelFakeOtpSender : ICustomerOtpSender
    {
        public bool IsConfigured => true;
        public string ProviderName => "TestDualFake";
        public ConcurrentDictionary<string, (string Channel, string Code)> SentCodes { get; } = new();

        public Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
            string maskedPhone, string normalizedPhone, string otpCode, CancellationToken ct)
            => SendOtpAsync("SMS", maskedPhone, normalizedPhone, otpCode, ct);

        public Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
            string channel, string maskedPhone, string normalizedPhone, string otpCode, CancellationToken ct)
        {
            SentCodes[normalizedPhone] = (channel, otpCode);
            return Task.FromResult<(bool, string?, string?)>((true, $"fake-{channel}-{Guid.NewGuid():N}", null));
        }
    }

    private sealed class ThrowingOtpSender : ICustomerOtpSender
    {
        public bool IsConfigured => true;
        public string ProviderName => "TestThrowing";

        public Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
            string maskedPhone, string normalizedPhone, string otpCode, CancellationToken ct)
            => throw new HttpRequestException("Simulated network timeout");
    }

    private sealed class MutableFakeTimeProvider : TimeProvider
    {
        private DateTimeOffset _utcNow;
        public MutableFakeTimeProvider(DateTimeOffset initialUtc) => _utcNow = initialUtc;
        public void SetUtcNow(DateTimeOffset utcNow) => _utcNow = utcNow;
        public override DateTimeOffset GetUtcNow() => _utcNow;
    }

    private sealed record LoginPayload(string AccessToken);
    private sealed record VerifyPayload(string AccessToken, Guid CustomerId, string CustomerName);

    private static HttpRequestMessage AuthReq(HttpMethod method, string url, string token, object? body = null)
    {
        var req = new HttpRequestMessage(method, url);
        req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        if (body is not null) req.Content = JsonContent.Create(body);
        return req;
    }

    private async Task<(Guid UserId, Guid CenterId, string Token)> CreateStaffUserAsync(HttpClient client, string roleName, string centerCode = "MAIN")
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var centerId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = @Code;", new { Code = centerCode });
        var roleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = @Role;", new { Role = roleName });
        var userId = Guid.NewGuid();
        var email = $"p17_{roleName.ToLowerInvariant()}_{userId:N}@test.local";
        var phone = $"+9195{Random.Shared.Next(10000000, 99999999)}";
        var hash = hasher.HashPassword("StrongP@ssword123!");

        await conn.ExecuteAsync("""
            INSERT INTO public.Users (Id, Email, PhoneNumber, PasswordHash, FirstName, LastName, UserType, IsActive, EmailVerifiedAt, PhoneVerifiedAt)
            VALUES (@UserId, @Email, @Phone, @Hash, 'P17', @RoleName, 'Staff', TRUE, NOW(), NOW());
            INSERT INTO public.UserRoles (UserId, RoleId) VALUES (@UserId, @RoleId);
            INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@UserId, @CenterId, TRUE);
            """, new { UserId = userId, Email = email, Phone = phone, Hash = hash, RoleName = roleName, RoleId = roleId, CenterId = centerId });

        var loginResp = await client.PostAsJsonAsync("/api/auth/login", new { login = email, password = "StrongP@ssword123!" });
        loginResp.EnsureSuccessStatusCode();
        var payload = await loginResp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, centerId, payload!.AccessToken);
    }

    [Fact]
    public async Task StageB_ManagerPermissions_ScopedOperations_AddOnlyCatalogue_AndFinanceDenied()
    {
        var client = _factory.CreateClient();
        var (mgrId, mainCenterId, mgrToken) = await CreateStaffUserAsync(client, "Manager", "MAIN");
        var (_, secCenterId, _) = await CreateStaffUserAsync(client, "Admin", "TEST_SECONDARY");

        // Manager can access dashboard & inventory (cost redacted)
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/dashboard/summary", mgrToken))).StatusCode);
        var invResp = await client.SendAsync(AuthReq(HttpMethod.Get, "/api/inventory", mgrToken));
        Assert.Equal(HttpStatusCode.OK, invResp.StatusCode);
        var invJson = await invResp.Content.ReadAsStringAsync();
        Assert.Contains("\"totalInventoryValue\":null", invJson);

        // Manager can add service (add-only) and logs ManagerAction in NotificationLogs, but cannot update/delete
        var svcName = $"P17 MgrSvc {Guid.NewGuid():N}"[..24];
        var createSvc = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/services", mgrToken, new { name = svcName, cost = 350m }));
        Assert.Equal(HttpStatusCode.Created, createSvc.StatusCode);
        var svcId = JsonDocument.Parse(await createSvc.Content.ReadAsStringAsync()).RootElement.GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Put, $"/api/services/{svcId}", mgrToken, new { name = svcName, cost = 400m }))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Delete, $"/api/services/{svcId}", mgrToken))).StatusCode);

        // Manager is denied Accounts, Purchases, Suppliers, Parts read (cost), and User Admin
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/accounts/dashboard", mgrToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/purchases", mgrToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/suppliers", mgrToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/parts", mgrToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, "/api/users", mgrToken))).StatusCode);

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        var auditCount = await conn.QuerySingleAsync<int>(
            "SELECT COUNT(*) FROM public.NotificationLogs WHERE UserId = @UserId AND NotificationType = 'ManagerAction';",
            new { UserId = mgrId });
        Assert.True(auditCount >= 1);
        Assert.NotEqual(mainCenterId, secCenterId);
    }

    [Fact]
    public async Task StageC_ScopedBilling_And_DiscountSecurity_EnforcedServerSide()
    {
        var client = _factory.CreateClient();
        var (_, mainCenterId, adminToken) = await CreateStaffUserAsync(client, "Admin", "MAIN");
        var (_, _, mgrToken) = await CreateStaffUserAsync(client, "Manager", "MAIN");
        var (_, _, secMgrToken) = await CreateStaffUserAsync(client, "Manager", "TEST_SECONDARY");
        var (techId, _, techToken) = await CreateStaffUserAsync(client, "Technician", "MAIN");
        var (empId, _, empToken) = await CreateStaffUserAsync(client, "Employee", "MAIN");

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var serviceId = Guid.NewGuid();
        var customerId = Guid.NewGuid();
        var cycleId = Guid.NewGuid();
        var tktTech = Guid.NewGuid();
        var tktMgr = Guid.NewGuid();
        var tktEmp = Guid.NewGuid();
        var statusReady = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE Name = 'Ready for Collection';");
        var priorityId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Priorities LIMIT 1;");

        await conn.ExecuteAsync("""
            INSERT INTO public.Services (Id, Name, BasePrice, IsActive) VALUES (@ServiceId, @SvcName, 500.00, TRUE);
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive) VALUES (@CustomerId, 'P17 BillCust', @Phone, TRUE);
            INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, IsActive) VALUES (@CycleId, @CustomerId, 'Trek', 'Marlin', TRUE);
            INSERT INTO public.Tickets (Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, CreatedBy)
            VALUES
                (@TktTech, @N1, @CenterId, @CustomerId, @CycleId, @StatusId, @PriorityId, @TechId, @Phone, 'Tech ticket', @TechId),
                (@TktMgr,  @N2, @CenterId, @CustomerId, @CycleId, @StatusId, @PriorityId, @TechId, @Phone, 'Mgr ticket',  @TechId),
                (@TktEmp,  @N3, @CenterId, @CustomerId, @CycleId, @StatusId, @PriorityId, @EmpId,  @Phone, 'Emp ticket',  @EmpId);
            """, new
        {
            ServiceId = serviceId,
            SvcName = $"P17 Svc {serviceId:N}"[..20],
            CustomerId = customerId,
            Phone = $"+9196{Random.Shared.Next(10000000, 99999999)}",
            CycleId = cycleId,
            CenterId = mainCenterId,
            StatusId = statusReady,
            PriorityId = priorityId,
            TechId = techId,
            EmpId = empId,
            TktTech = tktTech,
            TktMgr = tktMgr,
            TktEmp = tktEmp,
            N1 = $"TKT-17A-{Random.Shared.Next(1000, 9999)}",
            N2 = $"TKT-17B-{Random.Shared.Next(1000, 9999)}",
            N3 = $"TKT-17C-{Random.Shared.Next(1000, 9999)}"
        });

        // Employee cannot generate invoices (403)
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", empToken, new
        {
            ticketId = tktEmp,
            items = new[] { new { itemType = "Service", serviceId, description = "Tune", quantity = 1, unitPrice = 500m, discountAmount = 0m, gstRate = 18m } }
        }))).StatusCode);

        // Technician cannot apply discount (403) or override catalogue price (403)
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", techToken, new
        {
            ticketId = tktTech,
            items = new[] { new { itemType = "Service", serviceId, description = "Tune", quantity = 1, unitPrice = 500m, discountAmount = 50m, gstRate = 18m } }
        }))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", techToken, new
        {
            ticketId = tktTech,
            items = new[] { new { itemType = "Service", serviceId, description = "Tune", quantity = 1, unitPrice = 450m, discountAmount = 0m, gstRate = 18m } }
        }))).StatusCode);

        // Technician can draft & issue undiscounted assigned ticket invoice, and cannot settle payment (403)
        var techDraft = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", techToken, new
        {
            ticketId = tktTech,
            items = new[] { new { itemType = "Service", serviceId, description = "Tune", quantity = 1, unitPrice = 500m, discountAmount = 0m, gstRate = 18m } }
        }));
        Assert.Equal(HttpStatusCode.Created, techDraft.StatusCode);
        var techInvId = JsonDocument.Parse(await techDraft.Content.ReadAsStringAsync()).RootElement.GetProperty("id").GetGuid();

        // Cross-center Manager denied on MAIN invoice
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Get, $"/api/invoices/{techInvId}", secMgrToken))).StatusCode);

        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{techInvId}/issue", techToken, new { idempotencyKey = $"p17-tech-{techInvId}" }))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{techInvId}/payments", techToken, new { amount = 590m, paymentMethod = "Cash" }))).StatusCode);

        // Manager creates discounted draft -> Technician can issue ONLY if unchanged; tampered snapshot fails closed
        var mgrDraft = await client.SendAsync(AuthReq(HttpMethod.Post, "/api/invoices", mgrToken, new
        {
            ticketId = tktMgr,
            items = new[] { new { itemType = "Service", serviceId, description = "Tune", quantity = 1, unitPrice = 500m, discountAmount = 50m, gstRate = 18m } }
        }));
        Assert.Equal(HttpStatusCode.Created, mgrDraft.StatusCode);
        var mgrInvId = JsonDocument.Parse(await mgrDraft.Content.ReadAsStringAsync()).RootElement.GetProperty("id").GetGuid();

        // Technician cannot modify approved discounted draft (403)
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Put, $"/api/invoices/{mgrInvId}", techToken, new
        {
            items = new[] { new { itemType = "Service", serviceId, description = "Tune", quantity = 1, unitPrice = 500m, discountAmount = 0m, gstRate = 18m } }
        }))).StatusCode);

        // Technician can issue unchanged Manager-approved discounted draft, and Manager cannot collect payment (Admin only)
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{mgrInvId}/issue", techToken, new { idempotencyKey = $"p17-mgr-{mgrInvId}" }))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{mgrInvId}/payments", mgrToken, new { amount = 531m, paymentMethod = "Cash" }))).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(AuthReq(HttpMethod.Post, $"/api/invoices/{mgrInvId}/payments", adminToken, new { amount = 531m, paymentMethod = "Cash", idempotencyKey = $"p17-adm-{mgrInvId}" }))).StatusCode);
    }

    [Fact]
    public async Task StageD_DualChannelOtp_SmsAndWhatsApp_SharedCooldown_AndExceptionSupersession()
    {
        var fakeSender = new DualChannelFakeOtpSender();
        var customFactory = _factory.WithWebHostBuilder(b => b.ConfigureServices(s => s.AddSingleton<ICustomerOtpSender>(fakeSender)));

        using var scope = customFactory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var c1 = Guid.NewGuid();
        var c2 = Guid.NewGuid();
        var p1 = $"+9197{Random.Shared.Next(10000000, 99999999)}";
        var p2 = $"+9198{Random.Shared.Next(10000000, 99999999)}";
        await conn.ExecuteAsync("""
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive) VALUES (@C1, 'P17 SMS', @P1, TRUE), (@C2, 'P17 WA', @P2, TRUE);
            """, new { C1 = c1, P1 = p1, C2 = c2, P2 = p2 });

        var client = customFactory.CreateClient();

        // Unsupported channel rejected (400)
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = p1, channel = "Telegram" })).StatusCode);

        // 1. SMS login & shared cooldown blocks immediate WhatsApp switch (429)
        Assert.Equal(HttpStatusCode.OK, (await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = p1, channel = "SMS" })).StatusCode);
        Assert.Equal("SMS", fakeSender.SentCodes[p1].Channel);
        Assert.Equal(HttpStatusCode.TooManyRequests, (await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = p1, channel = "WhatsApp" })).StatusCode);

        var verifySms = await client.PostAsJsonAsync("/api/client/auth/verify-otp", new { phone = p1, otp = fakeSender.SentCodes[p1].Code });
        Assert.Equal(HttpStatusCode.OK, verifySms.StatusCode);

        // 2. WhatsApp login on second customer
        Assert.Equal(HttpStatusCode.OK, (await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = p2, channel = "WhatsApp" })).StatusCode);
        Assert.Equal("WhatsApp", fakeSender.SentCodes[p2].Channel);
        var verifyWa = await client.PostAsJsonAsync("/api/client/auth/verify-otp", new { phone = p2, otp = fakeSender.SentCodes[p2].Code });
        Assert.Equal(HttpStatusCode.OK, verifyWa.StatusCode);

        // 3. Throwing sender supersedes challenge (fresh customer to avoid p2 cooldown)
        var c3 = Guid.NewGuid();
        var p3 = $"+9199{Random.Shared.Next(10000000, 99999999)}";
        await conn.ExecuteAsync("INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive) VALUES (@C3, 'P17 Throw', @P3, TRUE);", new { C3 = c3, P3 = p3 });
        var throwFactory = _factory.WithWebHostBuilder(b => b.ConfigureServices(s => s.AddSingleton<ICustomerOtpSender, ThrowingOtpSender>()));
        var throwClient = throwFactory.CreateClient();
        Assert.Equal(HttpStatusCode.ServiceUnavailable, (await throwClient.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = p3, channel = "SMS" })).StatusCode);
        var activeCount = await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.CustomerOtpChallenges WHERE CustomerId = @Id AND ConsumedAt IS NULL AND SupersededAt IS NULL;", new { Id = c3 });
        Assert.Equal(0, activeCount);
    }

    [Fact]
    public async Task StageE_ThreeDayServiceReminderScheduler_IstBoundary_AndDeduplication()
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var customerId = Guid.NewGuid();
        var cycleDueMinus4 = Guid.NewGuid();
        var cycleDueMinus3 = Guid.NewGuid();
        var cycleOverdue = Guid.NewGuid();
        var cycleNull = Guid.NewGuid();
        var phone = $"+9199{Random.Shared.Next(10000000, 99999999)}";

        await conn.ExecuteAsync("""
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive) VALUES (@CustomerId, 'P17 Scheduler', @Phone, TRUE);
            INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, NextServiceDueDate, IsActive)
            VALUES
                (@C4,   @CustomerId, 'B1', 'M4', DATE '2026-12-24', TRUE),
                (@C3,   @CustomerId, 'B2', 'M3', DATE '2026-12-23', TRUE),
                (@COvd, @CustomerId, 'B3', 'MO', DATE '2026-12-19', TRUE),
                (@CNul, @CustomerId, 'B4', 'MN', NULL, TRUE);
            """, new { CustomerId = customerId, Phone = phone, C4 = cycleDueMinus4, C3 = cycleDueMinus3, COvd = cycleOverdue, CNul = cycleNull });

        // 2026-12-20 11:30 IST
        var clock = new MutableFakeTimeProvider(new DateTimeOffset(2026, 12, 20, 6, 0, 0, TimeSpan.Zero));
        var notifier = new CustomerNotificationService(clock);

        await notifier.EnsureDueDateRemindersAsync(conn, customerId, CancellationToken.None);
        await notifier.EnsureDueDateRemindersAsync(conn, customerId, CancellationToken.None);

        var keys = (await conn.QueryAsync<string>(
            "SELECT IdempotencyKey FROM public.NotificationLogs WHERE CustomerId = @Id AND NotificationType = 'ServiceReminder';",
            new { Id = customerId })).ToList();

        Assert.Single(keys);
        Assert.Equal($"reminder:{cycleDueMinus3}:2026-12-23:3d", keys[0]);

        // Advance to 2026-12-21 IST -> C4 (due 2026-12-24) now enters exact 3-day window!
        clock.SetUtcNow(new DateTimeOffset(2026, 12, 21, 6, 0, 0, TimeSpan.Zero));
        await notifier.EnsureDueDateRemindersAsync(conn, customerId, CancellationToken.None);
        var keysDay2 = (await conn.QueryAsync<string>(
            "SELECT IdempotencyKey FROM public.NotificationLogs WHERE CustomerId = @Id AND NotificationType = 'ServiceReminder' ORDER BY CreatedAt;",
            new { Id = customerId })).ToList();
        Assert.Equal(2, keysDay2.Count);
        Assert.Contains($"reminder:{cycleDueMinus4}:2026-12-24:3d", keysDay2);
    }
}
