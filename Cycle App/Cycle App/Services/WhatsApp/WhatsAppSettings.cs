using System.Text.RegularExpressions;

namespace Cycle_App.Services.WhatsApp;

public sealed class WhatsAppSettings
{
    public const string SectionName = "WhatsApp";

    public bool Enabled { get; set; } = false;
    public string Mode { get; set; } = "Disabled"; // Disabled | Test | Production
    public string GraphApiVersion { get; set; } = "v23.0";
    public string GraphApiBaseUrl { get; set; } = "https://graph.facebook.com";
    public string PhoneNumberId { get; set; } = string.Empty;
    public string AccessToken { get; set; } = string.Empty;
    public string WorkshopPhoneNumber { get; set; } = string.Empty;
    public string ServiceCenterNumber { get; set; } = string.Empty; // legacy key preserved
    public string InquiryTemplateName { get; set; } = "workshop_service_inquiry";
    public string InquiryTemplateLanguage { get; set; } = "en_US";
    public string OtpTemplateName { get; set; } = "customer_login_otp";
    public string OtpTemplateLanguage { get; set; } = "en_US";
    public bool OtpTemplateHasCopyButton { get; set; } = true;
    public List<string> TestRecipientAllowlist { get; set; } = [];
    public int TimeoutSeconds { get; set; } = 10;

    public bool IsActiveMode =>
        Enabled &&
        (string.Equals(Mode, "Test", StringComparison.OrdinalIgnoreCase) ||
         string.Equals(Mode, "Production", StringComparison.OrdinalIgnoreCase));

    public bool IsTestMode => string.Equals(Mode, "Test", StringComparison.OrdinalIgnoreCase);

    public void Validate()
    {
        if (!Enabled)
        {
            return;
        }

        if (!string.Equals(Mode, "Test", StringComparison.OrdinalIgnoreCase) &&
            !string.Equals(Mode, "Production", StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException(
                $"WhatsApp:Enabled is true, but WhatsApp:Mode '{Mode}' is invalid. Expected 'Test' or 'Production'.");
        }

        if (!Regex.IsMatch(GraphApiVersion ?? string.Empty, @"^v\d+\.\d+$"))
        {
            throw new InvalidOperationException(
                $"Invalid WhatsApp:GraphApiVersion '{GraphApiVersion}'. Expected format like 'v23.0'.");
        }

        if (!Uri.TryCreate(GraphApiBaseUrl, UriKind.Absolute, out var baseUri) ||
            !string.Equals(baseUri.Scheme, Uri.UriSchemeHttps, StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException(
                "WhatsApp:GraphApiBaseUrl must be a valid HTTPS URL.");
        }

        if (string.IsNullOrWhiteSpace(PhoneNumberId))
        {
            throw new InvalidOperationException("WhatsApp:PhoneNumberId is required when WhatsApp is enabled.");
        }

        if (string.IsNullOrWhiteSpace(AccessToken))
        {
            throw new InvalidOperationException("WhatsApp:AccessToken is required when WhatsApp is enabled.");
        }

        if (NormalizeRecipientDigits(WorkshopPhoneNumber) is null)
        {
            throw new InvalidOperationException(
                "WhatsApp:WorkshopPhoneNumber is required and must be a valid international phone number when WhatsApp is enabled.");
        }

        if (string.IsNullOrWhiteSpace(InquiryTemplateName) || string.IsNullOrWhiteSpace(OtpTemplateName))
        {
            throw new InvalidOperationException(
                "WhatsApp:InquiryTemplateName and WhatsApp:OtpTemplateName are required when WhatsApp is enabled.");
        }

        if (TimeoutSeconds < 1 || TimeoutSeconds > 30)
        {
            throw new InvalidOperationException(
                $"Invalid WhatsApp:TimeoutSeconds '{TimeoutSeconds}'. Expected 1 to 30.");
        }

        if (IsTestMode)
        {
            var normalizedAllowlist = GetNormalizedAllowlist();
            if (normalizedAllowlist.Count == 0)
            {
                throw new InvalidOperationException(
                    "WhatsApp:TestRecipientAllowlist must contain at least one verified test recipient when Mode is 'Test'.");
            }
        }
    }

    public HashSet<string> GetNormalizedAllowlist()
    {
        var set = new HashSet<string>(StringComparer.Ordinal);
        foreach (var entry in TestRecipientAllowlist ?? [])
        {
            var normalized = NormalizeRecipientDigits(entry);
            if (normalized is not null)
            {
                set.Add(normalized);
            }
        }
        return set;
    }

    public bool IsRecipientAllowed(string normalizedDigits)
    {
        if (!IsTestMode) return true;
        return GetNormalizedAllowlist().Contains(normalizedDigits);
    }

    /// <summary>
    /// Normalizes a phone number into Meta Cloud API digits-only international format (no leading '+').
    /// 10-digit numbers default to India (+91). Returns null for invalid lengths.
    /// </summary>
    public static string? NormalizeRecipientDigits(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        var digits = new string(raw.Where(char.IsDigit).ToArray());
        if (digits.Length == 10) return "91" + digits;
        if (digits.Length >= 7 && digits.Length <= 15) return digits;
        return null;
    }

    public static string MaskDigits(string digits)
    {
        if (string.IsNullOrEmpty(digits) || digits.Length <= 6) return "******";
        return digits[..2] + new string('*', digits.Length - 6) + digits[^4..];
    }
}
