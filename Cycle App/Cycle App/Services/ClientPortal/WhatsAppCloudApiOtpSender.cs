using Cycle_App.Services.WhatsApp;

namespace CycleMaintenance.Services.ClientPortal;

/// <summary>
/// Meta WhatsApp Cloud API implementation of ICustomerOtpSender.
/// Enables ONLY the WhatsApp channel when configured; SMS remains honestly disabled
/// until a dedicated SMS provider is configured.
/// </summary>
public sealed class WhatsAppCloudApiOtpSender : ICustomerOtpSender
{
    private readonly IWhatsAppCloudApiClient _client;

    public WhatsAppCloudApiOtpSender(IWhatsAppCloudApiClient client)
    {
        _client = client;
    }

    public bool IsConfigured => _client.IsConfigured;
    public string ProviderName => $"MetaWhatsAppCloudApi({_client.Mode})";

    public bool IsChannelConfigured(string channel) =>
        string.Equals(channel, "WhatsApp", StringComparison.OrdinalIgnoreCase) && _client.IsConfigured;

    public Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
        string maskedPhone,
        string normalizedPhone,
        string otpCode,
        CancellationToken ct)
        => SendOtpAsync("WhatsApp", maskedPhone, normalizedPhone, otpCode, ct);

    public async Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
        string channel,
        string maskedPhone,
        string normalizedPhone,
        string otpCode,
        CancellationToken ct)
    {
        if (!string.Equals(channel, "WhatsApp", StringComparison.OrdinalIgnoreCase))
        {
            return (false, null, $"OTP delivery service ({channel}) is not configured. Please contact the workshop.");
        }

        var result = await _client.SendOtpAsync(
            normalizedPhone,
            otpCode,
            Guid.NewGuid().ToString("N"),
            ct);

        return (result.Accepted, result.ProviderMessageId, result.ErrorMessage);
    }
}
