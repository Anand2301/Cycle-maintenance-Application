using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Cycles.DeleteCycle;

public class DeleteCycleEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public DeleteCycleEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Delete("/api/cycles/{id}");
        Roles("Admin", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var cycleId = Route<Guid>("id");
        if (cycleId == Guid.Empty)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "Invalid cycle ID.",
                "id",
                ErrorCodes.InvalidInputFormat,
                "Cycle ID must be a valid non-empty GUID.",
                ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

        try
        {
            const string lockSql = """
                SELECT Id
                FROM Cycles
                WHERE Id = @Id
                  AND DeletedAt IS NULL
                FOR UPDATE;
                """;

            var existingId = await connection.QuerySingleOrDefaultAsync<Guid?>(
                new CommandDefinition(lockSql, new { Id = cycleId }, transaction: transaction, cancellationToken: ct));

            if (!existingId.HasValue || existingId.Value == Guid.Empty)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.CycleNotFound,
                    "Cycle not found.",
                    "id",
                    ErrorCodes.CycleNotFound,
                    "Cycle not found.",
                    ct);
                return;
            }

            const string openTicketsSql = """
                SELECT t.Id
                FROM Tickets t
                INNER JOIN Statuses s ON s.Id = t.StatusId
                WHERE t.CycleId = @CycleId
                  AND t.DeletedAt IS NULL
                  AND s.Name NOT IN ('Completed', 'Delivered', 'Cancelled')
                FOR UPDATE OF t;
                """;

            var openTicketIds = (await connection.QueryAsync<Guid>(
                new CommandDefinition(
                    openTicketsSql,
                    new { CycleId = cycleId },
                    transaction: transaction,
                    cancellationToken: ct)))
                .ToList();

            if (openTicketIds.Count > 0)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "Bicycle has open service tickets and cannot be deactivated until those tickets are completed or cancelled.",
                    "id",
                    ErrorCodes.Conflict,
                    "Bicycle has open service tickets.",
                    ct);
                return;
            }

            const string softDeleteSql = """
                UPDATE Cycles
                SET
                    IsActive = FALSE,
                    DeletedAt = NOW(),
                    UpdatedAt = NOW()
                WHERE Id = @Id
                  AND DeletedAt IS NULL;
                """;

            await connection.ExecuteAsync(
                new CommandDefinition(softDeleteSql, new { Id = cycleId }, transaction: transaction, cancellationToken: ct));

            await transaction.CommitAsync(ct);
            await Send.NoContentAsync(ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }
}
