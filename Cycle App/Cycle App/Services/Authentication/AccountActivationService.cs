using System.Security.Cryptography;
using Cycle_App.Data;
using Dapper;
using Npgsql;

namespace CycleMaintenance.Services.Authentication;

public class AccountActivationService : IAccountActivationService
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public AccountActivationService(
        IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public async Task<string> CreateActivationTokenAsync(
        Guid userId,
        CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);
        var token = await CreateActivationTokenAsync(connection, transaction, userId, ct);
        await transaction.CommitAsync(ct);
        return token;
    }

    public async Task<string> CreateActivationTokenAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        Guid userId,
        CancellationToken ct)
    {
        var tokenBytes = RandomNumberGenerator.GetBytes(32);
        var token = Convert.ToBase64String(tokenBytes);
        var tokenHash = Convert.ToBase64String(SHA256.HashData(tokenBytes));

        const string sql = """
            INSERT INTO UserTokens
            (
                UserId,
                TokenHash,
                TokenType,
                ExpiresAt
            )
            VALUES
            (
                @UserId,
                @TokenHash,
                @TokenType,
                @ExpiresAt
            );
            """;

        await connection.ExecuteAsync(
            new CommandDefinition(
                sql,
                new
                {
                    UserId = userId,
                    TokenHash = tokenHash,
                    TokenType = "AccountActivation",
                    ExpiresAt = DateTime.UtcNow.AddHours(24)
                },
                transaction: transaction,
                cancellationToken: ct));

        return token;
    }
}
