using System.Globalization;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Cycle_App.Data;
using Dapper;

namespace CycleMaintenance.Services.Authentication;

public sealed class TokenUserValidationService : ITokenUserValidationService
{
    public const string ValidationUnavailableItemKey = "Auth.TokenValidationUnavailable";

    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ILogger<TokenUserValidationService> _logger;

    public TokenUserValidationService(
        IDbConnectionFactory dbConnectionFactory,
        ILogger<TokenUserValidationService> logger)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _logger = logger;
    }

    public async Task<TokenValidationCheckResult> ValidateAsync(
        ClaimsPrincipal? principal,
        CancellationToken ct = default)
    {
        if (principal is null)
        {
            return new TokenValidationCheckResult(
                TokenValidationOutcome.Unauthorized,
                "Missing token principal.");
        }

        var subjectValue =
            principal.FindFirst(ClaimTypes.NameIdentifier)?.Value ??
            principal.FindFirst(JwtRegisteredClaimNames.Sub)?.Value;

        if (!Guid.TryParse(subjectValue, out var userId) || userId == Guid.Empty)
        {
            return new TokenValidationCheckResult(
                TokenValidationOutcome.Unauthorized,
                "Invalid or missing token subject.");
        }

        try
        {
            await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

            const string userSql = """
                SELECT IsActive, DeletedAt, TokenVersion
                FROM Users
                WHERE Id = @UserId;
                """;

            var userState = await connection.QuerySingleOrDefaultAsync<UserAuthStateRow>(
                new CommandDefinition(userSql, new { UserId = userId }, cancellationToken: ct));

            if (userState is null || !userState.IsActive || userState.DeletedAt.HasValue)
            {
                return new TokenValidationCheckResult(
                    TokenValidationOutcome.Unauthorized,
                    "User account is inactive, deleted, or missing.");
            }

            var verClaim = principal.FindFirst("ver")?.Value;
            if (!int.TryParse(verClaim, NumberStyles.None, CultureInfo.InvariantCulture, out var tokenVersion) ||
                tokenVersion < 1 ||
                tokenVersion != userState.TokenVersion)
            {
                return new TokenValidationCheckResult(
                    TokenValidationOutcome.Unauthorized,
                    "Token version is missing, malformed, or no longer valid.");
            }

            const string rolesSql = """
                SELECT r.Name
                FROM UserRoles ur
                INNER JOIN Roles r ON r.Id = ur.RoleId
                WHERE ur.UserId = @UserId
                  AND r.IsActive = TRUE;
                """;

            var dbRolesList = await connection.QueryAsync<string>(
                new CommandDefinition(rolesSql, new { UserId = userId }, cancellationToken: ct));

            var dbRoles = new HashSet<string>(
                dbRolesList.Where(r => !string.IsNullOrWhiteSpace(r)).Select(r => r.Trim()),
                StringComparer.OrdinalIgnoreCase);

            var jwtRoles = new HashSet<string>(
                principal.FindAll(ClaimTypes.Role)
                    .Select(c => c.Value)
                    .Where(v => !string.IsNullOrWhiteSpace(v))
                    .Select(v => v.Trim()),
                StringComparer.OrdinalIgnoreCase);

            if (!dbRoles.SetEquals(jwtRoles))
            {
                return new TokenValidationCheckResult(
                    TokenValidationOutcome.Unauthorized,
                    "User role claims no longer match active database roles.");
            }

            return new TokenValidationCheckResult(TokenValidationOutcome.Valid);
        }
        catch (OperationCanceledException)
        {
            throw;
        }
        catch (Exception ex)
        {
            _logger.LogError(
                ex,
                "Fail-closed token validation error for user {UserId}.",
                userId);

            return new TokenValidationCheckResult(
                TokenValidationOutcome.Unavailable,
                "Authentication validation unavailable.");
        }
    }

    private sealed class UserAuthStateRow
    {
        public bool IsActive { get; set; }
        public DateTime? DeletedAt { get; set; }
        public int TokenVersion { get; set; }
    }
}
