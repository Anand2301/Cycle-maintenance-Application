using System.Data;
using Cycle_App.Common.Errors;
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
    public Guid? CustomerId { get; set; }
    public Guid? CycleId { get; set; }
    public Guid? AssigneeId { get; set; }
    public string? SortBy { get; set; }
    public string? SortDir { get; set; }
    public int? Page { get; set; }
    public int? PageSize { get; set; }
    public bool? Paged { get; set; }
}

public class GetTicketsEndpoint
    : Endpoint<GetTicketsRequest, object>
{
    private const int DefaultPagedSize = 20;
    private const int MaxPageSize = 100;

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
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(GetTicketsRequest req, CancellationToken ct)
    {
        if (!_currentUser.IsAdmin &&
            !_currentUser.IsManager &&
            req.AssigneeId.HasValue &&
            req.AssigneeId.Value != _currentUser.UserId)
        {
            await this.SendErrorAsync(
                StatusCodes.Status403Forbidden,
                ErrorCodes.Forbidden,
                "You are not authorized to view tickets assigned to another user.",
                ct: ct);
            return;
        }

        var isPaged = req.Paged == true;
        int page;
        int pageSize;

        if (isPaged)
        {
            if (req.Page.HasValue && req.Page.Value < 1)
            {
                AddError(r => r.Page, "Page must be greater than or equal to 1.");
            }
            if (req.PageSize.HasValue && (req.PageSize.Value < 1 || req.PageSize.Value > MaxPageSize))
            {
                AddError(r => r.PageSize, $"PageSize must be between 1 and {MaxPageSize}.");
            }
            ThrowIfAnyErrors();

            page = req.Page ?? 1;
            pageSize = req.PageSize ?? DefaultPagedSize;
        }
        else
        {
            page = req.Page.HasValue && req.Page.Value >= 1 ? req.Page.Value : 1;
            pageSize = req.PageSize.HasValue
                ? Math.Clamp(req.PageSize.Value, 1, MaxPageSize)
                : MaxPageSize;
        }

        var offset = (page - 1) * pageSize;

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

        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{req.Search.Trim()}%";

        var parameters = new
        {
            IsAdmin = _currentUser.IsAdmin,
            IsManager = _currentUser.IsManager,
            UserId = _currentUser.UserId,
            req.StatusId,
            req.PriorityId,
            req.ServiceCenterId,
            req.CustomerId,
            req.CycleId,
            req.AssigneeId,
            Search = searchPattern,
            PageSize = pageSize,
            Offset = offset
        };

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        // Note: Do NOT exclude tickets when related CustomerProfiles/Cycles/Users are soft-deactivated
        // so historical service records remain visible to authorized staff.
        var listSql = $"""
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
              AND (@IsAdmin = TRUE OR (@IsManager = TRUE AND EXISTS (SELECT 1 FROM public.UserServiceCenters usc WHERE usc.UserId = @UserId AND usc.ServiceCenterId = t.ServiceCenterId)) OR t.AssigneeId = @UserId)
              AND (@StatusId IS NULL OR t.StatusId = @StatusId)
              AND (@PriorityId IS NULL OR t.PriorityId = @PriorityId)
              AND (@ServiceCenterId IS NULL OR t.ServiceCenterId = @ServiceCenterId)
              AND (@CustomerId IS NULL OR t.CustomerId = @CustomerId)
              AND (@CycleId IS NULL OR t.CycleId = @CycleId)
              AND (@AssigneeId IS NULL OR t.AssigneeId = @AssigneeId)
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

        if (!isPaged)
        {
            var legacyTickets = (await connection.QueryAsync<GetTicketResponse>(
                    new CommandDefinition(listSql, parameters, cancellationToken: ct)))
                .ToList();

            await Send.OkAsync(legacyTickets, ct);
            return;
        }

        await using var tx = await connection.BeginTransactionAsync(IsolationLevel.RepeatableRead, ct);

        const string facetsSql = """
            WITH filtered_without_status AS (
                SELECT t.Id, t.StatusId
                FROM Tickets t
                INNER JOIN CustomerProfiles c ON t.CustomerId = c.Id
                INNER JOIN Cycles cy ON t.CycleId = cy.Id
                WHERE t.DeletedAt IS NULL
                  AND (@IsAdmin = TRUE OR (@IsManager = TRUE AND EXISTS (SELECT 1 FROM public.UserServiceCenters usc WHERE usc.UserId = @UserId AND usc.ServiceCenterId = t.ServiceCenterId)) OR t.AssigneeId = @UserId)
                  AND (@PriorityId IS NULL OR t.PriorityId = @PriorityId)
                  AND (@ServiceCenterId IS NULL OR t.ServiceCenterId = @ServiceCenterId)
                  AND (@CustomerId IS NULL OR t.CustomerId = @CustomerId)
                  AND (@CycleId IS NULL OR t.CycleId = @CycleId)
                  AND (@AssigneeId IS NULL OR t.AssigneeId = @AssigneeId)
                  AND (
                      @Search IS NULL
                      OR c.Name ILIKE @Search
                      OR COALESCE(cy.Brand, '') ILIKE @Search
                      OR cy.Model ILIKE @Search
                      OR COALESCE(cy.SerialNumber, '') ILIKE @Search
                      OR COALESCE(t.Description, '') ILIKE @Search
                      OR COALESCE(t.TicketNumber, '') ILIKE @Search
                  )
            )
            SELECT
                s.Id AS StatusId,
                s.Name AS StatusName,
                COUNT(f.Id)::int AS Count
            FROM Statuses s
            LEFT JOIN filtered_without_status f ON f.StatusId = s.Id
            WHERE s.IsActive = TRUE
            GROUP BY s.Id, s.Name
            ORDER BY s.Name;
            """;

        var facetRows = (await connection.QueryAsync<StatusFacetRow>(
                new CommandDefinition(facetsSql, parameters, transaction: tx, cancellationToken: ct)))
            .ToList();

        var statusCounts = facetRows.ToDictionary(x => x.StatusName, x => x.Count);
        var totalCount = req.StatusId.HasValue
            ? (facetRows.FirstOrDefault(x => x.StatusId == req.StatusId.Value)?.Count ?? 0)
            : facetRows.Sum(x => x.Count);

        var items = (await connection.QueryAsync<GetTicketResponse>(
                new CommandDefinition(listSql, parameters, transaction: tx, cancellationToken: ct)))
            .ToList();

        await tx.CommitAsync(ct);

        await Send.OkAsync(
            new PagedTicketsResponse
            {
                Items = items,
                TotalCount = totalCount,
                StatusCounts = statusCounts,
                Page = page,
                PageSize = pageSize
            },
            ct);
    }

    private sealed class StatusFacetRow
    {
        public Guid StatusId { get; set; }
        public string StatusName { get; set; } = string.Empty;
        public int Count { get; set; }
    }
}
