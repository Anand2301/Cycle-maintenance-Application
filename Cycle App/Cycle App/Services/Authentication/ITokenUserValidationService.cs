using System.Security.Claims;

namespace CycleMaintenance.Services.Authentication;

public enum TokenValidationOutcome
{
    Valid,
    Unauthorized,
    Unavailable
}

public sealed record TokenValidationCheckResult(
    TokenValidationOutcome Outcome,
    string? FailureReason = null);

/// <summary>
/// Validates that a cryptographically verified JWT principal corresponds to an active,
/// non-deleted user whose current active database roles match the token's role claims.
/// </summary>
public interface ITokenUserValidationService
{
    Task<TokenValidationCheckResult> ValidateAsync(
        ClaimsPrincipal? principal,
        CancellationToken ct = default);
}
