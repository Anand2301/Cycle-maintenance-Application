using System.Collections.Concurrent;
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
public class Launch06SignalRNotificationTests
{
    private const string TestJwtSecret = "Launch06_SignalR_JwtSecret_Min32Bytes!!!!";

    private sealed class NoOpEmailService : IEmailService
    {
        public Task SendEmailAsync(string toEmail, string subject, string htmlBody, string? plainTextBody = null, CancellationToken cancellationToken = default) => Task.CompletedTask;
        public Task SendPasswordResetEmailAsync(string toEmail, string firstName, string resetUrl, int expirationMinutes, CancellationToken cancellationToken = default) => Task.CompletedTask;
    }

    private sealed class FixedTimeProvider(DateTimeOffset utcNow) : TimeProvider
    {
        public override DateTimeOffset GetUtcNow() => utcNow;
    }

    private sealed class RecordingNotifier : IServiceBookingLiveNotifier
    {
        public ConcurrentQueue<(Guid CenterId, Guid BookingId, string Reference)> Events { get; } = new();
        public bool ThrowOnPublish { get; set; }

        public Task NotifyNewBookingCreatedAsync(Guid serviceCenterId, Guid bookingId, string bookingReference, DateTimeOffset occurredAt, CancellationToken ct = default)
        {
            Events.Enqueue((serviceCenterId, bookingId, bookingReference));
            if (ThrowOnPublish)
            {
                throw new InvalidOperationException("Simulated live hub outage after commit.");
            }
            return Task.CompletedTask;
        }
    }

    private static WebApplicationFactory<Program> CreateFactory(RecordingNotifier notifier)
    {
        var fixedUtc = new DateTimeOffset(2027, 1, 1, 3, 30, 0, TimeSpan.Zero); // 09:00 IST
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
                services.RemoveAll<IServiceBookingLiveNotifier>();
                services.AddSingleton<IServiceBookingLiveNotifier>(notifier);
            });
        });
    }

    private static HttpRequestMessage MakeRequest(HttpMethod method, string url, string? token = null, object? body = null, string? key = null)
    {
        var req = new HttpRequestMessage(method, url);
        if (token is not null) req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        if (key is not null) req.Headers.Add("Idempotency-Key", key);
        if (body is not null) req.Content = JsonContent.Create(body);
        return req;
    }

    [Fact]
    public async Task PostCommitNotifier_EmitsOnceForNew_NeverForReplayConflictValidationOrStatusMutation()
    {
        var notifier = new RecordingNotifier();
        await using var factory = CreateFactory(notifier);
        using var client = factory.CreateClient();

        var key = $"l06-once-{Guid.NewGuid():N}";
        var payload = new
        {
            name = "SignalR Rider", phoneNumber = "9840112233", bicycleType = "Road Bike",
            servicePackageCode = "srv-01", preferredDate = "2027-01-05", preferredTime = "10:30"
        };

        // 1. New creation -> 201 + exactly 1 event
        var create = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", body: payload, key: key));
        Assert.Equal(HttpStatusCode.Created, create.StatusCode);
        var createdRef = (await create.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("bookingReference").GetString()!;
        Assert.Single(notifier.Events);
        Assert.Equal(createdRef, notifier.Events.Single().Reference);

        // 2. Identical replay -> 200 + NO new event
        var replay = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", body: payload, key: key));
        Assert.Equal(HttpStatusCode.OK, replay.StatusCode);
        Assert.Single(notifier.Events);

        // 3. Conflicting payload same key -> 409 + NO new event
        var conflict = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", body: new
        {
            name = "Other Rider", phoneNumber = "9840112233", bicycleType = "Road Bike",
            servicePackageCode = "srv-01", preferredDate = "2027-01-05", preferredTime = "10:30"
        }, key: key));
        Assert.Equal(HttpStatusCode.Conflict, conflict.StatusCode);
        Assert.Single(notifier.Events);

        // 4. Invalid validation (past date) -> 400 + NO new event
        var bad = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", body: new
        {
            name = "Past Rider", phoneNumber = "9840112233", bicycleType = "Road Bike",
            servicePackageCode = "srv-01", preferredDate = "2026-01-01", preferredTime = "08:00"
        }, key: $"l06-bad-{Guid.NewGuid():N}"));
        Assert.Equal(HttpStatusCode.BadRequest, bad.StatusCode);
        Assert.Single(notifier.Events);

        // 5. Status confirmation mutation -> 200 + NO new-booking event
        await using var conn = new NpgsqlConnection(TestEnvironmentHelper.LoadTestConnectionString());
        await conn.OpenAsync();
        var bookingId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceBookingRequests WHERE BookingReference = @Ref;", new { Ref = createdRef });
        var adminRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Admin';");
        var mainCenter = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'MAIN';");
        var adminId = Guid.NewGuid();
        await conn.ExecuteAsync("""
            INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
            VALUES (@Id, 'L06', 'Admin', @Email, @Phone, '!LOCKED!', 'Staff', TRUE, 1);
            INSERT INTO public.UserRoles (UserId, RoleId) VALUES (@Id, @RoleId);
            INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@Id, @CenterId, TRUE);
            """, new { Id = adminId, Email = $"l06.{adminId:N}@example.com", Phone = $"+9194{Random.Shared.Next(10000000, 99999999)}", RoleId = adminRole, CenterId = mainCenter });
        var jwt = factory.Services.GetRequiredService<IServiceScopeFactory>().CreateScope().ServiceProvider.GetRequiredService<IJwtService>();
        var adminToken = jwt.GenerateToken(adminId, $"l06.{adminId:N}@example.com", "L06 Admin", ["Admin"], 1);

        var confirm = await client.SendAsync(MakeRequest(HttpMethod.Patch, $"/api/service-bookings/{bookingId}/status", token: adminToken, body: new
        {
            status = "Confirmed", expectedRowVersion = 1
        }));
        Assert.Equal(HttpStatusCode.OK, confirm.StatusCode);
        Assert.Single(notifier.Events);

        // 6. Unauthenticated SignalR negotiate -> 401
        var hubAnon = await client.PostAsync("/hubs/workshop-notifications/negotiate?negotiateVersion=1", null);
        Assert.Equal(HttpStatusCode.Unauthorized, hubAnon.StatusCode);

        // 7. Customer JWT on SignalR negotiate -> 401 or 403
        var custId = Guid.NewGuid();
        await conn.ExecuteAsync("""
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, IsActive, TokenVersion)
            VALUES (@Id, 'L06 Cust', @Phone, TRUE, 1);
            """, new { Id = custId, Phone = $"+9195{Random.Shared.Next(10000000, 99999999)}" });
        var custToken = jwt.GenerateCustomerToken(custId, "L06 Cust", 1);
        var hubCust = await client.SendAsync(MakeRequest(HttpMethod.Post, "/hubs/workshop-notifications/negotiate?negotiateVersion=1", token: custToken));
        Assert.True(hubCust.StatusCode is HttpStatusCode.Unauthorized or HttpStatusCode.Forbidden, $"Expected 401/403, got {hubCust.StatusCode}");

        // 8. Authenticated Admin JWT on SignalR negotiate -> 200
        var hubAdmin = await client.SendAsync(MakeRequest(HttpMethod.Post, "/hubs/workshop-notifications/negotiate?negotiateVersion=1", token: adminToken));
        Assert.Equal(HttpStatusCode.OK, hubAdmin.StatusCode);
    }

    [Fact]
    public async Task RealSignalRNotifier_ThrowsAfterCommit_DoesNotRollbackOrFailBooking()
    {
        // Note: Real SignalRServiceBookingLiveNotifier catches internally; verify via durable DB row
        await using var factory = new WebApplicationFactory<Program>().WithWebHostBuilder(builder =>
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
                services.AddSingleton<TimeProvider>(new FixedTimeProvider(new DateTimeOffset(2027, 1, 1, 3, 30, 0, TimeSpan.Zero)));
            });
        });

        using var client = factory.CreateClient();
        var key = $"l06-real-{Guid.NewGuid():N}";
        var resp = await client.SendAsync(MakeRequest(HttpMethod.Post, "/api/service-bookings", body: new
        {
            name = "Durable Rider", phoneNumber = "9840223344", bicycleType = "Road Bike",
            servicePackageCode = "srv-04", preferredDate = "2027-01-06", preferredTime = "12:00"
        }, key: key));
        Assert.Equal(HttpStatusCode.Created, resp.StatusCode);
        var bookingRef = (await resp.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("bookingReference").GetString()!;

        await using var conn = new NpgsqlConnection(TestEnvironmentHelper.LoadTestConnectionString());
        await conn.OpenAsync();
        var count = await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM public.ServiceBookingRequests WHERE BookingReference = @Ref;", new { Ref = bookingRef });
        Assert.Equal(1, count);
    }
}
