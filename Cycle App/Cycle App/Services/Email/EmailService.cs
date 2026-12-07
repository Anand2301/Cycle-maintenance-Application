using System.Net;
using MailKit;
using MailKit.Net.Smtp;
using MailKit.Security;
using Microsoft.Extensions.Options;
using MimeKit;

namespace CycleMaintenance.Services.Email;

/// <summary>
/// MailKit-backed SMTP email service configured through <see cref="EmailSettings"/>.
/// </summary>
public class EmailService : IEmailService
{
    private readonly EmailSettings _settings;
    private readonly ILogger<EmailService> _logger;

    public EmailService(
        IOptions<EmailSettings> settings,
        ILogger<EmailService> logger)
    {
        _settings = settings.Value;
        _logger = logger;
    }

    public async Task SendEmailAsync(
        string toEmail,
        string subject,
        string htmlBody,
        string? plainTextBody = null,
        CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(_settings.Host) ||
            string.IsNullOrWhiteSpace(_settings.SenderEmail))
        {
            throw new InvalidOperationException(
                "Email SMTP host or sender email is not configured.");
        }

        var message = new MimeMessage();
        message.From.Add(new MailboxAddress(_settings.SenderName, _settings.SenderEmail));
        message.To.Add(MailboxAddress.Parse(toEmail));
        message.Subject = subject;

        var bodyBuilder = new BodyBuilder
        {
            HtmlBody = htmlBody,
            TextBody = plainTextBody
        };
        message.Body = bodyBuilder.ToMessageBody();

        var socketOptions = ResolveSocketOptions(_settings.UseSsl, _settings.Port);

        using var client = new SmtpClient();
        // Skip the revocation-status check only.
// Certificate chain and hostname validation remain enabled.
client.CheckCertificateRevocation = false;
        try
        {
            await client.ConnectAsync(_settings.Host, _settings.Port, socketOptions, ct);

            if (!string.IsNullOrWhiteSpace(_settings.Username))
            {
                if (string.IsNullOrWhiteSpace(_settings.Password))
                {
                    throw new InvalidOperationException(
                        "Email SMTP password is missing for the configured username.");
                }

                await client.AuthenticateAsync(_settings.Username, _settings.Password, ct);
            }

            await client.SendAsync(new SendRequest(message), ct);
        }
        finally
        {
            if (client.IsConnected)
            {
                await client.DisconnectAsync(quit: true, ct);
            }
        }
    }

    public async Task SendPasswordResetEmailAsync(
        string toEmail,
        string firstName,
        string resetUrl,
        int expirationMinutes,
        CancellationToken ct = default)
    {
        var safeName = WebUtility.HtmlEncode(
            string.IsNullOrWhiteSpace(firstName) ? "there" : firstName.Trim());
        var safeUrl = WebUtility.HtmlEncode(resetUrl);

        var htmlBody = $"""
            <!DOCTYPE html>
            <html lang="en">
            <head>
              <meta charset="utf-8" />
              <meta name="viewport" content="width=device-width, initial-scale=1.0" />
              <title>Reset Your Password</title>
            </head>
            <body style="font-family: Arial, Helvetica, sans-serif; color: #1f2937; line-height: 1.6; margin: 0; padding: 24px; background-color: #f9fafb;">
              <div style="max-width: 560px; margin: 0 auto; background-color: #ffffff; border: 1px solid #e5e7eb; border-radius: 8px; padding: 32px;">
                <h2 style="margin-top: 0; color: #111827;">Password Reset Request</h2>
                <p>Hello {safeName},</p>
                <p>We received a request to reset the password for your Cycle Maintenance account.</p>
                <p style="margin: 28px 0;">
                  <a href="{safeUrl}"
                     style="display: inline-block; background-color: #2563eb; color: #ffffff; text-decoration: none; font-weight: 600; padding: 12px 24px; border-radius: 6px;">
                    Reset Password
                  </a>
                </p>
                <p>If the button above does not work, copy and paste the following link into your browser:</p>
                <p>Contact Service Center</p>
                <p><strong>This link will expire in {expirationMinutes} minutes</strong> and can only be used once.</p>
                <hr style="border: none; border-top: 1px solid #e5e7eb; margin: 24px 0;" />
                <p style="font-size: 13px; color: #6b7280; margin-bottom: 0;">
                  If you did not request a password reset, you can safely ignore this email. Your password will remain unchanged.
                </p>
              </div>
            </body>
            </html>
            """;

        var plainTextBody =
            $"Hello {(string.IsNullOrWhiteSpace(firstName) ? "there" : firstName.Trim())},\n\n" +
            "We received a request to reset the password for your Cycle Maintenance account.\n\n" +
            $"Reset your password using this link (expires in {expirationMinutes} minutes and can only be used once):\n" +
            $"{resetUrl}\n\n" +
            "If you did not request a password reset, you can safely ignore this email.";

        await SendEmailAsync(
            toEmail,
            "Reset Your Password",
            htmlBody,
            plainTextBody,
            ct);

        _logger.LogInformation("Password reset email dispatched via SMTP host {SmtpHost}.", _settings.Host);
    }

    private static SecureSocketOptions ResolveSocketOptions(bool useSsl, int port)
    {
        if (!useSsl)
        {
            return SecureSocketOptions.None;
        }

        return port == 465
            ? SecureSocketOptions.SslOnConnect
            : SecureSocketOptions.StartTlsWhenAvailable;
    }
}
