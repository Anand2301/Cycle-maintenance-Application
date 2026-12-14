using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Tickets.GetTicket;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Tickets.GetTicket;

public class GetTicketEndpoint
    : Endpoint<GetTicketEndpoint.Request, GetTicketResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetTicketEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/tickets/{TicketId}");
        Roles("Admin", "Employee", "Technician");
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

        var ticket = await connection.QuerySingleOrDefaultAsync<GetTicketResponse>(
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

        await Send.OkAsync(ticket, ct);
    }

    public class Request
    {
        public Guid TicketId { get; set; }
    }
}
