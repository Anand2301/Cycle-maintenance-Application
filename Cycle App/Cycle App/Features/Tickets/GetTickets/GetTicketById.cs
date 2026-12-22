using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Tickets.GetTicket;

public class GetTicketEndpoint
    : Endpoint<GetTicketEndpoint.Request, GetTicketEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly ITicketPartStockService _ticketPartStock;

    public GetTicketEndpoint(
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
        Get("/api/tickets/{TicketId}");
        Roles("Admin");
    }

    public override async Task HandleAsync(
        Request req,
        CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                t.Id,
                t.ServiceCenterId,
                t.CustomerId,
                t.CycleId,

                c.Name AS CustomerName,

                cy.Brand,
                cy.Model AS CycleModel,
                cy.SerialNumber,

                t.CompanyName,

                t.StatusId,
                s.Name AS Status,

                t.PriorityId,
                p.Name AS Priority,

                t.AssigneeId,
                NULLIF(TRIM(CONCAT(u.FirstName, ' ', COALESCE(u.LastName, ''))), '') AS AssigneeName,

                t.ContactPhone,
                t.ContactEmail,
                t.Description,

                t.IsLocked,
                t.FinalAmount,
                t.CompletedAt,
                t.CancelledAt,
                t.CancellationReason,

                t.CreatedAt,
                t.UpdatedAt,
                t.UpdatedBy,
                t.UDF1,
                t.UDF2,
                t.UDF3,
                t.UDF4,
                t.UDF5,
                t.UDF6,
                t.UDF7,
                t.UDF8,
                t.UDF9,
                t.UDF10,

                NULLIF(TRIM(CONCAT(ub.FirstName, ' ', COALESCE(ub.LastName, ''))), '') AS UpdatedByName

            FROM Tickets t
            INNER JOIN CustomerProfiles c ON t.CustomerId = c.Id
            INNER JOIN Cycles cy ON t.CycleId = cy.Id
            INNER JOIN Statuses s ON t.StatusId = s.Id
            INNER JOIN Priorities p ON t.PriorityId = p.Id
            LEFT JOIN Users u ON t.AssigneeId = u.Id
            LEFT JOIN Users ub ON t.UpdatedBy = ub.Id
            WHERE t.Id = @TicketId
              AND t.DeletedAt IS NULL;
            """;

        var ticket = await connection.QuerySingleOrDefaultAsync<Response>(
            new CommandDefinition(sql, new { req.TicketId }, cancellationToken: ct));

        if (ticket is null)
        {
            await this.SendErrorAsync(
                StatusCodes.Status404NotFound,
                ErrorCodes.TicketNotFound,
                "Ticket not found.",
                "ticketId",
                ErrorCodes.TicketNotFound,
                "Ticket not found.",
                ct);
            return;
        }

        if (!_currentUser.IsAdmin && ticket.AssigneeId != _currentUser.UserId)
        {
            await this.SendErrorAsync(
                StatusCodes.Status403Forbidden,
                ErrorCodes.Forbidden,
                "You do not have permission to access this ticket.",
                ct: ct);
            return;
        }

        ticket.Parts = (await _ticketPartStock.GetTicketPartsAsync(connection, ticket.Id, ct)).ToList();
        await Send.OkAsync(ticket, ct);
    }

    public class Request
{
    public Guid TicketId { get; set; }
}

public new class Response
{
    public Guid Id { get; set; }
    public Guid ServiceCenterId { get; set; }
    public Guid CustomerId { get; set; }
    public Guid CycleId { get; set; }

    public string CustomerName { get; set; } = string.Empty;

    public string? Brand { get; set; }
    public string CycleModel { get; set; } = string.Empty;
    public string? SerialNumber { get; set; }

    public string? CompanyName { get; set; }

    public Guid StatusId { get; set; }
    public string Status { get; set; } = string.Empty;

    public Guid PriorityId { get; set; }
    public string Priority { get; set; } = string.Empty;

    public Guid? AssigneeId { get; set; }
    public string? AssigneeName { get; set; }

    public string? ContactPhone { get; set; }
    public string? ContactEmail { get; set; }
    public string? Description { get; set; }

    public bool IsLocked { get; set; }
    public decimal? FinalAmount { get; set; }

    public DateTime? CompletedAt { get; set; }
    public DateTime? CancelledAt { get; set; }
    public string? CancellationReason { get; set; }

    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public string? UpdatedByName { get; set; }

    public string? UDF1 { get; set; }
    public string? UDF2 { get; set; }
    public string? UDF3 { get; set; }
    public string? UDF4 { get; set; }
    public string? UDF5 { get; set; }
    public string? UDF6 { get; set; }
    public string? UDF7 { get; set; }
    public string? UDF8 { get; set; }
    public string? UDF9 { get; set; }
    public string? UDF10 { get; set; }

    public List<TicketPartDto> Parts { get; set; } = [];
}
}
