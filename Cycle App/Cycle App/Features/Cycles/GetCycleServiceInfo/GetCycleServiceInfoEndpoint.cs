using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Cycles.GetCycleServiceInfo;

public class GetCycleServiceInfoEndpoint
    : Endpoint<GetCycleServiceInfoEndpoint.Request, GetCycleServiceInfoResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetCycleServiceInfoEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/cycles/{CycleId}/service-info");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        Request req,
        CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        // 1. Get cycle and customer information.
        const string cycleSql = """
            SELECT
                cy.Id,
                cy.Brand,
                cy.Model,
                cy.SerialNumber,
                c.Id AS CustomerId,
                c.Name AS CustomerName,
                c.PhoneNumber AS CustomerPhoneNumber,
                c.Email AS CustomerEmail
            FROM Cycles cy
            INNER JOIN CustomerProfiles c
                ON cy.CustomerId = c.Id
            WHERE cy.Id = @CycleId
              AND cy.DeletedAt IS NULL
              AND c.DeletedAt IS NULL;
            """;

        var cycle = await connection.QuerySingleOrDefaultAsync<CycleInfo>(
            cycleSql,
            new
            {
                req.CycleId
            });

        if (cycle is null)
        {
            await this.SendErrorAsync(
                StatusCodes.Status404NotFound,
                ErrorCodes.CycleNotFound,
                "Cycle not found.",
                "cycleId",
                ErrorCodes.CycleNotFound,
                "Cycle not found.",
                ct);
            return;
        }

        // 2. Start with basic cycle information.
        var response = new GetCycleServiceInfoResponse
        {
            CycleId = cycle.Id,
            Brand = cycle.Brand,
            Model = cycle.Model,
            SerialNumber = cycle.SerialNumber,

            Customer = new CustomerInfo
            {
                Id = cycle.CustomerId,
                Name = cycle.CustomerName,
                PhoneNumber = cycle.CustomerPhoneNumber,
                Email = cycle.CustomerEmail
            }
        };

        // 3. Customer only gets cycle information.
        if (string.Equals(
                _currentUser.Role,
                "Customer",
                StringComparison.OrdinalIgnoreCase))
        {
            await Send.OkAsync(response, ct);
            return;
        }

        // 4. Employee and Admin need the latest service request.
        const string currentServiceSql = """
            SELECT
                t.Id AS TicketId,
                t.StatusId,
                s.Name AS Status,
                t.PriorityId,
                p.Name AS Priority,
                t.Description,
                t.CreatedAt,
                t.UpdatedAt
            FROM Tickets t
            INNER JOIN Statuses s
                ON t.StatusId = s.Id
            INNER JOIN Priorities p
                ON t.PriorityId = p.Id
            WHERE t.CycleId = @CycleId
              AND t.DeletedAt IS NULL
              AND s.Name IN ('New', 'Assigned', 'In Progress', 'On Hold', 'Quality Check', 'Ready for Collection')
            ORDER BY t.CreatedAt DESC
            LIMIT 1;
            """;

        response.CurrentService =
            await connection.QuerySingleOrDefaultAsync<ServiceInfo>(
                currentServiceSql,
                new
                {
                    req.CycleId
                });

        // 5. Technician/Employee (non-Admin) only gets current service.
        if (_currentUser.IsTechnician && !_currentUser.IsAdmin)
        {
            await Send.OkAsync(response, ct);
            return;
        }

        // 6. Admin gets the immutable completed service history from ServiceHistory.
        if (_currentUser.IsAdmin)
        {
            const string historySql = """
                SELECT
                    sh.TicketId,
                    sh.StatusId,
                    s.Name AS Status,
                    '00000000-0000-0000-0000-000000000000'::uuid AS PriorityId,
                    NULL::varchar(100) AS Priority,
                    sh.ServiceDescription AS Description,
                    sh.ServiceDate AS CreatedAt,
                    sh.CreatedAt AS UpdatedAt
                FROM ServiceHistory sh
                INNER JOIN Statuses s
                    ON sh.StatusId = s.Id
                WHERE sh.CycleId = @CycleId
                ORDER BY sh.ServiceDate DESC, sh.CreatedAt DESC;
                """;

            response.PreviousServices = (
                await connection.QueryAsync<ServiceInfo>(
                    historySql,
                    new
                    {
                        req.CycleId
                    })
            ).ToList();
        }

        await Send.OkAsync(response, ct);
    }

    public class Request
    {
        public Guid CycleId { get; set; }
    }

    private class CycleInfo
    {
        public Guid Id { get; set; }
        public string? Brand { get; set; }
        public string? Model { get; set; }
        public string? SerialNumber { get; set; }

        public Guid CustomerId { get; set; }
        public string CustomerName { get; set; } = string.Empty;
        public string? CustomerPhoneNumber { get; set; }
        public string? CustomerEmail { get; set; }
    }
}