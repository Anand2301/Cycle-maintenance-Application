using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.ClientPortal;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace Cycle_App.Features.Tickets.CancelTicket;

public class CancelTicketRequest
{
    public string CancellationReason { get; set; } = string.Empty;
}

public class CancelTicketValidator : Validator<CancelTicketRequest>
{
    public CancelTicketValidator()
    {
        RuleFor(x => x.CancellationReason)
            .NotEmpty()
            .Must(r => !string.IsNullOrWhiteSpace(r))
            .WithMessage("A cancellation reason is required.")
            .MaximumLength(1000)
            .WithMessage("Cancellation reason cannot exceed 1000 characters.");
    }
}

public class CancelTicketResponse
{
    public Guid Id { get; set; }
    public Guid StatusId { get; set; }
    public string Status { get; set; } = string.Empty;
    public DateTime CancelledAt { get; set; }
    public Guid CancelledByUserId { get; set; }
    public string CancellationReason { get; set; } = string.Empty;
}

public class CancelTicketEndpoint : Endpoint<CancelTicketRequest, CancelTicketResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly ITicketPartStockService _ticketPartStock;
    private readonly CustomerNotificationService? _notifications;

    public CancelTicketEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser,
        ITicketPartStockService ticketPartStock,
        CustomerNotificationService? notifications = null)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
        _ticketPartStock = ticketPartStock;
        _notifications = notifications;
    }

    public override void Configure()
    {
        Post("/api/tickets/{id}/cancel");
        Roles("Admin");
    }

    public override async Task HandleAsync(CancelTicketRequest req, CancellationToken ct)
    {
        var ticketId = Route<Guid>("id");
        if (ticketId == Guid.Empty)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "Invalid ticket ID.",
                "id",
                ErrorCodes.InvalidInputFormat,
                "Ticket ID must be a valid non-empty GUID.",
                ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

        try
        {
            const string lockSql = """
                SELECT t.Id, t.StatusId, s.Name AS StatusName, t.IsLocked
                FROM Tickets t
                INNER JOIN Statuses s ON s.Id = t.StatusId
                WHERE t.Id = @TicketId
                  AND t.DeletedAt IS NULL
                FOR UPDATE OF t;
                """;

            var ticket = await connection.QuerySingleOrDefaultAsync<LockedCancelTicketRow>(
                new CommandDefinition(lockSql, new { TicketId = ticketId }, transaction: transaction, cancellationToken: ct));

            if (ticket is null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.TicketNotFound,
                    "Ticket not found.",
                    "id",
                    ErrorCodes.TicketNotFound,
                    "Ticket not found.",
                    ct);
                return;
            }

            if (ticket.IsLocked || TicketLifecycleHelper.TerminalStatuses.Contains(ticket.StatusName))
            {
                await transaction.RollbackAsync(ct);
                var code = ticket.IsLocked || string.Equals(ticket.StatusName, "Completed", StringComparison.OrdinalIgnoreCase)
                    ? ErrorCodes.TicketLocked
                    : ErrorCodes.InvalidStatusTransition;
                await this.SendErrorAsync(
                    StatusCodes.Status409Conflict,
                    code,
                    $"Ticket in '{ticket.StatusName}' state cannot be cancelled.",
                    "statusId",
                    code,
                    "Locked or terminal tickets cannot be cancelled.",
                    ct);
                return;
            }

            var (cancelledStatus, statusFailure) = await TicketLifecycleHelper.ResolveStatusByNameAsync(
                connection,
                transaction,
                "Cancelled",
                ct);

            if (statusFailure is not null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    statusFailure.StatusCode,
                    statusFailure.ErrorCode,
                    statusFailure.Message,
                    statusFailure.Field,
                    statusFailure.ErrorCode,
                    statusFailure.Message,
                    ct);
                return;
            }

            await _ticketPartStock.ReleaseAllUnusedOnTerminalAsync(
                connection,
                transaction,
                ticketId,
                "ReleasedOnCancel",
                _currentUser.UserId,
                "Automatically released unused reserved parts on ticket cancellation",
                ct);

            const string cancelSql = """
                UPDATE Tickets
                SET
                    StatusId = @CancelledStatusId,
                    CancellationReason = @CancellationReason,
                    UpdatedBy = @ActorId,
                    UpdatedAt = NOW()
                WHERE Id = @TicketId
                  AND DeletedAt IS NULL
                RETURNING
                    Id,
                    StatusId,
                    @StatusName AS Status,
                    CancelledAt,
                    CancelledByUserId,
                    CancellationReason;
                """;

            var result = await connection.QuerySingleAsync<CancelTicketResponse>(
                new CommandDefinition(
                    cancelSql,
                    new
                    {
                        TicketId = ticketId,
                        CancelledStatusId = cancelledStatus!.Id,
                        StatusName = cancelledStatus.Name,
                        CancellationReason = req.CancellationReason.Trim(),
                        ActorId = _currentUser.UserId
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            if (_notifications is not null)
            {
                await _notifications.EnqueueTicketStatusNotificationAsync(connection, transaction, ticketId, cancelledStatus.Name, ct);
            }

            await transaction.CommitAsync(ct);
            await Send.OkAsync(result, ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }

    private sealed class LockedCancelTicketRow
    {
        public Guid Id { get; set; }
        public Guid StatusId { get; set; }
        public string StatusName { get; set; } = string.Empty;
        public bool IsLocked { get; set; }
    }
}
