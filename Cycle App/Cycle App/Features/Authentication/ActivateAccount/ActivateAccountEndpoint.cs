using System.Security.Cryptography;
using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Authentication.ActivateAccount;

public class ActivateAccountEndpoint
    : Endpoint<ActivateAccountRequest, ActivateAccountResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly IPasswordHasher _passwordHasher;

    public ActivateAccountEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        IPasswordHasher passwordHasher)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _passwordHasher = passwordHasher;
    }

    public override void Configure()
    {
        Post("/api/auth/activate");
        AllowAnonymous();
    }

    public override async Task HandleAsync(
        ActivateAccountRequest req,
        CancellationToken ct)
    {
        byte[] tokenBytes;
        try
        {
            tokenBytes = Convert.FromBase64String(req.Token);
        }
        catch
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidToken,
                "Invalid activation token.",
                "token",
                ErrorCodes.InvalidToken,
                "Invalid activation token.",
                ct);
            return;
        }

        var tokenHash = Convert.ToBase64String(SHA256.HashData(tokenBytes));

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        try
        {
            // 1. Resolve token and user identity without acquiring locks yet.
            const string lookupSql = """
                SELECT Id, UserId
                FROM UserTokens
                WHERE TokenHash = @TokenHash
                  AND TokenType = 'AccountActivation';
                """;

            var tokenLookup = await connection.QuerySingleOrDefaultAsync<ActivationTokenLookup>(
                new CommandDefinition(
                    lookupSql,
                    new { TokenHash = tokenHash },
                    transaction: transaction,
                    cancellationToken: ct));

            if (tokenLookup is null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidToken,
                    "Invalid activation token.",
                    "token",
                    ErrorCodes.InvalidToken,
                    "Invalid activation token.",
                    ct);
                return;
            }

            // 2. Lock Users row first (consistent with administrative deactivation lock order).
            const string lockUserSql = """
                SELECT Id, DeletedAt
                FROM Users
                WHERE Id = @UserId
                FOR UPDATE;
                """;

            var userRow = await connection.QuerySingleOrDefaultAsync<LockedUserRow>(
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

            var tokenRecord = await connection.QuerySingleOrDefaultAsync<ActivationTokenRecord>(
                new CommandDefinition(
                    findTokenSql,
                    new { TokenId = tokenLookup.Id },
                    transaction: transaction,
                    cancellationToken: ct));

            // 4. Revalidate user eligibility and token validity after acquiring locks.
            if (userRow is null || userRow.DeletedAt.HasValue || tokenRecord is null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidToken,
                    "Invalid activation token.",
                    "token",
                    ErrorCodes.InvalidToken,
                    "Invalid activation token.",
                    ct);
                return;
            }

            if (tokenRecord.UsedAt.HasValue)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.TokenAlreadyUsed,
                    "This activation token has already been used.",
                    "token",
                    ErrorCodes.TokenAlreadyUsed,
                    "This activation token has already been used.",
                    ct);
                return;
            }

            if (tokenRecord.ExpiresAt <= DateTime.UtcNow)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.TokenExpired,
                    "This activation token has expired.",
                    "token",
                    ErrorCodes.TokenExpired,
                    "This activation token has expired.",
                    ct);
                return;
            }

            var passwordHash = _passwordHasher.HashPassword(req.NewPassword);

            const string updateUserSql = """
                UPDATE Users
                SET
                    PasswordHash = @PasswordHash,
                    IsActive = TRUE,
                    TokenVersion = TokenVersion + 1,
                    UpdatedAt = NOW()
                WHERE Id = @UserId
                  AND DeletedAt IS NULL
                  AND IsActive = FALSE
                  AND TokenVersion = 1;
                """;

            var usersUpdated = await connection.ExecuteAsync(
                new CommandDefinition(
                    updateUserSql,
                    new { PasswordHash = passwordHash, UserId = tokenRecord.UserId },
                    transaction: transaction,
                    cancellationToken: ct));

            if (usersUpdated != 1)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidToken,
                    "Invalid activation token.",
                    "token",
                    ErrorCodes.InvalidToken,
                    "Invalid activation token.",
                    ct);
                return;
            }

            const string consumeTokenSql = """
                UPDATE UserTokens
                SET UsedAt = NOW()
                WHERE Id = @TokenId
                  AND UsedAt IS NULL;
                """;

            var tokensUpdated = await connection.ExecuteAsync(
                new CommandDefinition(
                    consumeTokenSql,
                    new { TokenId = tokenRecord.Id },
                    transaction: transaction,
                    cancellationToken: ct));

            if (tokensUpdated != 1)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.TokenAlreadyUsed,
                    "This activation token has already been used.",
                    "token",
                    ErrorCodes.TokenAlreadyUsed,
                    "This activation token has already been used.",
                    ct);
                return;
            }

            await transaction.CommitAsync(ct);

            await Send.OkAsync(
                new ActivateAccountResponse
                {
                    Message = "Account activated successfully."
                },
                ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }

    private sealed class ActivationTokenLookup
    {
        public Guid Id { get; set; }
        public Guid UserId { get; set; }
    }

    private sealed class LockedUserRow
    {
        public Guid Id { get; set; }
        public DateTime? DeletedAt { get; set; }
    }

    private sealed class ActivationTokenRecord
    {
        public Guid Id { get; set; }
        public Guid UserId { get; set; }
        public DateTime ExpiresAt { get; set; }
        public DateTime? UsedAt { get; set; }
    }
}
