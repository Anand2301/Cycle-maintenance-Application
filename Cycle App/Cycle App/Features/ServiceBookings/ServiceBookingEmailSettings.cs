using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.Extensions.Options;

namespace CycleMaintenance.Features.ServiceBookings;

public sealed class BookingEmailSettings
{
    public const string SectionName = "BookingEmail";
    public const string NotificationTypeWorkshopEmail = "WorkshopBookingEmail";

    public bool Enabled { get; set; } = false;
    public string Provider { get; set; } = "Disabled";
    public string ApiKey { get; set; } = string.Empty;
    public string SenderEmail { get; set; } = string.Empty;
    public string SenderName { get; set; } = "FreeWheel Factory";
    public string WorkshopAddress { get; set; } = string.Empty;
    public bool DispatcherEnabled { get; set; } = true;
    public int PollingIntervalSeconds { get; set; } = 15;
    public int BatchSize { get; set; } = 10;
    public int MaxAttempts { get; set; } = 5;
    public int HttpTimeoutSeconds { get; set; } = 15;
    public int ProcessingLeaseSeconds { get; set; } = 120;

    /// <summary>
    /// Safe validation: only enforces required Resend settings when Enabled is true.
    /// Keeps disabled environments completely non-blocking.
    /// </summary>
    public void Validate()
    {
        if (!Enabled)
        {
            return;
        }

        if (!string.Equals(Provider, "Resend", StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException(
                $"Unsupported BookingEmail:Provider '{Provider}'. Supported value when enabled is 'Resend'.");
        }

        if (string.IsNullOrWhiteSpace(ApiKey))
        {
            throw new InvalidOperationException("BookingEmail:ApiKey is required when BookingEmail:Enabled is true.");
        }

        if (string.IsNullOrWhiteSpace(SenderEmail) || !SenderEmail.Contains('@'))
        {
            throw new InvalidOperationException("BookingEmail:SenderEmail must be a valid verified sender email address.");
        }

        if (string.IsNullOrWhiteSpace(WorkshopAddress) || !WorkshopAddress.Contains('@'))
        {
            throw new InvalidOperationException("BookingEmail:WorkshopAddress must be a valid recipient email address.");
        }

        if (PollingIntervalSeconds < 1 || PollingIntervalSeconds > 300)
        {
            throw new InvalidOperationException("BookingEmail:PollingIntervalSeconds must be between 1 and 300.");
        }

        if (BatchSize < 1 || BatchSize > 100)
        {
            throw new InvalidOperationException("BookingEmail:BatchSize must be between 1 and 100.");
        }

        if (MaxAttempts < 1 || MaxAttempts > 10)
        {
            throw new InvalidOperationException("BookingEmail:MaxAttempts must be between 1 and 10.");
        }

        if (HttpTimeoutSeconds < 3 || HttpTimeoutSeconds > 60)
        {
            throw new InvalidOperationException("BookingEmail:HttpTimeoutSeconds must be between 3 and 60.");
        }

        if (ProcessingLeaseSeconds < Math.Max(30, HttpTimeoutSeconds * 2))
        {
            throw new InvalidOperationException("BookingEmail:ProcessingLeaseSeconds must be at least 2x HttpTimeoutSeconds (min 30s).");
        }
    }
}

public sealed record BookingEmailDispatchResult(
    bool Succeeded,
    bool IsTransientFailure,
    string? ProviderMessageId,
    string? SanitizedError,
    TimeSpan? RetryAfter = null);

public interface IServiceBookingEmailTransport
{
    Task<BookingEmailDispatchResult> SendAsync(
        Guid outboxId,
        ServiceBookingEmailContent content,
        CancellationToken ct);
}

public sealed class ResendBookingEmailTransport : IServiceBookingEmailTransport
{
    public const string ResendEndpoint = "https://api.resend.com/emails";

    private readonly HttpClient _http;
    private readonly BookingEmailSettings _settings;
    private readonly ILogger<ResendBookingEmailTransport> _logger;

    public ResendBookingEmailTransport(
        HttpClient http,
        IOptions<BookingEmailSettings> settings,
        ILogger<ResendBookingEmailTransport> logger)
    {
        _http = http;
        _settings = settings.Value;
        _logger = logger;
    }

    public async Task<BookingEmailDispatchResult> SendAsync(
        Guid outboxId,
        ServiceBookingEmailContent content,
        CancellationToken ct)
    {
        if (!_settings.Enabled || !string.Equals(_settings.Provider, "Resend", StringComparison.OrdinalIgnoreCase))
        {
            return new BookingEmailDispatchResult(false, false, null, "Booking email provider is disabled.");
        }

        var idempotencyKey = $"service-booking-email/{outboxId:D}";
        var fromHeader = string.IsNullOrWhiteSpace(_settings.SenderName)
            ? _settings.SenderEmail.Trim()
            : $"{_settings.SenderName.Trim()} <{_settings.SenderEmail.Trim()}>";

        var payload = new
        {
            from = fromHeader,
            to = new[] { _settings.WorkshopAddress.Trim() },
            subject = content.Subject,
            html = content.HtmlBody,
            text = content.PlainTextBody
        };

        using var request = new HttpRequestMessage(HttpMethod.Post, ResendEndpoint)
        {
            Content = JsonContent.Create(payload)
        };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _settings.ApiKey.Trim());
        request.Headers.TryAddWithoutValidation("Idempotency-Key", idempotencyKey);

        try
        {
            using var response = await _http.SendAsync(request, ct);
            var status = response.StatusCode;

            if (response.IsSuccessStatusCode)
            {
                string? messageId = null;
                try
                {
                    await using var stream = await response.Content.ReadAsStreamAsync(ct);
                    using var doc = await JsonDocument.ParseAsync(stream, cancellationToken: ct);
                    if (doc.RootElement.TryGetProperty("id", out var idProp) && idProp.ValueKind == JsonValueKind.String)
                    {
                        messageId = idProp.GetString();
                    }
                }
                catch
                {
                    // Accept provider 2xx even if optional ID parsing fails
                }

                _logger.LogInformation("Resend accepted booking email | OutboxId={OutboxId} Status={StatusCode}", outboxId, (int)status);
                return new BookingEmailDispatchResult(true, false, messageId, null);
            }

            TimeSpan? retryAfter = null;
            if (response.Headers.RetryAfter?.Delta is { TotalSeconds: > 0 } delta)
            {
                retryAfter = TimeSpan.FromSeconds(Math.Min(delta.TotalSeconds, 1800));
            }
            else if (response.Headers.RetryAfter?.Date is { } date)
            {
                var diff = date - DateTimeOffset.UtcNow;
                if (diff > TimeSpan.Zero)
                {
                    retryAfter = TimeSpan.FromSeconds(Math.Min(diff.TotalSeconds, 1800));
                }
            }

            var isTransient = status == HttpStatusCode.TooManyRequests || (int)status >= 500 || status == HttpStatusCode.RequestTimeout;
            var sanitized = $"Resend HTTP {(int)status} ({(isTransient ? "transient" : "permanent")})";

            _logger.LogWarning(
                "Resend rejected booking email | OutboxId={OutboxId} Status={StatusCode} Transient={IsTransient}",
                outboxId, (int)status, isTransient);

            return new BookingEmailDispatchResult(false, isTransient, null, sanitized, retryAfter);
        }
        catch (TaskCanceledException) when (!ct.IsCancellationRequested)
        {
            _logger.LogWarning("Resend request timed out | OutboxId={OutboxId}", outboxId);
            return new BookingEmailDispatchResult(false, true, null, "Resend HTTP timeout (transient)");
        }
        catch (HttpRequestException ex)
        {
            _logger.LogWarning("Resend network failure | OutboxId={OutboxId} ErrorType={ErrorType}", outboxId, ex.GetType().Name);
            return new BookingEmailDispatchResult(false, true, null, "Resend network error (transient)");
        }
    }
}
