namespace CycleMaintenance.Services.Email;

/// <summary>
/// Reusable email-sending abstraction for transactional notifications.
/// </summary>
public interface IEmailService
{
    Task SendEmailAsync(
        string toEmail,
        string subject,
        string htmlBody,
        string? plainTextBody = null,
        CancellationToken ct = default);

    Task SendPasswordResetEmailAsync(
        string toEmail,
        string firstName,
        string resetUrl,
        int expirationMinutes,
        CancellationToken ct = default);
}
