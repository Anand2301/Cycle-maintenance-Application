using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using Cycle_App.Services.WhatsApp;
using CycleMaintenance.Services.ClientPortal;
using CycleMaintenance.Services.Email;
using Dapper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Npgsql;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase181WhatsAppCloudApiTests
{
    private const string TestJwtSecret = "Phase181_WhatsAppCloudApi_JwtSecret_Min32Bytes!";

    private sealed class CapturingHandler : HttpMessageHandler
    {
        public List<(HttpMethod Method, string Url, string? Auth, string Body)> Requests { get; } = [];
        public Func<HttpRequestMessage, HttpResponseMessage> Responder { get; set; } = _ =>
            new HttpResponseMessage(HttpStatusCode.OK)
            {
                Content = new StringContent("""{"messaging_product":"whatsapp","messages":[{"id":"wamid.TEST123"}]}""", Encoding.UTF8, "application/json")
            };

        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            var body = request.Content is null ? string.Empty : await request.Content.ReadAsStringAsync(cancellationToken);
            Requests.Add((request.Method, request.RequestUri?.ToString() ?? string.Empty, request.Headers.Authorization?.ToString(), body));
            return Responder(request);
        }
    }

    private sealed class NoOpEmailService : IEmailService
    {
        public Task SendEmailAsync(string toEmail, string subject, string htmlBody, string? plainTextBody = null, CancellationToken cancellationToken = default) => Task.CompletedTask;
        public Task SendPasswordResetEmailAsync(string toEmail, string firstName, string resetUrl, int expirationMinutes, CancellationToken cancellationToken = default) => Task.CompletedTask;
    }

    private static WhatsAppSettings CreateTestSettings(Action<WhatsAppSettings>? configure = null)
    {
        var s = new WhatsAppSettings
        {
            Enabled = true,
            Mode = "Test",
            GraphApiVersion = "v23.0",
            GraphApiBaseUrl = "https://graph.facebook.com",
            PhoneNumberId = "100200300400",
            AccessToken = "TEST_FAKE_ACCESS_TOKEN_DO_NOT_USE",
            WorkshopPhoneNumber = "+919000099999",
            InquiryTemplateName = "workshop_service_inquiry",
            InquiryTemplateLanguage = "en_US",
            OtpTemplateName = "customer_login_otp",
            OtpTemplateLanguage = "en_US",
            OtpTemplateHasCopyButton = true,
            TestRecipientAllowlist = ["+919000099999", "+919000088888"],
            TimeoutSeconds = 5,
        };
        configure?.Invoke(s);
        return s;
    }

    private static WebApplicationFactory<Program> CreateFactory(CapturingHandler handler, WhatsAppSettings settings)
    {
        return new WebApplicationFactory<Program>().WithWebHostBuilder(builder =>
        {
            var testCs = TestEnvironmentHelper.LoadTestConnectionString();
            var cfgDict = new Dictionary<string, string?>
            {
                ["ConnectionStrings:DefaultConnection"] = testCs,
                ["Jwt:Secret"] = TestJwtSecret,
                ["Jwt:Issuer"] = "CycleMaintenance",
                ["Jwt:Audience"] = "CycleMaintenanceClient",
                ["Jwt:ExpirationMinutes"] = "60",
                ["Frontend:BaseUrl"] = "http://localhost:4200",
                ["WhatsApp:Enabled"] = settings.Enabled ? "true" : "false",
                ["WhatsApp:Mode"] = settings.Mode,
                ["WhatsApp:GraphApiVersion"] = settings.GraphApiVersion,
                ["WhatsApp:GraphApiBaseUrl"] = settings.GraphApiBaseUrl,
                ["WhatsApp:PhoneNumberId"] = settings.PhoneNumberId,
                ["WhatsApp:AccessToken"] = settings.AccessToken,
                ["WhatsApp:WorkshopPhoneNumber"] = settings.WorkshopPhoneNumber,
                ["WhatsApp:InquiryTemplateName"] = settings.InquiryTemplateName,
                ["WhatsApp:InquiryTemplateLanguage"] = settings.InquiryTemplateLanguage,
                ["WhatsApp:OtpTemplateName"] = settings.OtpTemplateName,
                ["WhatsApp:OtpTemplateLanguage"] = settings.OtpTemplateLanguage,
                ["WhatsApp:OtpTemplateHasCopyButton"] = settings.OtpTemplateHasCopyButton ? "true" : "false",
                ["WhatsApp:TimeoutSeconds"] = settings.TimeoutSeconds.ToString(),
            };
            for (var i = 0; i < settings.TestRecipientAllowlist.Count; i++)
            {
                cfgDict[$"WhatsApp:TestRecipientAllowlist:{i}"] = settings.TestRecipientAllowlist[i];
            }

            builder.UseEnvironment("Testing");
            foreach (var kv in cfgDict)
            {
                if (kv.Value is not null) builder.UseSetting(kv.Key, kv.Value);
            }
            builder.ConfigureAppConfiguration((_, cfg) => cfg.AddInMemoryCollection(cfgDict));
            builder.ConfigureServices(services =>
            {
                services.RemoveAll<IEmailService>();
                services.AddScoped<IEmailService, NoOpEmailService>();
                services.RemoveAll<IWhatsAppCloudApiClient>();
                services.AddSingleton<IWhatsAppCloudApiClient>(_ =>
                    new WhatsAppCloudApiClient(
                        new HttpClient(handler),
                        Options.Create(settings),
                        NullLogger<WhatsAppCloudApiClient>.Instance));
                services.RemoveAll<ICustomerOtpSender>();
                services.AddScoped<ICustomerOtpSender, WhatsAppCloudApiOtpSender>();
            });
        });
    }

    [Fact]
    public void WhatsAppSettings_Validation_EnforcesFailClosedRules()
    {
        var disabled = new WhatsAppSettings { Enabled = false };
        disabled.Validate(); // Allowed when disabled

        Assert.Throws<InvalidOperationException>(() => CreateTestSettings(s => s.Mode = "Bogus").Validate());
        Assert.Throws<InvalidOperationException>(() => CreateTestSettings(s => s.GraphApiVersion = "23.0").Validate());
        Assert.Throws<InvalidOperationException>(() => CreateTestSettings(s => s.GraphApiBaseUrl = "http://graph.facebook.com").Validate());
        Assert.Throws<InvalidOperationException>(() => CreateTestSettings(s => s.PhoneNumberId = "").Validate());
        Assert.Throws<InvalidOperationException>(() => CreateTestSettings(s => s.AccessToken = "").Validate());
        Assert.Throws<InvalidOperationException>(() => CreateTestSettings(s => s.WorkshopPhoneNumber = "123").Validate());
        Assert.Throws<InvalidOperationException>(() => CreateTestSettings(s => s.TestRecipientAllowlist = []).Validate());
        Assert.Throws<InvalidOperationException>(() => CreateTestSettings(s => s.TimeoutSeconds = 0).Validate());
    }

    [Theory]
    [InlineData("9876543210", "919876543210")]
    [InlineData("+91 98765-43210", "919876543210")]
    [InlineData("123", null)]
    [InlineData("", null)]
    public void NormalizeRecipientDigits_HandlesExpectedFormats(string raw, string? expected)
    {
        Assert.Equal(expected, WhatsAppSettings.NormalizeRecipientDigits(raw));
    }

    [Fact]
    public async Task CloudApiClient_BuildsInquiryAndOtpPayloads_EnforcesAllowlist_AndNeverRetries()
    {
        var handler = new CapturingHandler();
        var settings = CreateTestSettings();
        var client = new WhatsAppCloudApiClient(new HttpClient(handler), Options.Create(settings), NullLogger<WhatsAppCloudApiClient>.Instance);

        // 1. Inquiry template
        var inq = await client.SendInquiryNotificationAsync("Priya\nRider", "9876543210", null, "12 Main St", "corr-1", CancellationToken.None);
        Assert.True(inq.Accepted);
        Assert.False(inq.Delivered); // Acceptance != Delivery
        Assert.Equal("wamid.TEST123", inq.ProviderMessageId);
        Assert.Single(handler.Requests);
        Assert.Equal("https://graph.facebook.com/v23.0/100200300400/messages", handler.Requests[0].Url);
        Assert.Equal("Bearer TEST_FAKE_ACCESS_TOKEN_DO_NOT_USE", handler.Requests[0].Auth);
        using (var doc = JsonDocument.Parse(handler.Requests[0].Body))
        {
            Assert.Equal("919000099999", doc.RootElement.GetProperty("to").GetString());
            Assert.Equal("workshop_service_inquiry", doc.RootElement.GetProperty("template").GetProperty("name").GetString());
            var parms = doc.RootElement.GetProperty("template").GetProperty("components")[0].GetProperty("parameters");
            Assert.Equal(4, parms.GetArrayLength());
            Assert.Equal("Priya Rider", parms[0].GetProperty("text").GetString()); // newline sanitized
            Assert.Equal("Not provided", parms[2].GetProperty("text").GetString());
        }

        // 2. OTP template (body + url copy button)
        var otp = await client.SendOtpAsync("+919000088888", "654321", "corr-2", CancellationToken.None);
        Assert.True(otp.Accepted);
        using (var doc = JsonDocument.Parse(handler.Requests[1].Body))
        {
            Assert.Equal("919000088888", doc.RootElement.GetProperty("to").GetString());
            Assert.Equal("customer_login_otp", doc.RootElement.GetProperty("template").GetProperty("name").GetString());
            var comps = doc.RootElement.GetProperty("template").GetProperty("components");
            Assert.Equal(2, comps.GetArrayLength());
            Assert.Equal("654321", comps[0].GetProperty("parameters")[0].GetProperty("text").GetString());
            Assert.Equal("button", comps[1].GetProperty("type").GetString());
            Assert.Equal("url", comps[1].GetProperty("sub_type").GetString());
            Assert.Equal("654321", comps[1].GetProperty("parameters")[0].GetProperty("text").GetString());
        }

        // 3. Test-mode allowlist rejects unlisted recipient with 0 HTTP calls
        var blocked = await client.SendOtpAsync("+919999977777", "111222", "corr-3", CancellationToken.None);
        Assert.False(blocked.Accepted);
        Assert.Equal("RECIPIENT_NOT_ALLOWLISTED", blocked.ErrorCode);
        Assert.Equal(2, handler.Requests.Count);

        // 4. Meta 429 with Retry-After performs exactly 1 attempt (no blind retry)
        handler.Responder = _ =>
        {
            var r = new HttpResponseMessage((HttpStatusCode)429)
            {
                Content = new StringContent("""{"error":{"code":130429,"type":"OAuthException"}}""", Encoding.UTF8, "application/json")
            };
            r.Headers.RetryAfter = new System.Net.Http.Headers.RetryConditionHeaderValue(TimeSpan.FromSeconds(12));
            return r;
        };
        var rateLimited = await client.SendOtpAsync("+919000088888", "654321", "corr-4", CancellationToken.None);
        Assert.False(rateLimited.Accepted);
        Assert.Equal("META_RATE_LIMITED", rateLimited.ErrorCode);
        Assert.Equal(429, rateLimited.HttpStatusCode);
        Assert.Equal(12, rateLimited.RetryAfterSeconds);
        Assert.Equal(3, handler.Requests.Count);
    }

    [Fact]
    public async Task DemoRequests_PersistsInquiry_SendsNotification_AndRetainsOnProviderFailure()
    {
        var handler = new CapturingHandler();
        await using var factory = CreateFactory(handler, CreateTestSettings());
        using var client = factory.CreateClient();

        // 1. Valid inquiry persists and sends exactly 1 Meta POST
        var resp = await client.PostAsJsonAsync("/api/demo-requests", new
        {
            name = "Phase181 Test Rider",
            phoneNumber = "9876543210",
            email = "phase181@example.com",
            address = "Test Street Chennai"
        });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var json = await resp.Content.ReadFromJsonAsync<JsonElement>();
        var id = json.GetProperty("id").GetGuid();
        Assert.Contains("inquiry has been received", json.GetProperty("message").GetString(), StringComparison.OrdinalIgnoreCase);
        Assert.Single(handler.Requests);

        // 2. Invalid inquiry rejected with 0 Meta POSTs
        var bad = await client.PostAsJsonAsync("/api/demo-requests", new { name = "", phoneNumber = "" });
        Assert.Equal(HttpStatusCode.BadRequest, bad.StatusCode);
        Assert.Single(handler.Requests);

        // 3. Provider failure retains persisted inquiry and returns 200
        handler.Responder = _ => new HttpResponseMessage(HttpStatusCode.InternalServerError)
        {
            Content = new StringContent("""{"error":{"code":131000,"type":"ServerError"}}""", Encoding.UTF8, "application/json")
        };
        var failResp = await client.PostAsJsonAsync("/api/demo-requests", new
        {
            name = "Phase181 Outage Rider",
            phoneNumber = "9876543211",
            email = "outage181@example.com",
            address = "Fallback Ave"
        });
        Assert.Equal(HttpStatusCode.OK, failResp.StatusCode);
        var failJson = await failResp.Content.ReadFromJsonAsync<JsonElement>();
        var id2 = failJson.GetProperty("id").GetGuid();
        Assert.Equal(2, handler.Requests.Count);

        // Confirm both rows persisted in local PG16 and clean up
        await using var conn = new NpgsqlConnection(TestEnvironmentHelper.LoadTestConnectionString());
        await conn.OpenAsync();
        var count = await conn.QuerySingleAsync<int>("SELECT COUNT(*) FROM DemoRequests WHERE Id = ANY(@Ids);", new { Ids = new[] { id, id2 } });
        Assert.Equal(2, count);
        await conn.ExecuteAsync("DELETE FROM DemoRequests WHERE Id = ANY(@Ids);", new { Ids = new[] { id, id2 } });
    }

    [Fact]
    public async Task WhatsAppOtp_EndToEnd_SmsRemainsDisabled_AndFailedSendSupersedesChallenge()
    {
        var handler = new CapturingHandler();
        var settings = CreateTestSettings();
        await using var factory = CreateFactory(handler, settings);
        using var client = factory.CreateClient();

        // SMS remains honestly disabled (503)
        var smsResp = await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = "+919000088888", channel = "SMS" });
        Assert.Equal(HttpStatusCode.ServiceUnavailable, smsResp.StatusCode);
        Assert.Empty(handler.Requests);

        // Seed synthetic customer with allowlisted phone (unique run avoids immutability trigger on DELETE)
        await using var conn = new NpgsqlConnection(TestEnvironmentHelper.LoadTestConnectionString());
        await conn.OpenAsync();
        var custId = Guid.NewGuid();
        var testPhone = "+919000088888";
        await conn.ExecuteAsync("""
            DELETE FROM public.CustomerOtpChallenges WHERE NormalizedPhone = @Phone;
            DELETE FROM public.NotificationLogs WHERE CustomerId IN (SELECT Id FROM public.CustomerProfiles WHERE PhoneNumber = @Phone);
            UPDATE public.CustomerProfiles SET IsActive = FALSE, DeletedAt = NOW() WHERE PhoneNumber = @Phone;
            INSERT INTO public.CustomerProfiles (Id, Name, PhoneNumber, Email, IsActive, TokenVersion)
            VALUES (@Id, 'Phase181 OTP Rider', @Phone, 'otp181@example.com', TRUE, 1);
            """, new { Id = custId, Phone = testPhone });

        try
        {
            // 1. Unknown customer returns generic 200 with 0 Meta HTTP calls
            var unk = await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = "+919000077771", channel = "WhatsApp" });
            Assert.Equal(HttpStatusCode.OK, unk.StatusCode);
            Assert.Empty(handler.Requests);

            // 2. Registered customer WhatsApp OTP sends 1 template POST and issues usable token
            var reqOtp = await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = testPhone, channel = "WhatsApp" });
            Assert.Equal(HttpStatusCode.OK, reqOtp.StatusCode);
            Assert.Single(handler.Requests);

            string sentCode;
            using (var doc = JsonDocument.Parse(handler.Requests[0].Body))
            {
                sentCode = doc.RootElement.GetProperty("template").GetProperty("components")[0].GetProperty("parameters")[0].GetProperty("text").GetString()!;
            }
            Assert.Equal(6, sentCode.Length);

            // Response MUST never leak OTP
            var reqBody = await reqOtp.Content.ReadAsStringAsync();
            Assert.DoesNotContain(sentCode, reqBody, StringComparison.Ordinal);

            // Verify wrong code fails, valid code succeeds, reuse fails
            var wrong = await client.PostAsJsonAsync("/api/client/auth/verify-otp", new { phone = testPhone, otp = "000000" });
            Assert.Equal(HttpStatusCode.Unauthorized, wrong.StatusCode);

            var ok = await client.PostAsJsonAsync("/api/client/auth/verify-otp", new { phone = testPhone, otp = sentCode });
            Assert.Equal(HttpStatusCode.OK, ok.StatusCode);
            var okJson = await ok.Content.ReadFromJsonAsync<JsonElement>();
            Assert.False(string.IsNullOrWhiteSpace(okJson.GetProperty("accessToken").GetString()));

            var reuse = await client.PostAsJsonAsync("/api/client/auth/verify-otp", new { phone = testPhone, otp = sentCode });
            Assert.Equal(HttpStatusCode.Unauthorized, reuse.StatusCode);

            // 3. Provider failure supersedes challenge (bypass cooldown by aging timestamp)
            await conn.ExecuteAsync("UPDATE public.CustomerOtpChallenges SET CreatedAt = NOW() - INTERVAL '2 minutes' WHERE NormalizedPhone = @Phone;", new { Phone = testPhone });
            handler.Responder = _ => new HttpResponseMessage(HttpStatusCode.BadRequest)
            {
                Content = new StringContent("""{"error":{"code":131030,"type":"OAuthException"}}""", Encoding.UTF8, "application/json")
            };
            var failReq = await client.PostAsJsonAsync("/api/client/auth/request-otp", new { phone = testPhone, channel = "WhatsApp" });
            Assert.Equal(HttpStatusCode.ServiceUnavailable, failReq.StatusCode);
            var activeChallenges = await conn.QuerySingleAsync<int>(
                "SELECT COUNT(*) FROM public.CustomerOtpChallenges WHERE NormalizedPhone = @Phone AND ConsumedAt IS NULL AND SupersededAt IS NULL;",
                new { Phone = testPhone });
            Assert.Equal(0, activeChallenges);
        }
        finally
        {
            await conn.ExecuteAsync("""
                DELETE FROM public.CustomerOtpChallenges WHERE NormalizedPhone = @Phone;
                DELETE FROM public.NotificationLogs WHERE CustomerId = @Id;
                UPDATE public.CustomerProfiles SET IsActive = FALSE, DeletedAt = NOW() WHERE Id = @Id;
                """, new { Id = custId, Phone = testPhone });
        }
    }
}
