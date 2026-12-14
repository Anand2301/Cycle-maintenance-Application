using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using Npgsql;

namespace CycleMaintenance.Features.Authentication.ResetPassword;

public class ResetPasswordEndpoint
    : Endpoint<ResetPasswordRequest, ResetPasswordResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly IPasswordHasher _passwordHasher;
    private readonly ILogger<ResetPasswordEndpoint> _logger;

    public ResetPasswordEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        IPasswordHasher passwordHasher,
        ILogger<ResetPasswordEndpoint> logger)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _passwordHasher = passwordHasher;
        _logger = logger;
    }

    public override void Configure()
    {
        Post("/api/auth/reset-password/{token}");
        AllowAnonymous();
        Options(x => x.RequireRateLimiting("PasswordResetPolicy"));
    }

    public override async Task HandleAsync(
        ResetPasswordRequest req,
        CancellationToken ct)
    {
        if (!PasswordResetTokenHelper.TryComputeTokenHash(req.Token, out var tokenHash))
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidToken,
                "Invalid password reset token.",
                "token",
                ErrorCodes.InvalidToken,
                "Invalid password reset token.",
                ct);
            return;
        }

        try
        {
            using var connection = _dbConnectionFactory.CreateConnection();
            if (connection is not NpgsqlConnection dbConnection)
            {
                throw new InvalidOperationException("Expected an Npgsql database connection.");
            }

            await dbConnection.OpenAsync(ct);
            await using var transaction = await dbConnection.BeginTransactionAsync(ct);

            try
            {
                // 1. Resolve token and user identity without acquiring locks yet.
                const string lookupSql = """
                    SELECT Id, UserId
                    FROM UserTokens
                    WHERE TokenHash = @TokenHash
                      AND TokenType = @TokenType;
                    """;

                var tokenLookup = await dbConnection.QuerySingleOrDefaultAsync<ResetTokenLookup>(
                    new CommandDefinition(
                        lookupSql,
                        new
                        {
                            TokenHash = tokenHash,
                            TokenType = PasswordResetTokenHelper.TokenType
                        },
                        transaction: transaction,
                        cancellationToken: ct));

                if (tokenLookup is null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status400BadRequest,
                        ErrorCodes.InvalidToken,
                        "Invalid password reset token.",
                        "token",
                        ErrorCodes.InvalidToken,
                        "Invalid password reset token.",
                        ct);
                    return;
                }

                // 2. Lock Users row first (consistent with administrative deactivation lock order).
                const string lockUserSql = """
                    SELECT Id, IsActive, DeletedAt
                    FROM Users
                    WHERE Id = @UserId
                    FOR UPDATE;
                    """;

                var userRow = await dbConnection.QuerySingleOrDefaultAsync<LockedUserRow>(
                    new CommandDefinition(
                        lockUserSql,
                        new { tokenLookup.UserId },
                        transaction: transaction,
                        cancellationToken: ct));

                // 3. Lock UserTokens row second.
                const string findTokenSql = """
                    SELECT
                        Id,
                        UserId,
                        ExpiresAt,
                        UsedAt
                    FROM UserTokens
                    WHERE Id = @TokenId
                    FOR UPDATE;
                    """;

                var tokenRecord = await dbConnection.QuerySingleOrDefaultAsync<ResetTokenRecord>(
                    new CommandDefinition(
                        findTokenSql,
                        new { TokenId = tokenLookup.Id },
                        transaction: transaction,
                        cancellationToken: ct));

                // 4. Revalidate user eligibility and token validity after acquiring locks.
                if (userRow is null || !userRow.IsActive || userRow.DeletedAt.HasValue || tokenRecord is null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status400BadRequest,
                        ErrorCodes.InvalidToken,
                        "Invalid password reset token.",
                        "token",
                        ErrorCodes.InvalidToken,
                        "Invalid password reset token.",
                        ct);
                    return;
                }

                if (tokenRecord.UsedAt.HasValue)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status400BadRequest,
                        ErrorCodes.TokenAlreadyUsed,
                        "This password reset token has already been used.",
                        "token",
                        ErrorCodes.TokenAlreadyUsed,
                        "This password reset token has already been used.",
                        ct);
                    return;
                }

                var nowUtc = DateTime.UtcNow;
                if (tokenRecord.ExpiresAt <= nowUtc)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status400BadRequest,
                        ErrorCodes.TokenExpired,
                        "This password reset token has expired.",
                        "token",
                        ErrorCodes.TokenExpired,
                        "This password reset token has expired.",
                        ct);
                    return;
                }

                var passwordHash = _passwordHasher.HashPassword(req.NewPassword);

                const string updateUserSql = """
                    UPDATE Users
                    SET
                        PasswordHash = @PasswordHash,
                        TokenVersion = TokenVersion + 1,
                        UpdatedAt = @NowUtc
                    WHERE Id = @UserId
                      AND IsActive = TRUE
                      AND DeletedAt IS NULL;
                    """;

                var usersUpdated = await dbConnection.ExecuteAsync(
                    updateUserSql,
                    new
                    {
                        PasswordHash = passwordHash,
                        NowUtc = nowUtc,
                        UserId = tokenRecord.UserId
                    },
                    transaction);

                if (usersUpdated != 1)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status400BadRequest,
                        ErrorCodes.InvalidToken,
                        "Invalid password reset token.",
                        "token",
                        ErrorCodes.InvalidToken,
                        "Invalid password reset token.",
                        ct);
                    return;
                }

                const string consumeTokenSql = """
                    UPDATE UserTokens
                    SET UsedAt = @NowUtc
                    WHERE Id = @TokenId
                      AND UsedAt IS NULL;
                    """;

                var tokensUpdated = await dbConnection.ExecuteAsync(
                    consumeTokenSql,
                    new
                    {
                        NowUtc = nowUtc,
                        TokenId = tokenRecord.Id
                    },
                    transaction);

                if (tokensUpdated != 1)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status400BadRequest,
                        ErrorCodes.TokenAlreadyUsed,
                        "This password reset token has already been used.",
                        "token",
                        ErrorCodes.TokenAlreadyUsed,
                        "This password reset token has already been used.",
                        ct);
                    return;
                }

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
            _logger.LogError(ex, "Failed to reset password.");
            var (statusCode, code, message, details) = DatabaseExceptionMapper.Map(ex);
            await this.SendErrorAsync(statusCode, code, message, details, ct);
            return;
        }

        await Send.OkAsync(
            new ResetPasswordResponse
            {
                Message = "Password has been reset successfully."
            },
            ct);
    }

    private sealed class ResetTokenLookup
    {
        public Guid Id { get; set; }
        public Guid UserId { get; set; }
    }

    private sealed class LockedUserRow
    {
        public Guid Id { get; set; }
        public bool IsActive { get; set; }
        public DateTime? DeletedAt { get; set; }
    }

    private sealed class ResetTokenRecord
    {
        public Guid Id { get; set; }
        public Guid UserId { get; set; }
        public DateTime ExpiresAt { get; set; }
        public DateTime? UsedAt { get; set; }
    }
}
