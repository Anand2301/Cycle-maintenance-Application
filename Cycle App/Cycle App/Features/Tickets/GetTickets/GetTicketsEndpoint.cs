using Cycle_App.Data;
using CycleMaintenance.Features.Tickets.GetTicket;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Tickets.GetTickets;

public class GetTicketsRequest
{
    public string? Search { get; set; }
    public Guid? StatusId { get; set; }
    public Guid? PriorityId { get; set; }
    public Guid? ServiceCenterId { get; set; }
    public string? SortBy { get; set; }
    public string? SortDir { get; set; }
    public int? Page { get; set; }
    public int? PageSize { get; set; }
}

public class GetTicketsEndpoint
    : Endpoint<GetTicketsRequest, List<GetTicketResponse>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetTicketsEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/tickets");
        Roles("Admin", "Employee", "Technician");
    }

    public override async Task HandleAsync(GetTicketsRequest req, CancellationToken ct)
    {
        var orderColumn = (req.SortBy ?? string.Empty).Trim().ToLowerInvariant() switch
        {
            "updatedat" => "t.UpdatedAt",
            "status" => "s.Name",
            "priority" => "p.Name",
            _ => "t.CreatedAt"
        };
        var orderDir = string.Equals(req.SortDir?.Trim(), "asc", StringComparison.OrdinalIgnoreCase)
            ? "ASC"
            : "DESC";

        var page = req.Page.HasValue && req.Page.Value >= 1 ? req.Page.Value : 1;
        var pageSize = req.PageSize.HasValue
            ? Math.Clamp(req.PageSize.Value, 1, 100)
            : 100;
        var offset = (page - 1) * pageSize;

        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{req.Search.Trim()}%";

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        // Note: Do NOT exclude tickets when related CustomerProfiles/Cycles/Users are soft-deactivated
        // so historical service records remain visible to authorized staff.
        var sql = $"""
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

                t.CreatedAt,
                t.UpdatedAt,

                t.UpdatedBy,
                NULLIF(TRIM(CONCAT(ub.FirstName, ' ', COALESCE(ub.LastName, ''))), '') AS UpdatedByName

            FROM Tickets t
            INNER JOIN CustomerProfiles c ON t.CustomerId = c.Id
            INNER JOIN Cycles cy ON t.CycleId = cy.Id
            INNER JOIN Statuses s ON t.StatusId = s.Id
            INNER JOIN Priorities p ON t.PriorityId = p.Id
            LEFT JOIN Users u ON t.AssigneeId = u.Id
            LEFT JOIN Users ub ON t.UpdatedBy = ub.Id
            WHERE t.DeletedAt IS NULL
              AND (@IsAdmin = TRUE OR t.AssigneeId = @UserId)
              AND (@StatusId IS NULL OR t.StatusId = @StatusId)
              AND (@PriorityId IS NULL OR t.PriorityId = @PriorityId)
              AND (@ServiceCenterId IS NULL OR t.ServiceCenterId = @ServiceCenterId)
              AND (
                  @Search IS NULL
                  OR c.Name ILIKE @Search
                  OR COALESCE(cy.Brand, '') ILIKE @Search
                  OR cy.Model ILIKE @Search
                  OR COALESCE(cy.SerialNumber, '') ILIKE @Search
                  OR COALESCE(t.Description, '') ILIKE @Search
                  OR COALESCE(t.TicketNumber, '') ILIKE @Search
              )
            ORDER BY {orderColumn} {orderDir} NULLS LAST, t.Id ASC
            LIMIT @PageSize OFFSET @Offset;
            """;

        var tickets = (await connection.QueryAsync<GetTicketResponse>(
            new CommandDefinition(
                sql,
                new
                {
                    IsAdmin = _currentUser.IsAdmin,
                    UserId = _currentUser.UserId,
                    req.StatusId,
                    req.PriorityId,
                    req.ServiceCenterId,
                    Search = searchPattern,
                    PageSize = pageSize,
                    Offset = offset
                },
                cancellationToken: ct)))
            .ToList();

        await Send.OkAsync(tickets, ct);
    }
}
