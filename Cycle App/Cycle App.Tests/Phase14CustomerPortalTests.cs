using System.Collections.Concurrent;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using Cycle_App.Data;
using CycleMaintenance.Features.Billing.CreateInvoice;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.ClientPortal;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase14CustomerPortalTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public Phase14CustomerPortalTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed class FakeCustomerOtpSender : ICustomerOtpSender
    {
        public bool IsConfigured => true;
        public string ProviderName => "TestFake";
        public ConcurrentDictionary<string, string> LastOtpByPhone { get; } = new();

        public Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
            string maskedPhone, string normalizedPhone, string otpCode, CancellationToken ct)
        {
            LastOtpByPhone[normalizedPhone] = otpCode;
            return Task.FromResult<(bool, string?, string?)>((true, $"fake-{Guid.NewGuid():N}", null));
        }
    }

    private sealed record VerifyPayload(string AccessToken, Guid CustomerId, string CustomerName);
    private sealed record AdminLoginPayload(string AccessToken);

    private static HttpRequestMessage AuthRequest(HttpMethod method, string url, string token, object? body = null)
    {
        var req = new HttpRequestMessage(method, url);
        req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        if (body is not null) req.Content = JsonContent.Create(body);
        return req;
    }

    [Fact]
    public async Task DisabledOtpProvider_FailsClosedWith503()
    {
        var client = _factory.CreateClient();
        var resp = await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = "+919876543210" });
        Assert.Equal(HttpStatusCode.ServiceUnavailable, resp.StatusCode);
    }

    [Fact]
    public async Task OtpLifecycle_TokenIsolation_Idor_Appointments_Feedback_And_Pdf()
    {
        var fakeSender = new FakeCustomerOtpSender();
        using var portalFactory = _factory.WithWebHostBuilder(b => b.ConfigureServices(s =>
        {
            s.AddSingleton<ICustomerOtpSender>(fakeSender);
        }));

        var client = portalFactory.CreateClient();
        var phoneA = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var phoneB = $"+919{Random.Shared.Next(100000000, 999999999)}";
        Guid custA, custB, cycleA, cycleB, ticketCompletedA, ticketOpenB, centerId, adminId;

        using (var scope = portalFactory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
            await using var conn = await db.CreateOpenConnectionAsync();

            var unique = Guid.NewGuid().ToString("N")[..8];
            adminId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
                VALUES ('P14', @L, @E, @P, @H, 'Staff', TRUE, 1) RETURNING Id;
                """, new { L = unique, E = $"p14adm_{unique}@test.local", P = $"+919{Random.Shared.Next(100000000, 999999999)}", H = hasher.HashPassword("ValidPass123!") });
            var adminRoleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE Name = 'Admin';");
            await conn.ExecuteAsync("INSERT INTO UserRoles (UserId, RoleId) VALUES (@U, @R);", new { U = adminId, R = adminRoleId });
            centerId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM ServiceCenters WHERE Code = 'MAIN';");
            await conn.ExecuteAsync("INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@U, @C, TRUE);", new { U = adminId, C = centerId });

            custA = await conn.QuerySingleAsync<Guid>("INSERT INTO CustomerProfiles (Name, PhoneNumber, IsActive) VALUES ('Customer A', @P, TRUE) RETURNING Id;", new { P = phoneA });
            custB = await conn.QuerySingleAsync<Guid>("INSERT INTO CustomerProfiles (Name, PhoneNumber, IsActive) VALUES ('Customer B', @P, TRUE) RETURNING Id;", new { P = phoneB });

            cycleA = await conn.QuerySingleAsync<Guid>("INSERT INTO Cycles (CustomerId, Brand, Model, SerialNumber, NextServiceDueDate, IsActive) VALUES (@C, 'Trek', 'Marlin', @S, CURRENT_DATE + 7, TRUE) RETURNING Id;", new { C = custA, S = $"SNA-{unique}" });
            cycleB = await conn.QuerySingleAsync<Guid>("INSERT INTO Cycles (CustomerId, Brand, Model, SerialNumber, IsActive) VALUES (@C, 'Giant', 'Talon', @S, TRUE) RETURNING Id;", new { C = custB, S = $"SNB-{unique}" });

            var completedStatus = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Statuses WHERE Name = 'Completed' LIMIT 1;");
            var newStatus = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Statuses WHERE Name = 'New' LIMIT 1;");
            var prio = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Priorities LIMIT 1;");

            var completedAt = DateTimeOffset.UtcNow;
            ticketCompletedA = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, FinalAmount, CompletedAt, CompletedBy, IsLocked, CreatedBy)
                VALUES (@N, @C, @Cust, @Cyc, @S, @P, @A, @Ph, 'Tune up', 500.00, @CompAt, @A, TRUE, @A) RETURNING Id;
                """, new { N = $"TKTA-{unique}", C = centerId, Cust = custA, Cyc = cycleA, S = completedStatus, P = prio, Ph = phoneA, A = adminId, CompAt = completedAt });

            ticketOpenB = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Tickets (TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, ContactPhone, Description, CreatedBy)
                VALUES (@N, @C, @Cust, @Cyc, @S, @P, @Ph, 'Other cust ticket', @A) RETURNING Id;
                """, new { N = $"TKTB-{unique}", C = centerId, Cust = custB, Cyc = cycleB, S = newStatus, P = prio, Ph = phoneB, A = adminId });

            await conn.ExecuteAsync("""
                INSERT INTO ServiceHistory (TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount, ServiceDescription, ServiceDate, CustomerName, CustomerPhone, CycleBrand, CycleModel, CompletedByName)
                VALUES (@T, @Cyc, @Cust, @A, @A, @S, 500.00, 'Tune up', @CompAt, 'Customer A', @Ph, 'Trek', 'Marlin', 'P14 Admin');
                """, new { T = ticketCompletedA, Cyc = cycleA, Cust = custA, A = adminId, S = completedStatus, Ph = phoneA, CompAt = completedAt });
        }

        // 1. Generic response for non-existent phone (no account leak)
        var unknownReq = await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = "+919000000001" });
        Assert.Equal(HttpStatusCode.OK, unknownReq.StatusCode);

        // 2. Request & verify OTP for Customer A; resend cooldown enforced
        var otpReqA = await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = phoneA });
        Assert.Equal(HttpStatusCode.OK, otpReqA.StatusCode);
        Assert.True(fakeSender.LastOtpByPhone.TryGetValue(phoneA, out var codeA));

        var cooldownResp = await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = phoneA });
        Assert.Equal(HttpStatusCode.TooManyRequests, cooldownResp.StatusCode);

        // Wrong OTP fails, correct OTP succeeds, replay fails
        var wrongVerify = await client.PostAsJsonAsync("/api/client/auth/verify-otp", new { phone = phoneA, otp = "000000" });
        Assert.Equal(HttpStatusCode.Unauthorized, wrongVerify.StatusCode);

        var okVerify = await client.PostAsJsonAsync("/api/client/auth/verify-otp", new { phone = phoneA, otp = codeA });
        Assert.Equal(HttpStatusCode.OK, okVerify.StatusCode);
        var custAuth = await okVerify.Content.ReadFromJsonAsync<VerifyPayload>();
        var tokenA = custAuth!.AccessToken;

        var replayVerify = await client.PostAsJsonAsync("/api/client/auth/verify-otp", new { phone = phoneA, otp = codeA });
        Assert.Equal(HttpStatusCode.Unauthorized, replayVerify.StatusCode);

        // 3. Staff vs Customer token isolation
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/accounts/dashboard", tokenA))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/invoices", tokenA))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/suppliers", tokenA))).StatusCode);

        // Admin creates & issues invoice for Customer A (Draft hidden, Issued visible + PDF)
        var admEmail = await GetUserEmailAsync(portalFactory, adminId);
        var admLogin = await (await client.PostAsJsonAsync("/api/auth/login", new { login = admEmail, password = "ValidPass123!" }))
            .Content.ReadFromJsonAsync<AdminLoginPayload>();
        var admToken = admLogin!.AccessToken;

        // Staff token rejected on customer portal
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/client/dashboard", admToken))).StatusCode);

        var invDraft = await (await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/invoices", admToken, new
        {
            ticketId = ticketCompletedA,
            taxMode = "Exclusive",
            items = new[] { new { itemType = "Service", description = "Tune up", quantity = 1, unitPrice = 500m, discountAmount = 0m, gstRate = 18m } }
        }))).Content.ReadFromJsonAsync<CreateInvoiceEndpoint.Response>();

        // Draft invoice not visible to customer
        var listWhileDraft = await (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/client/invoices", tokenA))).Content.ReadAsStringAsync();
        Assert.DoesNotContain(invDraft!.InvoiceNumber, listWhileDraft);

        await client.SendAsync(AuthRequest(HttpMethod.Post, $"/api/invoices/{invDraft.Id}/issue", admToken, new { }));

        // Issued invoice visible & PDF downloadable; zero cost/journal fields in JSON
        var listIssued = await (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/client/invoices", tokenA))).Content.ReadAsStringAsync();
        Assert.DoesNotContain("unitCostSnapshot", listIssued);
        Assert.DoesNotContain("journalEntryId", listIssued);

        var pdfResp = await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/client/invoices/{invDraft.Id}/pdf", tokenA));
        Assert.Equal(HttpStatusCode.OK, pdfResp.StatusCode);
        Assert.StartsWith("%PDF-1.4", Encoding.ASCII.GetString(await pdfResp.Content.ReadAsByteArrayAsync()));

        // 4. Cross-customer IDOR returns 404
        Assert.Equal(HttpStatusCode.NotFound, (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/client/bicycles/{cycleB}", tokenA))).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.SendAsync(AuthRequest(HttpMethod.Get, $"/api/client/services/{ticketOpenB}", tokenA))).StatusCode);

        // 5. Appointments & Feedback (unique slot & key per run prevents repeat-run collision)
        var tomorrow = DateOnly.FromDateTime(DateTime.UtcNow.AddDays(Random.Shared.Next(10, 1800)));
        var uniqueSlotTime = $"{Random.Shared.Next(8, 19):D2}:{Random.Shared.Next(0, 60):D2}:00";
        var apptResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/client/appointments", tokenA, new
        {
            serviceCenterId = centerId,
            cycleId = cycleA,
            appointmentDate = tomorrow.ToString("yyyy-MM-dd"),
            appointmentTime = uniqueSlotTime,
            serviceDetails = "Wheel truing",
            idempotencyKey = $"appt-{Guid.NewGuid():N}"
        }));
        Assert.Equal(HttpStatusCode.Created, apptResp.StatusCode);

        // Slot collision rejected (409)
        var apptCollision = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/client/appointments", tokenA, new
        {
            serviceCenterId = centerId,
            cycleId = cycleA,
            appointmentDate = tomorrow.ToString("yyyy-MM-dd"),
            appointmentTime = uniqueSlotTime,
            serviceDetails = "Another request"
        }));
        Assert.Equal(HttpStatusCode.Conflict, apptCollision.StatusCode);

        // Feedback on owned completed ticket -> 201, duplicate -> 409
        var fbResp = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/client/feedback", tokenA, new
        {
            ticketId = ticketCompletedA,
            overallRating = 5,
            comments = "Great service!"
        }));
        Assert.Equal(HttpStatusCode.Created, fbResp.StatusCode);
        var fbDup = await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/client/feedback", tokenA, new
        {
            ticketId = ticketCompletedA,
            overallRating = 4
        }));
        Assert.Equal(HttpStatusCode.Conflict, fbDup.StatusCode);

        // 6. Customer logout revokes TokenVersion
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(AuthRequest(HttpMethod.Post, "/api/client/auth/logout", tokenA))).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.SendAsync(AuthRequest(HttpMethod.Get, "/api/client/dashboard", tokenA))).StatusCode);
    }

    private static async Task<string> GetUserEmailAsync(Microsoft.AspNetCore.Mvc.Testing.WebApplicationFactory<Program> factory, Guid userId)
    {
        using var scope = factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        return await conn.QuerySingleAsync<string>("SELECT Email FROM Users WHERE Id = @Id;", new { Id = userId });
    }
}
