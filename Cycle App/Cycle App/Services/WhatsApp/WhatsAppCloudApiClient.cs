using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Options;

namespace Cycle_App.Services.WhatsApp;

public sealed record WhatsAppSendResult(
    bool Accepted,
    string? ProviderMessageId,
    string? ErrorCode,
    string? ErrorMessage,
    int? HttpStatusCode = null,
    int? RetryAfterSeconds = null)
{
    /// <summary>
    /// Meta Cloud API 2xx responses confirm acceptance only, NOT final handset delivery.
    /// Delivery confirmation requires a verified webhook callback.
    /// </summary>
    public bool Delivered => false;
}

public interface IWhatsAppCloudApiClient
{
    bool IsConfigured { get; }
    string Mode { get; }
    Task<WhatsAppSendResult> SendInquiryNotificationAsync(
        string customerName,
        string customerPhone,
        string? customerEmail,
        string? customerAddress,
        string? correlationId,
        CancellationToken ct);
    Task<WhatsAppSendResult> SendOtpAsync(
        string recipientPhone,
        string otpCode,
        string? correlationId,
        CancellationToken ct);
}

public sealed class WhatsAppCloudApiClient : IWhatsAppCloudApiClient
{
    private readonly HttpClient _http;
    private readonly WhatsAppSettings _settings;
    private readonly ILogger<WhatsAppCloudApiClient> _logger;

    public WhatsAppCloudApiClient(
        HttpClient http,
        IOptions<WhatsAppSettings> settings,
        ILogger<WhatsAppCloudApiClient> logger)
    {
        _http = http;
        _settings = settings.Value;
        _logger = logger;
    }

    public bool IsConfigured => _settings.IsActiveMode;
    public string Mode => _settings.Mode;

    public Task<WhatsAppSendResult> SendInquiryNotificationAsync(
        string customerName,
        string customerPhone,
        string? customerEmail,
        string? customerAddress,
        string? correlationId,
        CancellationToken ct)
    {
        if (!IsConfigured)
        {
            return Task.FromResult(new WhatsAppSendResult(
                false, null, "WHATSAPP_DISABLED", "WhatsApp Cloud API is disabled."));
        }

        var recipient = WhatsAppSettings.NormalizeRecipientDigits(_settings.WorkshopPhoneNumber);
        if (recipient is null)
        {
            return Task.FromResult(new WhatsAppSendResult(
                false, null, "INVALID_WORKSHOP_RECIPIENT", "Configured workshop WhatsApp number is invalid."));
        }

        var payload = new
        {
            messaging_product = "whatsapp",
            recipient_type = "individual",
            to = recipient,
            type = "template",
            template = new
            {
                name = _settings.InquiryTemplateName,
                language = new { code = _settings.InquiryTemplateLanguage },
                components = new object[]
                {
                    new
                    {
                        type = "body",
                        parameters = new object[]
                        {
                            new { type = "text", text = SanitizeTemplateParam(customerName, 120, "Customer") },
                            new { type = "text", text = SanitizeTemplateParam(customerPhone, 30, "Not provided") },
                            new { type = "text", text = SanitizeTemplateParam(customerEmail, 120, "Not provided") },
                            new { type = "text", text = SanitizeTemplateParam(customerAddress, 250, "Not provided") },
                        }
                    }
                }
            }
        };

        return SendTemplateAsync(recipient, _settings.InquiryTemplateName, payload, correlationId, ct);
    }

    public Task<WhatsAppSendResult> SendOtpAsync(
        string recipientPhone,
        string otpCode,
        string? correlationId,
        CancellationToken ct)
    {
        if (!IsConfigured)
        {
            return Task.FromResult(new WhatsAppSendResult(
                false, null, "WHATSAPP_DISABLED", "WhatsApp Cloud API is disabled."));
        }

        var recipient = WhatsAppSettings.NormalizeRecipientDigits(recipientPhone);
        if (recipient is null)
        {
            return Task.FromResult(new WhatsAppSendResult(
                false, null, "INVALID_RECIPIENT", "Recipient phone number is invalid."));
        }

        var components = new List<object>
        {
            new
            {
                type = "body",
                parameters = new object[]
                {
                    new { type = "text", text = otpCode }
                }
            }
        };

        if (_settings.OtpTemplateHasCopyButton)
        {
            components.Add(new
            {
                type = "button",
                sub_type = "url",
                index = 0,
                parameters = new object[]
                {
                    new { type = "text", text = otpCode }
                }
            });
        }

        var payload = new
        {
            messaging_product = "whatsapp",
            recipient_type = "individual",
            to = recipient,
            type = "template",
            template = new
            {
                name = _settings.OtpTemplateName,
                language = new { code = _settings.OtpTemplateLanguage },
                components
            }
        };

        return SendTemplateAsync(recipient, _settings.OtpTemplateName, payload, correlationId, ct);
    }

    private async Task<WhatsAppSendResult> SendTemplateAsync(
        string recipientDigits,
        string templateName,
        object payload,
        string? correlationId,
        CancellationToken ct)
    {
        var masked = WhatsAppSettings.MaskDigits(recipientDigits);

        if (!_settings.IsRecipientAllowed(recipientDigits))
        {
            _logger.LogWarning(
                "WhatsApp send blocked by Test allowlist | Template={Template} Recipient={MaskedRecipient} CorrelationId={CorrelationId}",
                templateName, masked, correlationId);
            return new WhatsAppSendResult(
                false, null, "RECIPIENT_NOT_ALLOWLISTED",
                "Recipient is not in the configured WhatsApp test allowlist.");
        }

        var baseUrl = _settings.GraphApiBaseUrl.TrimEnd('/');
        var url = $"{baseUrl}/{_settings.GraphApiVersion}/{Uri.EscapeDataString(_settings.PhoneNumberId)}/messages";

        using var req = new HttpRequestMessage(HttpMethod.Post, url)
        {
            Content = new StringContent(JsonSerializer.Serialize(payload), Encoding.UTF8, "application/json")
        };
        req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _settings.AccessToken);

        using var timeoutCts = CancellationTokenSource.CreateLinkedTokenSource(ct);
        timeoutCts.CancelAfter(TimeSpan.FromSeconds(Math.Clamp(_settings.TimeoutSeconds, 1, 30)));

        HttpResponseMessage resp;
        try
        {
            // Single attempt ONLY — avoid blind retries on ambiguous POST failures to prevent duplicate messages.
            resp = await _http.SendAsync(req, timeoutCts.Token);
        }
        catch (OperationCanceledException)
        {
            _logger.LogWarning(
                "WhatsApp API request timed out/cancelled | Template={Template} Recipient={MaskedRecipient} CorrelationId={CorrelationId}",
                templateName, masked, correlationId);
            return new WhatsAppSendResult(false, null, "PROVIDER_TIMEOUT", "WhatsApp API request timed out.");
        }
        catch (HttpRequestException ex)
        {
            _logger.LogWarning(
                "WhatsApp API network error ({ErrorType}) | Template={Template} Recipient={MaskedRecipient} CorrelationId={CorrelationId}",
                ex.GetType().Name, templateName, masked, correlationId);
            return new WhatsAppSendResult(false, null, "NETWORK_ERROR", "Unable to reach WhatsApp Cloud API.");
        }

        using (resp)
        {
            var body = await resp.Content.ReadAsStringAsync(ct);
            var statusCode = (int)resp.StatusCode;

            if (resp.IsSuccessStatusCode)
            {
                var msgId = TryExtractMessageId(body);
                _logger.LogInformation(
                    "WhatsApp message accepted (not yet delivery-confirmed) | Template={Template} Recipient={MaskedRecipient} MessageId={MessageId} Status={StatusCode} CorrelationId={CorrelationId}",
                    templateName, masked, msgId, statusCode, correlationId);
                return new WhatsAppSendResult(true, msgId, null, null, statusCode);
            }

            int? retryAfterSeconds = null;
            if (resp.Headers.RetryAfter?.Delta is TimeSpan delta)
            {
                retryAfterSeconds = (int)Math.Ceiling(delta.TotalSeconds);
            }

            var (metaCode, metaType) = TryExtractMetaError(body);
            var errorCategory = statusCode switch
            {
                400 => "META_BAD_REQUEST",
                401 => "META_UNAUTHORIZED",
                403 => "META_FORBIDDEN",
                429 => "META_RATE_LIMITED",
                >= 500 => "META_SERVER_ERROR",
                _ => "META_HTTP_ERROR"
            };

            // Redacted structured log ONLY — never log OTPs, tokens, or full response/request bodies containing PII.
            _logger.LogWarning(
                "WhatsApp API rejected message | Template={Template} Recipient={MaskedRecipient} Status={StatusCode} Category={Category} MetaCode={MetaCode} MetaType={MetaType} RetryAfter={RetryAfter} CorrelationId={CorrelationId}",
                templateName, masked, statusCode, errorCategory, metaCode, metaType, retryAfterSeconds, correlationId);

            return new WhatsAppSendResult(
                false,
                null,
                errorCategory,
                $"WhatsApp Cloud API returned HTTP {statusCode} ({metaCode ?? errorCategory}).",
                statusCode,
                retryAfterSeconds);
        }
    }

    private static string SanitizeTemplateParam(string? raw, int maxLen, string fallback)
    {
        if (string.IsNullOrWhiteSpace(raw)) return fallback;
        // Meta template text parameters must not contain newlines, tabs, or >4 consecutive spaces.
        var singleLine = raw.Replace("\r", " ").Replace("\n", " ").Replace("\t", " ").Trim();
        while (singleLine.Contains("  ", StringComparison.Ordinal))
        {
            singleLine = singleLine.Replace("  ", " ", StringComparison.Ordinal);
        }
        return singleLine.Length > maxLen ? singleLine[..maxLen] : singleLine;
    }

    private static string? TryExtractMessageId(string json)
    {
        try
        {
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.TryGetProperty("messages", out var msgs) &&
                msgs.ValueKind == JsonValueKind.Array &&
                msgs.GetArrayLength() > 0 &&
                msgs[0].TryGetProperty("id", out var idEl))
            {
                return idEl.GetString();
            }
        }
        catch
        {
            // ignore parse errors
        }
        return null;
    }

    private static (string? Code, string? Type) TryExtractMetaError(string json)
    {
        try
        {
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.TryGetProperty("error", out var err))
            {
                string? code = err.TryGetProperty("code", out var c) ? c.ToString() : null;
                string? type = err.TryGetProperty("type", out var t) ? t.GetString() : null;
                return (code, type);
            }
        }
        catch
        {
            // ignore parse errors
        }
        return (null, null);
    }
}
