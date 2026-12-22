using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Tickets.TicketParts;

public sealed class GetTicketPartsEndpoint
    : Endpoint<GetTicketPartsEndpoint.Request, GetTicketPartsEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly ITicketPartStockService _ticketPartStock;

    public GetTicketPartsEndpoint(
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
        Get("/api/tickets/{TicketId}/parts");
        Roles("Admin", "Manager", "Technician");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string ticketSql = """
            SELECT Id, ServiceCenterId, AssigneeId, IsLocked
            FROM public.Tickets
            WHERE Id = @TicketId AND DeletedAt IS NULL;
            """;

        var ticket = await connection.QuerySingleOrDefaultAsync<(Guid Id, Guid ServiceCenterId, Guid? AssigneeId, bool IsLocked)>(
            new CommandDefinition(ticketSql, new { req.TicketId }, cancellationToken: ct));

        if (ticket.Id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.TicketNotFound, "Ticket not found.", ct: ct);
            return;
        }

        if (!_currentUser.IsAdmin)
        {
            var hasCenter = await connection.QuerySingleAsync<bool>(new CommandDefinition("""
                SELECT EXISTS (
                    SELECT 1 FROM public.UserServiceCenters
                    WHERE UserId = @UserId AND ServiceCenterId = @ServiceCenterId
                );
                """, new { UserId = _currentUser.UserId, ticket.ServiceCenterId }, cancellationToken: ct));

            if (!hasCenter || (_currentUser.IsTechnician && !_currentUser.IsManager && ticket.AssigneeId != _currentUser.UserId))
            {
                await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "You do not have access to this ticket's parts.", ct: ct);
                return;
            }
        }

        var parts = await _ticketPartStock.GetTicketPartsAsync(connection, req.TicketId, ct);

        const string eventsSql = """
            SELECT
                Id, TicketPartId, TicketId, ProductId, Quantity, InventoryTransactionId,
                CASE WHEN @IncludeCosts THEN UnitCostSnapshot ELSE NULL END AS UnitCostSnapshot,
                CASE WHEN @IncludeCosts THEN TotalCostSnapshot ELSE NULL END AS TotalCostSnapshot,
                CASE WHEN @IncludeCosts THEN CostValuationStatus ELSE 'Restricted' END AS CostValuationStatus,
                CASE WHEN @IncludeCosts THEN WipJournalEntryId ELSE NULL END AS WipJournalEntryId,
                ConfirmedByUserId, ConfirmedAt, IdempotencyKey, FALSE AS IdempotentReplay
            FROM public.TicketPartUsageEvents
            WHERE TicketId = @TicketId
            ORDER BY ConfirmedAt DESC, Id DESC;
            """;

        var events = (await connection.QueryAsync<UsageEventRow>(
            new CommandDefinition(eventsSql, new { req.TicketId, IncludeCosts = _currentUser.IsAdmin }, cancellationToken: ct)))
            .Select(e => new TicketPartUsageEventDto(
                e.Id, e.TicketPartId, e.TicketId, e.ProductId, e.Quantity, e.InventoryTransactionId,
                e.UnitCostSnapshot, e.TotalCostSnapshot, e.CostValuationStatus, e.WipJournalEntryId,
                e.ConfirmedByUserId, new DateTimeOffset(DateTime.SpecifyKind(e.ConfirmedAt, DateTimeKind.Utc)),
                e.IdempotencyKey, e.IdempotentReplay))
            .ToList();

        await Send.OkAsync(new Response(ticket.Id, ticket.IsLocked, parts.ToList(), events), ct);
    }

    private sealed class UsageEventRow
    {
        public Guid Id { get; set; }
        public Guid TicketPartId { get; set; }
        public Guid TicketId { get; set; }
        public Guid ProductId { get; set; }
        public int Quantity { get; set; }
        public Guid InventoryTransactionId { get; set; }
        public decimal? UnitCostSnapshot { get; set; }
        public decimal? TotalCostSnapshot { get; set; }
        public string CostValuationStatus { get; set; } = "Restricted";
        public Guid? WipJournalEntryId { get; set; }
        public Guid ConfirmedByUserId { get; set; }
        public DateTime ConfirmedAt { get; set; }
        public string IdempotencyKey { get; set; } = string.Empty;
        public bool IdempotentReplay { get; set; }
    }

    public sealed class Request
    {
        public Guid TicketId { get; set; }
    }

    public new sealed record Response(
        Guid TicketId,
        bool IsLocked,
        List<TicketPartDto> Parts,
        List<TicketPartUsageEventDto> UsageEvents);
}
