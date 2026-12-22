using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace Cycle_App.Features.ServiceHistory.GetServiceHistory;

public class GetServiceHistoryRequest
{
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
    public Guid? CycleId { get; set; }
    public Guid? CustomerId { get; set; }
    public Guid? TechnicianId { get; set; }
    public DateTime? FromDate { get; set; }
    public DateTime? ToDate { get; set; }
    public string? Search { get; set; }
    public string? SortBy { get; set; }
    public string? SortDirection { get; set; }
}

public class GetServiceHistoryValidator : Validator<GetServiceHistoryRequest>
{
    private static readonly string[] AllowedSortFields = ["serviceDate", "finalAmount", "createdAt"];

    public GetServiceHistoryValidator()
    {
        RuleFor(x => x.Page).GreaterThanOrEqualTo(1);
        RuleFor(x => x.PageSize).InclusiveBetween(1, 100);

        RuleFor(x => x.SortBy)
            .Must(s => string.IsNullOrWhiteSpace(s) || AllowedSortFields.Contains(s, StringComparer.OrdinalIgnoreCase))
            .WithMessage("SortBy must be one of: serviceDate, finalAmount, createdAt.");

        RuleFor(x => x.SortDirection)
            .Must(d => string.IsNullOrWhiteSpace(d) ||
                       string.Equals(d, "asc", StringComparison.OrdinalIgnoreCase) ||
                       string.Equals(d, "desc", StringComparison.OrdinalIgnoreCase))
            .WithMessage("SortDirection must be 'asc' or 'desc'.");
    }
}

public class GetServiceHistoryEndpoint : Endpoint<GetServiceHistoryRequest, PagedServiceHistoryResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetServiceHistoryEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/service-history");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(GetServiceHistoryRequest req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await Send.UnauthorizedAsync(ct);
            return;
        }

        var isAdmin = _currentUser.IsAdmin;
        var currentUserId = _currentUser.UserId;

        var sortColumn = (req.SortBy?.ToLowerInvariant()) switch
        {
            "finalamount" => "sh.FinalAmount",
            "createdat" => "sh.CreatedAt",
            _ => "sh.ServiceDate"
        };
        var sortDir = string.Equals(req.SortDirection, "asc", StringComparison.OrdinalIgnoreCase) ? "ASC" : "DESC";

        var whereClauses = new List<string>();
        if (!isAdmin)
        {
            whereClauses.Add("(sh.TechnicianId = @CurrentUserId OR sh.CompletedBy = @CurrentUserId)");
        }
        if (req.CycleId.HasValue)
        {
            whereClauses.Add("sh.CycleId = @CycleId");
        }
        if (req.CustomerId.HasValue)
        {
            whereClauses.Add("sh.CustomerId = @CustomerId");
        }
        if (req.TechnicianId.HasValue)
        {
            whereClauses.Add("sh.TechnicianId = @TechnicianId");
        }
        if (req.FromDate.HasValue)
        {
            whereClauses.Add("sh.ServiceDate >= @FromDate");
        }
        if (req.ToDate.HasValue)
        {
            whereClauses.Add("sh.ServiceDate <= @ToDate");
        }
        if (!string.IsNullOrWhiteSpace(req.Search))
        {
            whereClauses.Add("""
                (
                    sh.CustomerName ILIKE @SearchPattern
                    OR COALESCE(sh.CycleBrand, '') ILIKE @SearchPattern
                    OR sh.CycleModel ILIKE @SearchPattern
                    OR COALESCE(sh.CycleSerialNumber, '') ILIKE @SearchPattern
                    OR sh.ServiceDescription ILIKE @SearchPattern
                    OR COALESCE(sh.TechnicianName, '') ILIKE @SearchPattern
                    OR sh.CompletedByName ILIKE @SearchPattern
                )
                """);
        }

        var whereSql = whereClauses.Count > 0
            ? "WHERE " + string.Join(" AND ", whereClauses)
            : string.Empty;

        var offset = (req.Page - 1) * req.PageSize;
        var parameters = new
        {
            CurrentUserId = currentUserId,
            req.CycleId,
            req.CustomerId,
            req.TechnicianId,
            req.FromDate,
            req.ToDate,
            SearchPattern = string.IsNullOrWhiteSpace(req.Search) ? null : $"%{req.Search.Trim()}%",
            Limit = req.PageSize,
            Offset = offset
        };

        await using var conn = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        var totalCount = await conn.QuerySingleAsync<int>($"""
            SELECT COUNT(*)
            FROM ServiceHistory sh
            {whereSql};
            """,
            parameters);

        var itemsSql = $"""
            SELECT
                sh.Id,
                sh.TicketId,
                sh.CycleId,
                sh.CustomerId,
                sh.TechnicianId,
                sh.CompletedBy,
                sh.StatusId,
                s.Name AS Status,
                sh.FinalAmount,
                sh.ServiceDescription,
                sh.Diagnosis,
                sh.WorkPerformed,
                sh.CompletionNotes,
                sh.ServiceNotes,
                sh.ServiceDate,
                sh.NextServiceDate,
                sh.CustomerName,
                {(isAdmin ? "sh.CustomerPhone" : "NULL::varchar(20) AS CustomerPhone")},
                sh.CycleBrand,
                sh.CycleModel,
                sh.CycleSerialNumber,
                sh.TechnicianName,
                sh.CompletedByName,
                sh.CreatedAt
            FROM ServiceHistory sh
            INNER JOIN Statuses s ON sh.StatusId = s.Id
            {whereSql}
            ORDER BY {sortColumn} {sortDir}, sh.CreatedAt DESC, sh.Id DESC
            LIMIT @Limit OFFSET @Offset;
            """;

        var items = (await conn.QueryAsync<ServiceHistoryItemDto>(itemsSql, parameters)).ToList();

        await Send.OkAsync(new PagedServiceHistoryResponse
        {
            Items = items,
            Page = req.Page,
            PageSize = req.PageSize,
            TotalCount = totalCount
        }, ct);
    }
}
