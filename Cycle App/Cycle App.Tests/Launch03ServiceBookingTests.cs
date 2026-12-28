using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using CycleMaintenance.Features.ServiceBookings;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Email;
using Dapper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Npgsql;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Launch03ServiceBookingTests
{
    private const string TestJwtSecret = "Launch03_ServiceBookings_JwtSecret_Min32Bytes!";

    private sealed class NoOpEmailService : IEmailService
    {
        public Task SendEmailAsync(string toEmail, string subject, string htmlBody, string? plainTextBody = null, CancellationToken cancellationToken = default) => Task.CompletedTask;
        public Task SendPasswordResetEmailAsync(string toEmail, string firstName, string resetUrl, int expirationMinutes, CancellationToken cancellationToken = default) => Task.CompletedTask;
    }

    private sealed class FixedTimeProvider(DateTimeOffset utcNow) : TimeProvider
    {
        public override DateTimeOffset GetUtcNow() => utcNow;
    }

    private static WebApplicationFactory<Program> CreateFactory(DateTimeOffset? fixedUtc = null)
    {
        return new WebApplicationFactory<Program>().WithWebHostBuilder(builder =>
        {
            var testCs = TestEnvironmentHelper.LoadTestConnectionString();
            var settings = new Dictionary<string, string?>
            {
                ["ConnectionStrings:DefaultConnection"] = testCs,
                ["Jwt:Secret"] = TestJwtSecret,
                ["Jwt:Issuer"] = "CycleMaintenance",
                ["Jwt:Audience"] = "CycleMaintenanceClient",
                ["Jwt:ExpirationMinutes"] = "60",
                ["Frontend:BaseUrl"] = "http://localhost:4200",
                ["WhatsApp:Enabled"] = "false",
                ["WhatsApp:Mode"] = "Disabled",
            };
            builder.UseEnvironment("Testing");
            foreach (var kv in settings) builder.UseSetting(kv.Key, kv.Value);
            builder.ConfigureAppConfiguration((_, cfg) => cfg.AddInMemoryCollection(settings));
            builder.ConfigureServices(services =>
            {
                services.RemoveAll<IEmailService>();
                services.AddScoped<IEmailService, NoOpEmailService>();
                if (fixedUtc.HasValue)
                {
                    services.RemoveAll<TimeProvider>();
                    services.AddSingleton<TimeProvider>(new FixedTimeProvider(fixedUtc.Value));
                }
            });
        });
    }

    private static HttpRequestMessage MakeRequest(HttpMethod method, string url, string? token = null, object? body = null, string? idempKey = null)
    {
        var req = new HttpRequestMessage(method, url);
        if (token is not null) req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        if (idempKey is not null) req.Headers.Add("Idempotency-Key", idempKey);
        if (body is not null) req.Content = JsonContent.Create(body);
        return req;
    }

    [Fact]
    public void Catalog_ContainsAll17PackagesAnd7BikeTypes_AndEnforcesValidation()
    {
        Assert.Equal(17, ServiceBookingCatalog.Packages.Count);
        Assert.Equal(7, ServiceBookingCatalog.BicycleTypes.Count);
        Assert.True(ServiceBookingCatalog.TryResolvePackage("SRV-04", out var code, out var name));
        Assert.Equal("srv-04", code);
        Assert.Equal("Hydraulic & Mechanical Brake Service", name);
        Assert.False(ServiceBookingCatalog.TryResolvePackage("srv-99", out _, out _));
        Assert.False(ServiceBookingCatalog.TryResolveBicycleType("Hoverboard", out _));
        Assert.True(ServiceBookingCatalog.TryParseLocalDate("2027-01-03", out _));
        Assert.False(ServiceBookingCatalog.TryParseLocalDate("2027-02-29", out _));
        Assert.True(ServiceBookingCatalog.TryParseLocalTime("10:30", out _));
        Assert.False(ServiceBookingCatalog.TryParseLocalTime("25:00", out _));
    }

    [Fact]
    public async Task EndToEnd_PublicCreate_Idempotency_Concurrency_Auth_Status_And_Linking()
    {
        // Fixed clock: 2027-01-01 09:00 IST (03:30 UTC)
        var fixedUtc = new DateTimeOffset(2027, 1, 1, 3, 30, 0, TimeSpan.Zero);
        await using var factory = CreateFactory(fixedUtc);
        using var client = factory.CreateClient();

        await using var conn = new NpgsqlConnection(TestEnvironmentHelper.LoadTestConnectionString());
        await conn.OpenAsync();

        var mainCenter = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'MAIN';");
        var secondaryCenter = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'TEST_SECONDARY';");
        var adminRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Admin';");
        var mgrRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Manager';");
        var techRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Technician';");

        var jwt = factory.Services.GetRequiredService<IServiceScopeFactory>().CreateScope().ServiceProvider.GetRequiredService<IJwtService>();

        async Task<(string Token, Guid UserId)> CreateStaffTokenAsync(Guid roleId, Guid centerId, string roleName)
        {
            var uid = Guid.NewGuid();
            await conn.ExecuteAsync("""
                INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
                VALUES (@Id, 'L03', @Role, @Email, @Phone, '!LOCKED!', 'Staff', TRUE, 1);
                INSERT INTO public.UserRoles (UserId, RoleId) VALUES (@Id, @RoleId);
                INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@Id, @CenterId, TRUE);
                """, new { Id = uid, Role = roleName, Email = $"l03.{uid:N}@example.com", Phone = $"+9191{Random.Shared.Next(10000000, 99999999)}", RoleId = roleId, CenterId = centerId });
            return (jwt.GenerateToken(uid, $"l03.{uid:N}@example.com", $"L03 {roleName}", [roleName], 1), uid);
        }

        var (adminToken, adminUserId) = await CreateStaffTokenAsync(adminRole, mainCenter, "Admin");
        var (mgrMainToken, _) = await CreateStaffTokenAsync(mgrRole, mainCenter, "Manager");
        var (mgrOtherToken, _) = await CreateStaffTokenAsync(mgrRole, secondaryCenter, "Manager");
        var (techToken, _) = await CreateStaffTokenAsync(techRole, mainCenter, "Technician");
        var realCustId = Guid.NewGuid();
        await conn.ExecuteAsync("""
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive, TokenVersion)
            VALUES (@Id, 'L03 Auth Customer', @Phone, TRUE, 1);
            """, new { Id = realCustId, Phone = $"+9193{Random.Shared.Next(10000000, 99999999)}" });
        var custToken = jwt.GenerateCustomerToken(realCustId, "L03 Auth Customer", 1);

        // 1. Missing Idempotency-Key -> 400
        var noKey = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", body: new
        {
            name = "Guest Rider", phoneNumber = "9876543210", bicycleType = "Road Bike",
            servicePackageCode = "srv-04", preferredDate = "2027-01-03", preferredTime = "10:30"
        }));
        Assert.Equal(HttpStatusCode.BadRequest, noKey.StatusCode);

        // 2. Past date/time (IST 2027-01-01 08:59 < 09:00) -> 400
        var past = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", idempKey: $"l03-past-{Guid.NewGuid():N}", body: new
        {
            name = "Guest Rider", phoneNumber = "9876543210", bicycleType = "Road Bike",
            servicePackageCode = "srv-04", preferredDate = "2027-01-01", preferredTime = "08:59"
        }));
        Assert.Equal(HttpStatusCode.BadRequest, past.StatusCode);

        // 3. Valid public submission (optional fields omitted) -> 201 + safe receipt
        var key1 = $"l03-key1-{Guid.NewGuid():N}";
        var customersBefore = await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.CustomerProfiles;");
        var payload1 = new
        {
            name = "Arun Guest", phoneNumber = "9876543210", bicycleType = "Mountain Bike (MTB)",
            servicePackageCode = "srv-04", preferredDate = "2027-01-01", preferredTime = "09:01",
            issueNotes = "Rear brake lever feels soft"
        };
        var createResp = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", idempKey: key1, body: payload1));
        Assert.Equal(HttpStatusCode.Created, createResp.StatusCode);
        var createJson = await createResp.Content.ReadFromJsonAsync<JsonElement>();
        var bookingRef = createJson.GetProperty("bookingReference").GetString()!;
        Assert.Matches(@"^FWF-20270101-\d{4}$", bookingRef);
        Assert.Equal("Pending", createJson.GetProperty("status").GetString());
        Assert.DoesNotContain("9876543210", createJson.GetRawText()); // No PII in public receipt
        Assert.Equal(customersBefore, await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.CustomerProfiles;")); // Zero auto-created customers!

        // 4. Idempotent replay (same key, same payload) -> 200 same ref; conflicting payload -> 409
        var replay = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", idempKey: key1, body: payload1));
        Assert.Equal(HttpStatusCode.OK, replay.StatusCode);
        Assert.Equal(bookingRef, (await replay.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("bookingReference").GetString());

        var conflict = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", idempKey: key1, body: new
        {
            name = "Different Person", phoneNumber = "9876543210", bicycleType = "Mountain Bike (MTB)",
            servicePackageCode = "srv-04", preferredDate = "2027-01-01", preferredTime = "09:01"
        }));
        Assert.Equal(HttpStatusCode.Conflict, conflict.StatusCode);

        // 5. Concurrent distinct submissions get unique FWF-20270101-XXXX references
        var tasks = Enumerable.Range(0, 4).Select(i => client.SendAsync(MakeRequest(
            HttpMethod.Post, "/api/service-bookings", idempKey: $"l03-conc-{i}-{Guid.NewGuid():N}",
            body: new
            {
                name = $"Concurrent Rider {i}", phoneNumber = "9876543210", bicycleType = "Road Bike",
                servicePackageCode = "srv-01", preferredDate = "2027-01-05", preferredTime = "11:00"
            }))).ToArray();
        var concResps = await Task.WhenAll(tasks);
        var refs = new HashSet<string>();
        foreach (var r in concResps)
        {
            Assert.Equal(HttpStatusCode.Created, r.StatusCode);
            refs.Add((await r.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("bookingReference").GetString()!);
        }
        Assert.Equal(4, refs.Count);

        // 6. Auth & Role Checks
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.SendAsync(MakeRequest(HttpMethod.Get, "/api/service-bookings"))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(MakeRequest(HttpMethod.Get, "/api/service-bookings", techToken))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(MakeRequest(HttpMethod.Get, "/api/service-bookings", custToken))).StatusCode);

        // Admin & MAIN Manager can list; OTHER center Manager sees 0 items
        var listResp = await client.SendAsync(MakeRequest(HttpMethod.Get, $"/api/service-bookings?search={bookingRef}", mgrMainToken));
        Assert.Equal(HttpStatusCode.OK, listResp.StatusCode);
        var listJson = await listResp.Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(1, listJson.GetProperty("totalCount").GetInt32());
        var bookingId = listJson.GetProperty("items")[0].GetProperty("id").GetGuid();

        var otherList = await client.SendAsync(MakeRequest(HttpMethod.Get, $"/api/service-bookings?search={bookingRef}", mgrOtherToken));
        Assert.Equal(0, (await otherList.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("totalCount").GetInt32());
        Assert.Equal(HttpStatusCode.NotFound, (await client.SendAsync(MakeRequest(HttpMethod.Get, $"/api/service-bookings/{bookingId}", mgrOtherToken))).StatusCode);

        // 7. Manual Confirmation + Stale Concurrency + Mandatory Cancel Reason
        var blankCancel = await client.SendAsync(MakeRequest(HttpMethod.Patch, $"/api/service-bookings/{bookingId}/status", adminToken, new
        {
            status = "Cancelled", expectedRowVersion = 1, reason = "   "
        }));
        Assert.Equal(HttpStatusCode.BadRequest, blankCancel.StatusCode);

        var badDirectProgress = await client.SendAsync(MakeRequest(HttpMethod.Patch, $"/api/service-bookings/{bookingId}/status", adminToken, new
        {
            status = "In Progress", expectedRowVersion = 1
        }));
        Assert.Equal(HttpStatusCode.BadRequest, badDirectProgress.StatusCode);

        var confirm = await client.SendAsync(MakeRequest(HttpMethod.Patch, $"/api/service-bookings/{bookingId}/status", mgrMainToken, new
        {
            status = "Confirmed", expectedRowVersion = 1, confirmedDate = "2027-01-02", confirmedTime = "14:00"
        }));
        Assert.Equal(HttpStatusCode.OK, confirm.StatusCode);

        // Stale rowVersion -> 409
        var stale = await client.SendAsync(MakeRequest(HttpMethod.Patch, $"/api/service-bookings/{bookingId}/status", adminToken, new
        {
            status = "Cancelled", expectedRowVersion = 1, reason = "Late cancel"
        }));
        Assert.Equal(HttpStatusCode.Conflict, stale.StatusCode);

        // 8. Link verified existing Customer/Cycle/Ticket -> derives effective status 'In Progress'
        var custId = Guid.NewGuid();
        var cycleId = Guid.NewGuid();
        var ticketId = Guid.NewGuid();
        var inProgStatusId = Guid.Parse("5e865e00-dd28-4d64-b535-981fe310e0cf");
        var medPriorityId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Priorities LIMIT 1;");
        var custPhone = $"+9192{Random.Shared.Next(10000000, 99999999)}";
        await conn.ExecuteAsync("""
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive) VALUES (@CustId, 'Verified Rider', @Phone, TRUE);
            INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, SerialNumber, IsActive) VALUES (@CycleId, @CustId, 'Trek', 'Marlin', @Sn, TRUE);
            INSERT INTO public.Tickets (Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, ContactPhone, Description, CreatedBy, IsLocked)
            VALUES (@TicketId, @TktNo, @CenterId, @CustId, @CycleId, @StatusId, @PriorityId, @Phone, 'Brake check', @CreatedBy, FALSE);
            """, new
        {
            CustId = custId, Phone = custPhone,
            CycleId = cycleId, Sn = $"L03-SN-{Guid.NewGuid():N}"[..20],
            TicketId = ticketId, TktNo = $"TKT-L03-{Random.Shared.Next(100000, 999999)}",
            CenterId = mainCenter, StatusId = inProgStatusId, PriorityId = medPriorityId,
            CreatedBy = adminUserId
        });

        var linkResp = await client.SendAsync(MakeRequest(HttpMethod.Post, $"/api/service-bookings/{bookingId}/link", mgrMainToken, new
        {
            expectedRowVersion = 2, customerId = custId, cycleId, ticketId
        }));
        Assert.Equal(HttpStatusCode.OK, linkResp.StatusCode);

        // Detail reflects derived EffectiveStatus == In Progress
        var detail = await (await client.SendAsync(MakeRequest(HttpMethod.Get, $"/api/service-bookings/{bookingId}", adminToken))).Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal("Confirmed", detail.GetProperty("status").GetString());
        Assert.Equal("In Progress", detail.GetProperty("effectiveStatus").GetString());
        Assert.True(detail.GetProperty("history").GetArrayLength() >= 4);

        // Cancelling booking with active linked ticket -> 409
        var cancelBlocked = await client.SendAsync(MakeRequest(HttpMethod.Patch, $"/api/service-bookings/{bookingId}/status", adminToken, new
        {
            status = "Cancelled", expectedRowVersion = 3, reason = "Customer changed mind"
        }));
        Assert.Equal(HttpStatusCode.Conflict, cancelBlocked.StatusCode);
    }
}
