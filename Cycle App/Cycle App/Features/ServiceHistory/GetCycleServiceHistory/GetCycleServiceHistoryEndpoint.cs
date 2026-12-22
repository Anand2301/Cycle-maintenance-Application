using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace Cycle_App.Features.ServiceHistory.GetCycleServiceHistory;

public class GetCycleServiceHistoryRequest
{
    public Guid CycleId { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public class GetCycleServiceHistoryValidator : Validator<GetCycleServiceHistoryRequest>
{
    public GetCycleServiceHistoryValidator()
    {
        RuleFor(x => x.CycleId).NotEmpty();
        RuleFor(x => x.Page).GreaterThanOrEqualTo(1);
        RuleFor(x => x.PageSize).InclusiveBetween(1, 100);
    }
}

public class GetCycleServiceHistoryEndpoint : Endpoint<GetCycleServiceHistoryRequest, PagedServiceHistoryResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetCycleServiceHistoryEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/cycles/{cycleId}/service-history");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(GetCycleServiceHistoryRequest req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await Send.UnauthorizedAsync(ct);
            return;
        }

        var isAdmin = _currentUser.IsAdmin;
        var currentUserId = _currentUser.UserId;

        await using var conn = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        var cycleExists = await conn.QuerySingleAsync<bool>(
            "SELECT EXISTS(SELECT 1 FROM Cycles WHERE Id = @CycleId);",
            new { req.CycleId });

        if (!cycleExists)
        {
            await this.SendErrorAsync(
                StatusCodes.Status404NotFound,
                ErrorCodes.CycleNotFound,
                "Bicycle not found.",
                "cycleId",
                ErrorCodes.CycleNotFound,
                "Bicycle not found.",
                ct);
            return;
        }

        var scopeFilter = isAdmin
            ? string.Empty
            : "AND (sh.TechnicianId = @CurrentUserId OR sh.CompletedBy = @CurrentUserId)";

        var offset = (req.Page - 1) * req.PageSize;
        var parameters = new
        {
            req.CycleId,
            CurrentUserId = currentUserId,
            Limit = req.PageSize,
            Offset = offset
        };

        var totalCount = await conn.QuerySingleAsync<int>($"""
            SELECT COUNT(*)
            FROM ServiceHistory sh
            WHERE sh.CycleId = @CycleId
              {scopeFilter};
            """,
            parameters);

        var items = (await conn.QueryAsync<ServiceHistoryItemDto>($"""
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
            WHERE sh.CycleId = @CycleId
              {scopeFilter}
            ORDER BY sh.ServiceDate DESC, sh.CreatedAt DESC, sh.Id DESC
            LIMIT @Limit OFFSET @Offset;
            """,
            parameters)).ToList();

        await Send.OkAsync(new PagedServiceHistoryResponse
        {
            Items = items,
            Page = req.Page,
            PageSize = req.PageSize,
            TotalCount = totalCount
        }, ct);
    }
}
