using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using Microsoft.Extensions.Options;

namespace CycleMaintenance.Features.Authentication.Login;

public class LoginEndpoint
    : Endpoint<LoginRequest, LoginResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IJwtService _jwtService;
    private readonly JwtSettings _jwtSettings;

    public LoginEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        IPasswordHasher passwordHasher,
        IJwtService jwtService,
        IOptions<JwtSettings> jwtSettings)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _passwordHasher = passwordHasher;
        _jwtService = jwtService;
        _jwtSettings = jwtSettings.Value;
    }

    public override void Configure()
    {
        Post("/api/auth/login");
        AllowAnonymous();
    }

    public override async Task HandleAsync(
        LoginRequest req,
        CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        // 1. Find user by email or phone number with FOR SHARE so concurrent password resets or role updates
        //    cannot commit between credential verification and TokenVersion/role retrieval.
        const string sql = """
            SELECT
                Id,
                FirstName,
                LastName,
                Email,
                PhoneNumber,
                PasswordHash,
                IsActive,
                TokenVersion
            FROM Users
            WHERE DeletedAt IS NULL
              AND (
                  LOWER(TRIM(Email)) = LOWER(TRIM(@Login))
                  OR PhoneNumber = @Login
              )
            FOR SHARE;
            """;

        var user = await connection.QuerySingleOrDefaultAsync<UserLoginRecord>(
            new CommandDefinition(
                sql,
                new { req.Login },
                transaction: transaction,
                cancellationToken: ct));

        // 2. Don't reveal whether the email exists.
        if (user is null)
        {
            await this.SendErrorAsync(
                StatusCodes.Status401Unauthorized,
                ErrorCodes.InvalidCredentials,
                "Invalid login credentials.",
                ct: ct);
            return;
        }

        // 3. Check whether the account has been activated.
        if (!user.IsActive)
        {
            await this.SendErrorAsync(
                StatusCodes.Status401Unauthorized,
                ErrorCodes.InvalidCredentials,
                "Invalid login credentials.",
                ct: ct);
            return;
        }

        // 4. Verify the password using Argon2id.
        if (string.IsNullOrWhiteSpace(user.PasswordHash) ||
            !_passwordHasher.VerifyPassword(
                req.Password,
                user.PasswordHash))
        {
            await this.SendErrorAsync(
                StatusCodes.Status401Unauthorized,
                ErrorCodes.InvalidCredentials,
                "Invalid login credentials.",
                ct: ct);
            return;
        }

        // 5. Get the user's roles.
        const string roleSql = """
            SELECT
                r.Id,
                r.Name
            FROM UserRoles ur
            INNER JOIN Roles r
                ON ur.RoleId = r.Id
            WHERE ur.UserId = @UserId
              AND r.IsActive = TRUE
            ORDER BY r.Name;
            """;

        var roles = (
            await connection.QueryAsync<RoleResponse>(
                new CommandDefinition(
                    roleSql,
                    new { UserId = user.Id },
                    transaction: transaction,
                    cancellationToken: ct))
        ).ToList();

        const string groupSql = """
            SELECT
                r.Id,
                r.Name
            FROM UserGroups ur
            INNER JOIN Groups r
                ON ur.GroupId = r.Id
            WHERE ur.UserId = @UserId
              AND r.IsActive = TRUE
            ORDER BY r.Name;
            """;

        var groups = (
            await connection.QueryAsync<RoleResponse>(
                new CommandDefinition(
                    groupSql,
                    new { UserId = user.Id },
                    transaction: transaction,
                    cancellationToken: ct))
        ).ToList();

        await transaction.CommitAsync(ct);

        // 6. Calculate the token expiration time.
        var expiresAt = DateTime.UtcNow.AddMinutes(_jwtSettings.ExpirationMinutes);

        var expiresAtIst = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(expiresAt, "India Standard Time");

        // 7. Generate the JWT.
        var accessToken = _jwtService.GenerateToken(
            user.Id,
            user.Email,
            user.FirstName,
            roles.Select(r => r.Name),
            user.TokenVersion);

        // 8. Return the access token and user information.
        await Send.OkAsync(
            new LoginResponse
            {
                AccessToken = accessToken,
                ExpiresAt = expiresAtIst,
                UserId = user.Id,
                FirstName = user.FirstName,
                Email = user.Email,
                Roles = roles,
                Groups = groups
            },
            ct);
    }

    private class UserLoginRecord
    {
        public Guid Id { get; set; }

        public string FirstName { get; set; } = string.Empty;

        public string? LastName { get; set; }

        public string? Email { get; set; }

        public string PhoneNumber { get; set; } = string.Empty;

        public string? PasswordHash { get; set; }

        public bool IsActive { get; set; }

        public int TokenVersion { get; set; }
    }
}