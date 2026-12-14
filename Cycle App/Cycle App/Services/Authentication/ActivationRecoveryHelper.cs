using System.Net;
using Cycle_App.Data;
using CycleMaintenance.Services.Email;
using Dapper;
using Npgsql;

namespace CycleMaintenance.Services.Authentication;

public static class ActivationRecoveryHelper
{
    public static bool TryBuildActivationBaseUrl(FrontendSettings settings, out string? activationUrl)
    {
        activationUrl = null;

        if (!string.IsNullOrWhiteSpace(settings.ActivationBaseUrl))
        {
            if (Uri.TryCreate(settings.ActivationBaseUrl.Trim(), UriKind.Absolute, out var explicitUri) &&
                (explicitUri.Scheme == Uri.UriSchemeHttp || explicitUri.Scheme == Uri.UriSchemeHttps))
            {
                activationUrl = explicitUri.ToString().TrimEnd('/');
                return true;
            }
            return false;
        }

        if (string.IsNullOrWhiteSpace(settings.BaseUrl) || string.IsNullOrWhiteSpace(settings.ActivationPath))
        {
            return false;
        }

        if (!Uri.TryCreate(settings.BaseUrl.Trim(), UriKind.Absolute, out var baseUri) ||
            (baseUri.Scheme != Uri.UriSchemeHttp && baseUri.Scheme != Uri.UriSchemeHttps))
        {
            return false;
        }

        var path = settings.ActivationPath.Trim();
        if (!path.StartsWith('/'))
        {
            path = "/" + path;
        }

        activationUrl = baseUri.ToString().TrimEnd('/') + path;
        return true;
    }

    public sealed record IssuancePolicyCheckResult(bool Allowed, string? Reason);

    public static async Task<IssuancePolicyCheckResult> CheckIssuancePolicyAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        Guid userId,
        ActivationPolicySettings policy,
        CancellationToken ct)
    {
        var cooldownMinutes = Math.Max(0, policy.CooldownMinutes);
        var maxPer24Hours = Math.Max(1, policy.MaxPer24Hours);
        var nowUtc = DateTime.UtcNow;

        const string sql = """
            SELECT
                MAX(CreatedAt) AS LastIssuedAt,
                COUNT(*) FILTER (WHERE CreatedAt >= @WindowStart) AS Count24h
            FROM UserTokens
            WHERE UserId = @UserId
              AND TokenType = 'AccountActivation';
            """;

        var stats = await connection.QuerySingleAsync<ActivationStatsRow>(
            new CommandDefinition(
                sql,
                new
                {
                    UserId = userId,
                    WindowStart = nowUtc.AddHours(-24)
                },
                transaction: transaction,
                cancellationToken: ct));

        if (cooldownMinutes > 0 &&
            stats.LastIssuedAt.HasValue &&
            stats.LastIssuedAt.Value > nowUtc.AddMinutes(-cooldownMinutes))
        {
            return new IssuancePolicyCheckResult(
                false,
                "Activation email was recently sent. Please wait before requesting another.");
        }

        if (stats.Count24h >= maxPer24Hours)
        {
            return new IssuancePolicyCheckResult(
                false,
                "Maximum activation resend attempts reached for the last 24 hours.");
        }

        return new IssuancePolicyCheckResult(true, null);
    }

    public static async Task<bool> TrySendActivationEmailAsync(
        IEmailService emailService,
        ILogger logger,
        Guid userId,
        string email,
        string firstName,
        string activationBaseUrl,
        string rawToken,
        CancellationToken ct)
    {
        var activationUrl = $"{activationBaseUrl}?token={Uri.EscapeDataString(rawToken)}";
        var encodedName = WebUtility.HtmlEncode(firstName);
        var encodedUrl = WebUtility.HtmlEncode(activationUrl);

        var htmlBody = $"""
            <p>Hello {encodedName},</p>
            <p>A new activation link has been generated for your Cycle Maintenance account.</p>
            <p><a href="{encodedUrl}">Activate your account</a> (expires in 24 hours).</p>
            """;

        var plainBody = $"Hello {firstName},\n\nActivate your Cycle Maintenance account (expires in 24 hours): {activationUrl}\n";

        try
        {
            await emailService.SendEmailAsync(
                email,
                "Activate your Cycle Maintenance account",
                htmlBody,
                plainBody,
                ct);
            return true;
        }
        catch (OperationCanceledException)
        {
            throw;
        }
        catch (Exception ex)
        {
            logger.LogWarning(
                ex,
                "Activation token committed for user {UserId}, but email delivery failed.",
                userId);
            return false;
        }
    }

    private sealed class ActivationStatsRow
    {
        public DateTime? LastIssuedAt { get; set; }
        public int Count24h { get; set; }
    }
}
