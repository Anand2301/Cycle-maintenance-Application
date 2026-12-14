using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Email;
using Dapper;
using FastEndpoints;
using Microsoft.Extensions.Options;
using Npgsql;

namespace CycleMaintenance.Features.Authentication.ForgotPassword;

public class ForgotPasswordEndpoint
    : Endpoint<ForgotPasswordRequest, ForgotPasswordResponse>
{
    private const int TokenExpirationMinutes = 60;
    private const string GenericSuccessMessage =
        "If an account exists with this email address, password reset instructions will be sent.";

    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly IEmailService _emailService;
    private readonly FrontendSettings _frontendSettings;
    private readonly ILogger<ForgotPasswordEndpoint> _logger;

    public ForgotPasswordEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        IEmailService emailService,
        IOptions<FrontendSettings> frontendSettings,
        ILogger<ForgotPasswordEndpoint> logger)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _emailService = emailService;
        _frontendSettings = frontendSettings.Value;
        _logger = logger;
    }

    public override void Configure()
    {
        Post("/api/auth/forgot-password");
        AllowAnonymous();
        Options(x => x.RequireRateLimiting("PasswordResetPolicy"));
    }

    public override async Task HandleAsync(
        ForgotPasswordRequest req,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(_frontendSettings.BaseUrl))
        {
            _logger.LogError("Frontend:BaseUrl configuration is missing.");
            await this.SendErrorAsync(
                StatusCodes.Status500InternalServerError,
                ErrorCodes.ConfigurationError,
                "An unexpected error occurred. Please try again later.",
                ct: ct);
            return;
        }

        UserRecord? user;
        string? rawToken = null;

        try
        {
            using var connection = _dbConnectionFactory.CreateConnection();
            if (connection is not NpgsqlConnection dbConnection)
            {
                throw new InvalidOperationException("Expected an Npgsql database connection.");
            }

            await dbConnection.OpenAsync(ct);

            const string findUserSql = """
                SELECT
                    Id,
                    FirstName,
                    Email,
                    IsActive
                FROM Users
                WHERE Email IS NOT NULL
                  AND DeletedAt IS NULL
                  AND LOWER(TRIM(Email)) = LOWER(TRIM(@Email))
                ORDER BY IsActive DESC, CreatedAt DESC
                LIMIT 1;
                """;

            user = await dbConnection.QueryFirstOrDefaultAsync<UserRecord>(
                findUserSql,
                new { Email = req.Email.Trim() });

            if (user is null || !user.IsActive || string.IsNullOrWhiteSpace(user.Email))
            {
                await Send.OkAsync(
                    new ForgotPasswordResponse { Message = GenericSuccessMessage },
                    ct);
                return;
            }

            var (generatedRawToken, tokenHash) = PasswordResetTokenHelper.GenerateToken();
            rawToken = generatedRawToken;

            var nowUtc = DateTime.UtcNow;
            var expiresAtUtc = nowUtc.AddMinutes(TokenExpirationMinutes);

            await using var transaction = await dbConnection.BeginTransactionAsync(ct);
            try
            {
                // Invalidate any prior unused PasswordReset tokens for this user without touching AccountActivation tokens.
                const string invalidateSql = """
                    UPDATE UserTokens
                    SET UsedAt = @NowUtc
                    WHERE UserId = @UserId
                      AND TokenType = @TokenType
                      AND UsedAt IS NULL;
                    """;

                await dbConnection.ExecuteAsync(
                    invalidateSql,
                    new
                    {
                        NowUtc = nowUtc,
                        UserId = user.Id,
                        TokenType = PasswordResetTokenHelper.TokenType
                    },
                    transaction);

                const string insertSql = """
                    INSERT INTO UserTokens
                    (
                        UserId,
                        TokenHash,
                        TokenType,
                        ExpiresAt,
                        CreatedAt
                    )
                    VALUES
                    (
                        @UserId,
                        @TokenHash,
                        @TokenType,
                        @ExpiresAt,
                        @CreatedAt
                    );
                    """;

                await dbConnection.ExecuteAsync(
                    insertSql,
                    new
                    {
                        UserId = user.Id,
                        TokenHash = tokenHash,
                        TokenType = PasswordResetTokenHelper.TokenType,
                        ExpiresAt = expiresAtUtc,
                        CreatedAt = nowUtc
                    },
                    transaction);

                await transaction.CommitAsync(ct);
            }
            catch
            {
                await transaction.RollbackAsync(ct);
                throw;
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to process forgot-password database operation.");
            var (statusCode, code, message, details) = DatabaseExceptionMapper.Map(ex);
            await this.SendErrorAsync(statusCode, code, message, details, ct);
            return;
        }

        try
        {
            var baseUrl = _frontendSettings.BaseUrl.TrimEnd('/');
            var resetUrl = $"{baseUrl}/resetpassword/{rawToken}";

            await _emailService.SendPasswordResetEmailAsync(
                user.Email!,
                user.FirstName,
                resetUrl,
                TokenExpirationMinutes,
                ct);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to send password reset email for user {UserId}.", user.Id);
            await this.SendErrorAsync(
                StatusCodes.Status500InternalServerError,
                ErrorCodes.EmailDeliveryFailed,
                "Unable to send password reset email at this time. Please try again later.",
                ct: ct);
            return;
        }

        await Send.OkAsync(
            new ForgotPasswordResponse { Message = GenericSuccessMessage },
            ct);
    }

    private sealed class UserRecord
    {
        public Guid Id { get; set; }
        public string FirstName { get; set; } = string.Empty;
        public string? Email { get; set; }
        public bool IsActive { get; set; }
    }
}
