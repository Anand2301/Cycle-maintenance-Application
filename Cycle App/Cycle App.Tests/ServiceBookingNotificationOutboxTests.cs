using System.Net;
using System.Text;
using Cycle_App.Data;
using CycleMaintenance.Features.ServiceBookings;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Npgsql;

namespace Cycle_App.Tests;

public class ServiceBookingNotificationOutboxTests
{
    private sealed class StubHandler(Func<HttpRequestMessage, HttpResponseMessage> handler) : HttpMessageHandler
    {
        public List<HttpRequestMessage> Requests { get; } = [];
        public List<string> Bodies { get; } = [];

        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken ct)
        {
            Requests.Add(request);
            Bodies.Add(request.Content is null ? string.Empty : await request.Content.ReadAsStringAsync(ct));
            return handler(request);
        }
    }

    private sealed class TestDbFactory(string connectionString) : IDbConnectionFactory
    {
        public System.Data.IDbConnection CreateConnection() => new NpgsqlConnection(connectionString);

        public async Task<NpgsqlConnection> CreateOpenConnectionAsync(CancellationToken ct = default)
        {
            var conn = new NpgsqlConnection(connectionString);
            await conn.OpenAsync(ct);
            return conn;
        }
    }

    [Fact]
    public void TemplateBuilder_EscapesHtml_PreservesUnicodeAndMultiline_OmitsOptionals()
    {
        var full = new ServiceBookingEmailRecord(
            Guid.NewGuid(),
            "FWF-20270110-0001",
            "Pending",
            new DateTime(2027, 1, 10, 5, 0, 0, DateTimeKind.Utc),
            "கார்த்திக் <script>alert(1)</script>",
            "+919876543210",
            "rider@example.com",
            "456 Main Rd\nCoimbatore",
            "Mountain Bike (MTB)",
            "Trek Marlin 7",
            "srv-02",
            "Premium Complete Service",
            new DateOnly(2027, 1, 15),
            new TimeOnly(10, 30),
            "Line 1\nபின்புற பிரேக் சத்தம் <b>bold</b>");

        var content = ServiceBookingEmailTemplateBuilder.Build(full, "https://scms.example.com");

        Assert.Equal("New Service Booking | FreeWheel Factory | FWF-20270110-0001", content.Subject);
        Assert.DoesNotContain("<script>", content.HtmlBody);
        Assert.Contains("&lt;script&gt;alert(1)&lt;/script&gt;", content.HtmlBody);
        Assert.Contains("கார்த்திக்", content.HtmlBody);
        Assert.Contains("பின்புற பிரேக் சத்தம்", content.HtmlBody);
        Assert.Contains("Trek Marlin 7", content.HtmlBody);
        Assert.Contains("Line 1<br />", content.HtmlBody);
        Assert.Contains("https://scms.example.com/service-bookings", content.HtmlBody);
        Assert.Contains("10:30 AM IST", content.PlainTextBody);

        // Minimal booking omits optional rows completely
        var minimal = full with { Email = null, Address = null, BicycleModel = null, IssueNotes = null };
        var minContent = ServiceBookingEmailTemplateBuilder.Build(minimal, null);
        Assert.DoesNotContain("Email Address", minContent.HtmlBody);
        Assert.DoesNotContain("Bicycle Model", minContent.HtmlBody);
        Assert.DoesNotContain("Additional Issues", minContent.HtmlBody);
        Assert.DoesNotContain("Open SCMS Dashboard", minContent.HtmlBody);
    }

    [Fact]
    public async Task ResendTransport_SendsExpectedHeadersPayload_AndClassifiesErrors()
    {
        var outboxId = Guid.NewGuid();
        var content = new ServiceBookingEmailContent("Subj", "<p>Hi</p>", "Hi");
        var settings = Options.Create(new BookingEmailSettings
        {
            Enabled = true,
            Provider = "Resend",
            ApiKey = "re_test_fake_key",
            SenderEmail = "bookings@verified.example.com",
            SenderName = "FreeWheel Factory",
            WorkshopAddress = "workshop@example.com"
        });

        // 1. 200 OK with message id
        var okHandler = new StubHandler(_ => new HttpResponseMessage(HttpStatusCode.OK)
        {
            Content = new StringContent("{\"id\":\"msg_12345\"}", Encoding.UTF8, "application/json")
        });
        var okTransport = new ResendBookingEmailTransport(new HttpClient(okHandler), settings, NullLogger<ResendBookingEmailTransport>.Instance);
        var okResult = await okTransport.SendAsync(outboxId, content, CancellationToken.None);

        Assert.True(okResult.Succeeded);
        Assert.Equal("msg_12345", okResult.ProviderMessageId);
        Assert.Equal(ResendBookingEmailTransport.ResendEndpoint, okHandler.Requests[0].RequestUri!.ToString());
        Assert.Equal("Bearer", okHandler.Requests[0].Headers.Authorization!.Scheme);
        Assert.Equal($"service-booking-email/{outboxId:D}", okHandler.Requests[0].Headers.GetValues("Idempotency-Key").Single());
        Assert.Contains("workshop@example.com", okHandler.Bodies[0]);

        // 2. 429 transient with Retry-After
        var rlHandler = new StubHandler(_ =>
        {
            var resp = new HttpResponseMessage(HttpStatusCode.TooManyRequests);
            resp.Headers.RetryAfter = new System.Net.Http.Headers.RetryConditionHeaderValue(TimeSpan.FromSeconds(45));
            return resp;
        });
        var rlTransport = new ResendBookingEmailTransport(new HttpClient(rlHandler), settings, NullLogger<ResendBookingEmailTransport>.Instance);
        var rlResult = await rlTransport.SendAsync(outboxId, content, CancellationToken.None);
        Assert.False(rlResult.Succeeded);
        Assert.True(rlResult.IsTransientFailure);
        Assert.Equal(TimeSpan.FromSeconds(45), rlResult.RetryAfter);

        // 3. 422 permanent failure
        var permHandler = new StubHandler(_ => new HttpResponseMessage(HttpStatusCode.UnprocessableEntity));
        var permTransport = new ResendBookingEmailTransport(new HttpClient(permHandler), settings, NullLogger<ResendBookingEmailTransport>.Instance);
        var permResult = await permTransport.SendAsync(outboxId, content, CancellationToken.None);
        Assert.False(permResult.Succeeded);
        Assert.False(permResult.IsTransientFailure);
    }

    [Fact]
    public void SettingsValidation_SafeWhenDisabled_EnforcedWhenEnabled()
    {
        new BookingEmailSettings { Enabled = false }.Validate();

        Assert.Throws<InvalidOperationException>(() =>
            new BookingEmailSettings { Enabled = true, Provider = "Resend", ApiKey = "" }.Validate());
        Assert.Throws<InvalidOperationException>(() =>
            new BookingEmailSettings { Enabled = true, Provider = "Invalid", ApiKey = "k", SenderEmail = "a@b.com", WorkshopAddress = "c@d.com" }.Validate());
    }

    [Fact]
    public async Task OutboxRepository_EnforcesUnique_ClaimFencing_LeaseRecovery_AndRetry()
    {
        var cs = TestEnvironmentHelper.LoadTestConnectionString();
        var factory = new TestDbFactory(cs);
        var repo = new ServiceBookingNotificationOutboxRepository(factory);

        await using var conn = await factory.CreateOpenConnectionAsync();
        var centerId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'MAIN';");
        var bookingId = Guid.NewGuid();
        var refCode = $"FWF-20270110-{Random.Shared.Next(1000, 9999)}";

        await conn.ExecuteAsync("""
            INSERT INTO public.ServiceBookingRequests (
                Id, BookingReference, ServiceCenterId, Source, Name, PhoneNumber,
                BicycleType, BicycleModel, ServicePackageCode, ServicePackageName,
                PreferredDate, PreferredTime, Status, IdempotencyKey, RequestFingerprint
            ) VALUES (
                @Id, @Ref, @CenterId, 'Website', 'Outbox Test Rider', '+919876543210',
                'Road Bike', 'Giant TCR', 'srv-01', 'General Bicycle Service',
                DATE '2027-02-01', TIME '10:00', 'Pending', @Key, @Fp
            );
            """, new { Id = bookingId, Ref = refCode, CenterId = centerId, Key = $"outbox-{bookingId:N}", Fp = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef" });

        var now = DateTimeOffset.UtcNow;
        await using (var tx = await conn.BeginTransactionAsync())
        {
            await ServiceBookingNotificationOutboxRepository.EnqueueWorkshopEmailAsync(conn, tx, bookingId, now, CancellationToken.None);
            // Duplicate insert must be deduplicated cleanly
            await ServiceBookingNotificationOutboxRepository.EnqueueWorkshopEmailAsync(conn, tx, bookingId, now, CancellationToken.None);
            await tx.CommitAsync();
        }

        var count = await conn.ExecuteScalarAsync<int>(
            "SELECT COUNT(*) FROM public.ServiceBookingNotificationOutbox WHERE BookingRequestId = @Id;",
            new { Id = bookingId });
        Assert.Equal(1, count);

        // Claim row
        var claimed = await repo.ClaimDueBatchAsync(10, 5, TimeSpan.FromSeconds(120), now, CancellationToken.None);
        var mine = Assert.Single(claimed, c => c.BookingRequestId == bookingId);

        // Stale token fencing must reject wrong token
        var staleOk = await repo.MarkSentAsync(mine.Id, Guid.NewGuid(), "stale", now, CancellationToken.None);
        Assert.False(staleOk);

        // Schedule transient retry
        var retryOk = await repo.RecordFailureAsync(mine.Id, mine.ProcessingToken, mine.AttemptCount, 5, true, "Resend HTTP 503", null, now, CancellationToken.None);
        Assert.True(retryOk);

        // Re-claim after retry window
        var reclaimed = await repo.ClaimDueBatchAsync(10, 5, TimeSpan.FromSeconds(120), now.AddMinutes(1), CancellationToken.None);
        var second = Assert.Single(reclaimed, c => c.BookingRequestId == bookingId);
        Assert.Equal(2, second.AttemptCount);

        // Mark sent with valid fencing token
        var sentOk = await repo.MarkSentAsync(second.Id, second.ProcessingToken, "msg_final", now.AddMinutes(1), CancellationToken.None);
        Assert.True(sentOk);

        // Cleanup synthetic outbox row (ServiceBookingRequests prohibits physical deletes by trigger)
        await conn.ExecuteAsync("DELETE FROM public.ServiceBookingNotificationOutbox WHERE BookingRequestId = @Id;", new { Id = bookingId });
    }

    [Fact]
    public async Task Dispatcher_MaterializesPersistedBooking_FullAndNullable_AndDispatchesViaMockResend()
    {
        var cs = TestEnvironmentHelper.LoadTestConnectionString();
        var factory = new TestDbFactory(cs);
        var repo = new ServiceBookingNotificationOutboxRepository(factory);

        await using var conn = await factory.CreateOpenConnectionAsync();
        var centerId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'MAIN';");
        var fullId = Guid.NewGuid();
        var minId = Guid.NewGuid();
        var refBase = Random.Shared.Next(5000, 9990);
        const string fp = "fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210";

        await conn.ExecuteAsync("""
            INSERT INTO public.ServiceBookingRequests (
                Id, BookingReference, ServiceCenterId, Source, Name, PhoneNumber, Email, Address,
                BicycleType, BicycleModel, ServicePackageCode, ServicePackageName,
                PreferredDate, PreferredTime, IssueNotes, Status, IdempotencyKey, RequestFingerprint
            ) VALUES (
                @Id, @Ref, @CenterId, 'Website', 'கார்த்திக்', '+919876543210', 'full@example.com', '456 Main Rd',
                'Mountain Bike (MTB)', 'Trek Marlin 7', 'srv-02', 'Premium Complete Service',
                DATE '2027-02-15', TIME '10:30:00', 'Line 1' || E'\n' || 'Rear brake squeak', 'Pending', @Key, @Fp
            );
            """, new { Id = fullId, Ref = $"FWF-20270215-{refBase:D4}", CenterId = centerId, Key = $"mat-full-{fullId:N}", Fp = fp });

        await conn.ExecuteAsync("""
            INSERT INTO public.ServiceBookingRequests (
                Id, BookingReference, ServiceCenterId, Source, Name, PhoneNumber,
                BicycleType, ServicePackageCode, ServicePackageName,
                PreferredDate, PreferredTime, Status, IdempotencyKey, RequestFingerprint
            ) VALUES (
                @Id, @Ref, @CenterId, 'Website', 'Minimal Rider', '+919876543211',
                'Road Bike', 'srv-01', 'General Bicycle Service',
                DATE '2027-02-16', TIME '14:15:00', 'Pending', @Key, @Fp
            );
            """, new { Id = minId, Ref = $"FWF-20270215-{refBase + 1:D4}", CenterId = centerId, Key = $"mat-min-{minId:N}", Fp = fp });

        var now = DateTimeOffset.UtcNow;
        await using (var tx = await conn.BeginTransactionAsync())
        {
            await ServiceBookingNotificationOutboxRepository.EnqueueWorkshopEmailAsync(conn, tx, fullId, now, CancellationToken.None);
            await ServiceBookingNotificationOutboxRepository.EnqueueWorkshopEmailAsync(conn, tx, minId, now, CancellationToken.None);
            await tx.CommitAsync();
        }

        // Direct Dapper/Npgsql materialization check for both full and nullable rows
        var fullLoaded = await repo.LoadBookingSnapshotAsync(fullId, CancellationToken.None);
        Assert.NotNull(fullLoaded);
        Assert.Equal(DateTimeKind.Utc, fullLoaded!.CreatedAt.Kind);
        Assert.Equal(new TimeOnly(10, 30), fullLoaded.PreferredTime);
        Assert.Equal("Trek Marlin 7", fullLoaded.BicycleModel);
        Assert.Equal("full@example.com", fullLoaded.Email);

        var minLoaded = await repo.LoadBookingSnapshotAsync(minId, CancellationToken.None);
        Assert.NotNull(minLoaded);
        Assert.Null(minLoaded!.Email);
        Assert.Null(minLoaded.Address);
        Assert.Null(minLoaded.BicycleModel);
        Assert.Null(minLoaded.IssueNotes);
        Assert.Equal(new TimeOnly(14, 15), minLoaded.PreferredTime);

        var handler = new StubHandler(_ => new HttpResponseMessage(HttpStatusCode.OK)
        {
            Content = new StringContent("{\"id\":\"msg_e2e_ok\"}", Encoding.UTF8, "application/json")
        });
        var emailSettings = Options.Create(new BookingEmailSettings
        {
            Enabled = true,
            Provider = "Resend",
            ApiKey = "re_test_key",
            SenderEmail = "bookings@verified.example.com",
            SenderName = "FreeWheel Factory",
            WorkshopAddress = "workshop@example.com",
            DispatcherEnabled = true,
            BatchSize = 10,
            MaxAttempts = 5,
            ProcessingLeaseSeconds = 120
        });
        var transport = new ResendBookingEmailTransport(new HttpClient(handler), emailSettings, NullLogger<ResendBookingEmailTransport>.Instance);
        var dispatcher = new ServiceBookingEmailDispatcher(
            repo,
            transport,
            emailSettings,
            Options.Create(new FrontendSettings { BaseUrl = "https://scms.example.com" }),
            TimeProvider.System,
            NullLogger<ServiceBookingEmailDispatcher>.Instance);

        var sentCount = await dispatcher.ProcessOnceAsync(CancellationToken.None);
        Assert.True(sentCount >= 2);

        var statuses = (await conn.QueryAsync<string>(
            "SELECT Status FROM public.ServiceBookingNotificationOutbox WHERE BookingRequestId = ANY(@Ids);",
            new { Ids = new[] { fullId, minId } })).ToList();
        Assert.Equal(2, statuses.Count);
        Assert.All(statuses, s => Assert.Equal("Sent", s));

        // Second pass must send ZERO duplicates
        var secondCount = await dispatcher.ProcessOnceAsync(CancellationToken.None);
        Assert.Equal(0, secondCount);

        await conn.ExecuteAsync("DELETE FROM public.ServiceBookingNotificationOutbox WHERE BookingRequestId = ANY(@Ids);", new { Ids = new[] { fullId, minId } });
    }
}
