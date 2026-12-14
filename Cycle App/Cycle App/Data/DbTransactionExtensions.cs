using Dapper;
using Npgsql;

namespace Cycle_App.Data;

public static class DbTransactionExtensions
{
    public static async Task<NpgsqlTransaction> BeginTransactionWithActorAsync(
        this NpgsqlConnection connection,
        Guid actorUserId,
        CancellationToken ct = default)
    {
        var transaction = await connection.BeginTransactionAsync(ct);
        try
        {
            await transaction.SetActorAsync(actorUserId, ct);
            return transaction;
        }
        catch
        {
            await transaction.RollbackAsync(CancellationToken.None);
            await transaction.DisposeAsync();
            throw;
        }
    }

    public static async Task SetActorAsync(
        this NpgsqlTransaction transaction,
        Guid actorUserId,
        CancellationToken ct = default)
    {
        if (actorUserId == Guid.Empty)
        {
            throw new ArgumentException("Actor user ID must be a non-empty GUID.", nameof(actorUserId));
        }

        var connection = transaction.Connection
            ?? throw new InvalidOperationException("Transaction is not associated with an open connection.");

        const string sql = "SELECT set_config('app.current_user_id', @ActorUserId, true);";
        await connection.ExecuteAsync(
            new CommandDefinition(
                sql,
                new { ActorUserId = actorUserId.ToString() },
                transaction: transaction,
                cancellationToken: ct));
    }
}
