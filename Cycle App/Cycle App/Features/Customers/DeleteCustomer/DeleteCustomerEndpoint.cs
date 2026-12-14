using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Customers.DeleteCustomer;

public class DeleteCustomerEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public DeleteCustomerEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Delete("/api/customers/{id}");
        Roles("Admin", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var customerId = Route<Guid>("id");
        if (customerId == Guid.Empty)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "Invalid customer ID.",
                "id",
                ErrorCodes.InvalidInputFormat,
                "Customer ID must be a valid non-empty GUID.",
                ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

        try
        {
            const string lockSql = """
                SELECT Id
                FROM CustomerProfiles
                WHERE Id = @Id
                  AND DeletedAt IS NULL
                FOR UPDATE;
                """;

            var existingId = await connection.QuerySingleOrDefaultAsync<Guid?>(
                new CommandDefinition(lockSql, new { Id = customerId }, transaction: transaction, cancellationToken: ct));

            if (!existingId.HasValue || existingId.Value == Guid.Empty)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.NotFound,
                    "Customer not found.",
                    "id",
                    ErrorCodes.NotFound,
                    "Customer not found.",
                    ct);
                return;
            }

            const string openTicketsSql = """
                SELECT t.Id
                FROM Tickets t
                INNER JOIN Statuses s ON s.Id = t.StatusId
                WHERE t.CustomerId = @CustomerId
                  AND t.DeletedAt IS NULL
                  AND s.Name NOT IN ('Completed', 'Delivered', 'Cancelled')
                FOR UPDATE OF t;
                """;

            var openTicketIds = (await connection.QueryAsync<Guid>(
                new CommandDefinition(
                    openTicketsSql,
                    new { CustomerId = customerId },
                    transaction: transaction,
                    cancellationToken: ct)))
                .ToList();

            if (openTicketIds.Count > 0)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "Customer has open service tickets and cannot be deactivated until those tickets are completed or cancelled.",
                    "id",
                    ErrorCodes.Conflict,
                    "Customer has open service tickets.",
                    ct);
                return;
            }

            const string softDeleteSql = """
                UPDATE CustomerProfiles
                SET
                    IsActive = FALSE,
                    DeletedAt = NOW(),
                    UpdatedAt = NOW()
                WHERE Id = @Id
                  AND DeletedAt IS NULL;
                """;

            await connection.ExecuteAsync(
                new CommandDefinition(softDeleteSql, new { Id = customerId }, transaction: transaction, cancellationToken: ct));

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
