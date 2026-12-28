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
public class Launch07SummaryAndEdgeTests
{
    private const string TestJwtSecret = "Launch07_SummaryAndEdges_JwtSecret_32B!!!";

    private sealed class NoOpEmailService : IEmailService
    {
        public Task SendEmailAsync(string toEmail, string subject, string htmlBody, string? plainTextBody = null, CancellationToken cancellationToken = default) => Task.CompletedTask;
        public Task SendPasswordResetEmailAsync(string toEmail, string firstName, string resetUrl, int expirationMinutes, CancellationToken cancellationToken = default) => Task.CompletedTask;
    }

    private sealed class FixedTimeProvider(DateTimeOffset utcNow) : TimeProvider
    {
        public override DateTimeOffset GetUtcNow() => utcNow;
    }

    private static WebApplicationFactory<Program> CreateFactory(DateTimeOffset fixedUtc)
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
                services.RemoveAll<TimeProvider>();
                services.AddSingleton<TimeProvider>(new FixedTimeProvider(fixedUtc));
            });
        });
    }

    private static HttpRequestMessage MakeReq(HttpMethod method, string url, string? token = null, object? body = null, string? key = null)
    {
        var req = new HttpRequestMessage(method, url);
        if (token is not null) req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        if (key is not null) req.Headers.Add("Idempotency-Key", key);
        if (body is not null) req.Content = JsonContent.Create(body);
        return req;
    }

    [Fact]
    public async Task SummaryAndEffectiveStatusFilter_AreMutuallyExclusive_AndPreserveLegacyStatusParam()
    {
        var fixedUtc = new DateTimeOffset(2027, 3, 1, 3, 30, 0, TimeSpan.Zero); // 09:00 IST
        await using var factory = CreateFactory(fixedUtc);
        using var client = factory.CreateClient();

        await using var conn = new NpgsqlConnection(TestEnvironmentHelper.LoadTestConnectionString());
        await conn.OpenAsync();

        var mainCenter = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'MAIN';");
        var otherCenter = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'TEST_SECONDARY';");
        var adminRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Admin';");
        var mgrRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Manager';");
        var techRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Technician';");
        var jwt = factory.Services.GetRequiredService<IServiceScopeFactory>().CreateScope().ServiceProvider.GetRequiredService<IJwtService>();

        async Task<(string Token, Guid UserId)> NewStaffAsync(Guid roleId, Guid centerId, string roleName)
        {
            var uid = Guid.NewGuid();
            await conn.ExecuteAsync("""
                INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
                VALUES (@Id, 'L07', @Role, @Email, @Phone, '!LOCKED!', 'Staff', TRUE, 1);
                INSERT INTO public.UserRoles (UserId, RoleId) VALUES (@Id, @RoleId);
                INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@Id, @CenterId, TRUE);
                """, new { Id = uid, Role = roleName, Email = $"l07.{uid:N}@example.com", Phone = $"+9196{Random.Shared.Next(10000000, 99999999)}", RoleId = roleId, CenterId = centerId });
            return (jwt.GenerateToken(uid, $"l07.{uid:N}@example.com", $"L07 {roleName}", [roleName], 1), uid);
        }

        var (adminToken, adminId) = await NewStaffAsync(adminRole, mainCenter, "Admin");
        var (mgrOtherToken, _) = await NewStaffAsync(mgrRole, otherCenter, "Manager");
        var (techToken, techId) = await NewStaffAsync(techRole, mainCenter, "Technician");

        // Auth checks on /summary
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.SendAsync(MakeReq(HttpMethod.Get, "/api/service-bookings/summary"))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.SendAsync(MakeReq(HttpMethod.Get, "/api/service-bookings/summary", techToken))).StatusCode);

        // Create 5 distinct scoped bookings using unique search marker
        var marker = $"L07M{Random.Shared.Next(100000, 999999)}";
        async Task<Guid> SeedBookingAsync(string suffix)
        {
            var resp = await client.SendAsync(MakeReq(HttpMethod.Post, "/api/service-bookings", key: $"l07-{suffix}-{Guid.NewGuid():N}", body: new
            {
                name = $"{marker} {suffix}", phoneNumber = "9840123456", bicycleType = "Road Bike",
                servicePackageCode = "srv-01", preferredDate = "2027-03-10", preferredTime = "10:00"
            }));
            Assert.Equal(HttpStatusCode.Created, resp.StatusCode);
            var bRef = (await resp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("bookingReference").GetString()!;
            return await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceBookingRequests WHERE BookingReference = @Ref;", new { Ref = bRef });
        }

        var idPending = await SeedBookingAsync("pend");
        var idConfirmed = await SeedBookingAsync("conf");
        var idInProg = await SeedBookingAsync("prog");
        var idCompleted = await SeedBookingAsync("comp");
        var idCancelled = await SeedBookingAsync("canc");

        // Confirm 3 bookings; cancel 1
        foreach (var bid in new[] { idConfirmed, idInProg, idCompleted })
        {
            Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(MakeReq(HttpMethod.Patch, $"/api/service-bookings/{bid}/status", adminToken, new { status = "Confirmed", expectedRowVersion = 1 }))).StatusCode);
        }
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(MakeReq(HttpMethod.Patch, $"/api/service-bookings/{idCancelled}/status", adminToken, new { status = "Cancelled", expectedRowVersion = 1, reason = "L07 test cancel" }))).StatusCode);

        // Seed 2 linked tickets (In Progress & Completed)
        var inProgStatus = Guid.Parse("5e865e00-dd28-4d64-b535-981fe310e0cf");
        var compStatus = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Statuses WHERE Name = 'Completed' LIMIT 1;");
        var prioId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Priorities LIMIT 1;");
        var custId = Guid.NewGuid();
        var cyc1 = Guid.NewGuid();
        var cyc2 = Guid.NewGuid();
        var tktProg = Guid.NewGuid();
        var tktComp = Guid.NewGuid();
        var phone = $"+9197{Random.Shared.Next(10000000, 99999999)}";
        await conn.ExecuteAsync("""
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive) VALUES (@CustId, 'L07 Rider', @Phone, TRUE);
            INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, SerialNumber, IsActive) VALUES (@C1, @CustId, 'Trek', 'FX', @S1, TRUE);
            INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, SerialNumber, IsActive) VALUES (@C2, @CustId, 'Giant', 'Escape', @S2, TRUE);
            INSERT INTO public.Tickets (Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, ContactPhone, Description, CreatedBy, IsLocked)
            VALUES (@T1, @N1, @CenterId, @CustId, @C1, @StProg, @Prio, @Phone, 'Active ticket', @AdminId, FALSE);
            INSERT INTO public.Tickets (Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, Description, CreatedBy, CompletedAt, CompletedBy, FinalAmount, IsLocked)
            VALUES (@T2, @N2, @CenterId, @CustId, @C2, @StComp, @Prio, @TechId, @Phone, 'Done ticket', @AdminId, NOW(), @AdminId, 500.00, TRUE);
            """, new
        {
            CustId = custId, Phone = phone, C1 = cyc1, C2 = cyc2,
            S1 = $"L07-{Guid.NewGuid():N}"[..16], S2 = $"L07-{Guid.NewGuid():N}"[..16],
            T1 = tktProg, T2 = tktComp, N1 = $"TKT-{Random.Shared.Next(100000, 999999)}", N2 = $"TKT-{Random.Shared.Next(100000, 999999)}",
            CenterId = mainCenter, StProg = inProgStatus, StComp = compStatus, Prio = prioId, AdminId = adminId, TechId = techId
        });

        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(MakeReq(HttpMethod.Post, $"/api/service-bookings/{idInProg}/link", adminToken, new { expectedRowVersion = 2, customerId = custId, cycleId = cyc1, ticketId = tktProg }))).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(MakeReq(HttpMethod.Post, $"/api/service-bookings/{idCompleted}/link", adminToken, new { expectedRowVersion = 2, customerId = custId, cycleId = cyc2, ticketId = tktComp }))).StatusCode);

        // 1. Verify /summary exact mutually exclusive counts for our marker
        var sumResp = await client.SendAsync(MakeReq(HttpMethod.Get, $"/api/service-bookings/summary?search={marker}", adminToken));
        Assert.Equal(HttpStatusCode.OK, sumResp.StatusCode);
        var sum = await sumResp.Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(5, sum.GetProperty("total").GetInt32());
        Assert.Equal(1, sum.GetProperty("pending").GetInt32());
        Assert.Equal(1, sum.GetProperty("confirmed").GetInt32());
        Assert.Equal(1, sum.GetProperty("inProgress").GetInt32());
        Assert.Equal(1, sum.GetProperty("completed").GetInt32());
        Assert.Equal(1, sum.GetProperty("cancelled").GetInt32());

        // Cross-center manager sees all zeros
        var otherSum = await (await client.SendAsync(MakeReq(HttpMethod.Get, $"/api/service-bookings/summary?search={marker}", mgrOtherToken))).Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(0, otherSum.GetProperty("total").GetInt32());

        // 2. Verify effectiveStatus global filtering vs legacy stored status=Confirmed
        var effInProg = await (await client.SendAsync(MakeReq(HttpMethod.Get, $"/api/service-bookings?search={marker}&effectiveStatus=In%20Progress", adminToken))).Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(1, effInProg.GetProperty("totalCount").GetInt32());
        Assert.Equal(idInProg, effInProg.GetProperty("items")[0].GetProperty("id").GetGuid());

        var effComp = await (await client.SendAsync(MakeReq(HttpMethod.Get, $"/api/service-bookings?search={marker}&effectiveStatus=Completed", adminToken))).Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(1, effComp.GetProperty("totalCount").GetInt32());
        Assert.Equal(idCompleted, effComp.GetProperty("items")[0].GetProperty("id").GetGuid());

        var legacyConf = await (await client.SendAsync(MakeReq(HttpMethod.Get, $"/api/service-bookings?search={marker}&status=Confirmed", adminToken))).Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(3, legacyConf.GetProperty("totalCount").GetInt32()); // Unchanged legacy stored semantics!

        // 3. Invalid & ambiguous filter params -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await client.SendAsync(MakeReq(HttpMethod.Get, "/api/service-bookings?effectiveStatus=Bogus", adminToken))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await client.SendAsync(MakeReq(HttpMethod.Get, "/api/service-bookings?status=Confirmed&effectiveStatus=Completed", adminToken))).StatusCode);
    }

    [Fact]
    public async Task DailyReferenceCounter_StopsSafelyAt9999_AllowsReplay_AndRollsOverNextIstDay()
    {
        await using var conn = new NpgsqlConnection(TestEnvironmentHelper.LoadTestConnectionString());
        await conn.OpenAsync();

        // Pick a fresh unused pair of consecutive IST dates so repeated runs on the same DB never collide.
        var maxDate = await conn.QuerySingleAsync<DateOnly>(
            "SELECT COALESCE(MAX(CounterDate), DATE '2027-04-30') FROM public.ServiceBookingDailyCounters WHERE CounterDate >= DATE '2027-05-01';");
        var day1Date = maxDate.AddDays(2);
        var day2Date = day1Date.AddDays(1);
        var day1Str = day1Date.ToString("yyyy-MM-dd");
        var day2Str = day2Date.ToString("yyyy-MM-dd");
        var day1Compact = day1Date.ToString("yyyyMMdd");
        var day2Compact = day2Date.ToString("yyyyMMdd");

        var day1Utc = new DateTimeOffset(day1Date.Year, day1Date.Month, day1Date.Day, 3, 30, 0, TimeSpan.Zero); // 09:00 IST
        var day2Utc = new DateTimeOffset(day2Date.Year, day2Date.Month, day2Date.Day, 3, 30, 0, TimeSpan.Zero); // 09:00 IST

        await conn.ExecuteAsync("""
            INSERT INTO public.ServiceBookingDailyCounters (CounterDate, LastNumber, UpdatedAt)
            VALUES (@Day1, 9998, NOW())
            ON CONFLICT (CounterDate) DO UPDATE SET LastNumber = 9998, UpdatedAt = NOW();
            """, new { Day1 = day1Date });

        await using (var factory1 = CreateFactory(day1Utc))
        {
            using var client1 = factory1.CreateClient();
            var lastKey = $"l07-9999-{Guid.NewGuid():N}";
            var prefDate = day1Date.AddDays(10).ToString("yyyy-MM-dd");
            var payload = new
            {
                name = "Last Slot Rider", phoneNumber = "9840123456", bicycleType = "Road Bike",
                servicePackageCode = "srv-01", preferredDate = prefDate, preferredTime = "10:00"
            };

            // 9999 succeeds
            var ok9999 = await client1.SendAsync(MakeReq(HttpMethod.Post, "/api/service-bookings", body: payload, key: lastKey));
            Assert.Equal(HttpStatusCode.Created, ok9999.StatusCode);
            Assert.Equal($"FWF-{day1Compact}-9999", (await ok9999.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("bookingReference").GetString());

            // 10000 rejected safely (503), no wrap, no partial row
            var overflow = await client1.SendAsync(MakeReq(HttpMethod.Post, "/api/service-bookings", body: new
            {
                name = "Overflow Rider", phoneNumber = "9840123456", bicycleType = "Road Bike",
                servicePackageCode = "srv-01", preferredDate = prefDate, preferredTime = "11:00"
            }, key: $"l07-over-{Guid.NewGuid():N}"));
            Assert.Equal(HttpStatusCode.ServiceUnavailable, overflow.StatusCode);

            // Replay of 9999 STILL returns 200 original receipt even at exhausted counter
            var replay = await client1.SendAsync(MakeReq(HttpMethod.Post, "/api/service-bookings", body: payload, key: lastKey));
            Assert.Equal(HttpStatusCode.OK, replay.StatusCode);
            Assert.Equal($"FWF-{day1Compact}-9999", (await replay.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("bookingReference").GetString());
        }

        // Next IST day rolls over cleanly to 0001
        await using (var factory2 = CreateFactory(day2Utc))
        {
            using var client2 = factory2.CreateClient();
            var prefDate = day2Date.AddDays(10).ToString("yyyy-MM-dd");
            var nextDay = await client2.SendAsync(MakeReq(HttpMethod.Post, "/api/service-bookings", body: new
            {
                name = "Next Day Rider", phoneNumber = "9840123456", bicycleType = "Road Bike",
                servicePackageCode = "srv-01", preferredDate = prefDate, preferredTime = "10:00"
            }, key: $"l07-d2-{Guid.NewGuid():N}"));
            Assert.Equal(HttpStatusCode.Created, nextDay.StatusCode);
            Assert.Equal($"FWF-{day2Compact}-0001", (await nextDay.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("bookingReference").GetString());
        }
    }
}
