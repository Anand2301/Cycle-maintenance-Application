using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace Cycle_App.Features.Tickets.TicketParts;

public sealed class ConfirmTicketPartUseEndpoint
    : Endpoint<ConfirmTicketPartUseEndpoint.Request, ConfirmTicketPartUseEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly ITicketPartStockService _ticketPartStock;

    public ConfirmTicketPartUseEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser,
        ITicketPartStockService ticketPartStock)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
        _ticketPartStock = ticketPartStock;
    }

    public override void Configure()
    {
        Post("/api/tickets/{TicketId}/parts/{TicketPartId}/confirm-use");
        Roles("Technician");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        try
        {
            const string ticketSql = """
                SELECT t.Id, t.ServiceCenterId, t.AssigneeId, t.IsLocked, s.IsTerminal
                FROM public.Tickets t
                INNER JOIN public.Statuses s ON s.Id = t.StatusId
                WHERE t.Id = @TicketId AND t.DeletedAt IS NULL
                FOR UPDATE OF t;
                """;

            var ticket = await connection.QuerySingleOrDefaultAsync<LockedTicketRow>(
                new CommandDefinition(ticketSql, new { req.TicketId }, transaction: transaction, cancellationToken: ct));

            if (ticket is null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.TicketNotFound, "Ticket not found.", ct: ct);
                return;
            }

            if (ticket.AssigneeId != _currentUser.UserId)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Only the assigned technician can confirm part usage.", ct: ct);
                return;
            }

            var hasCenter = await connection.QuerySingleAsync<bool>(new CommandDefinition("""
                SELECT EXISTS (
                    SELECT 1 FROM public.UserServiceCenters
                    WHERE UserId = @UserId AND ServiceCenterId = @ServiceCenterId
                );
                """, new { UserId = _currentUser.UserId, ticket.ServiceCenterId }, transaction: transaction, cancellationToken: ct));

            if (!hasCenter)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Service centre scope does not match this ticket.", ct: ct);
                return;
            }

            if (ticket.IsLocked || ticket.IsTerminal)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, "Cannot confirm part usage on a completed, cancelled, or locked ticket.", ct: ct);
                return;
            }

            var usageEvent = await _ticketPartStock.ConfirmPartUseAsync(
                connection,
                transaction,
                req.TicketId,
                req.TicketPartId,
                req.Quantity,
                req.IdempotencyKey,
                _currentUser.UserId,
                ct);

            var updatedParts = await _ticketPartStock.GetTicketPartsAsync(connection, req.TicketId, ct, transaction);
            await transaction.CommitAsync(ct);

            // Never expose Admin-only cost snapshots to Technician
            var sanitizedEvent = new UsageEventPublicDto(
                usageEvent.Id,
                usageEvent.TicketPartId,
                usageEvent.TicketId,
                usageEvent.ProductId,
                usageEvent.Quantity,
                usageEvent.InventoryTransactionId,
                usageEvent.ConfirmedByUserId,
                usageEvent.ConfirmedAt,
                usageEvent.IdempotencyKey,
                usageEvent.IdempotentReplay);

            await Send.OkAsync(new Response(sanitizedEvent, updatedParts.ToList()), ct);
        }
        catch (KeyNotFoundException ex)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, ex.Message, ct: ct);
        }
        catch (TicketPartConflictException ex)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, ex.Message, ct: ct);
        }
        catch (InsufficientStockException ex)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, ex.Message, ct: ct);
        }
        catch (ArgumentException ex)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, ex.Message, ct: ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }

    public sealed class Request
    {
        public Guid TicketId { get; set; }
        public Guid TicketPartId { get; set; }
        public int Quantity { get; set; }
        public string IdempotencyKey { get; set; } = string.Empty;
    }

    public sealed class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.TicketId).NotEmpty();
            RuleFor(x => x.TicketPartId).NotEmpty();
            RuleFor(x => x.Quantity).GreaterThan(0);
            RuleFor(x => x.IdempotencyKey).NotEmpty().MaximumLength(100);
        }
    }

    public sealed record UsageEventPublicDto(
        Guid Id,
        Guid TicketPartId,
        Guid TicketId,
        Guid ProductId,
        int Quantity,
        Guid InventoryTransactionId,
        Guid ConfirmedByUserId,
        DateTimeOffset ConfirmedAt,
        string IdempotencyKey,
        bool IdempotentReplay);

    public new sealed record Response(
        UsageEventPublicDto UsageEvent,
        List<TicketPartDto> Parts);

    private sealed class LockedTicketRow
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public Guid? AssigneeId { get; set; }
        public bool IsLocked { get; set; }
        public bool IsTerminal { get; set; }
    }
}
