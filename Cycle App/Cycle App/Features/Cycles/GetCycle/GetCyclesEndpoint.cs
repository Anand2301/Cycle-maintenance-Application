using System.Data;
using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Cycles.GetCycle;

public class GetCyclesEndpoint
    : Endpoint<GetCyclesRequest, object>
{
    private const int DefaultPagedSize = 20;
    private const int MaxPageSize = 100;

    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetCyclesEndpoint(
        IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/cycles");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        GetCyclesRequest req,
        CancellationToken ct)
    {
        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{req.Search.Trim()}%";

        var isPaged = req.Paged == true;

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string baseWhere = """
            FROM Cycles c
            INNER JOIN CustomerProfiles cu ON cu.Id = c.CustomerId
            WHERE c.DeletedAt IS NULL
              AND cu.DeletedAt IS NULL
              AND (@CustomerId IS NULL OR c.CustomerId = @CustomerId)
              AND (@IsActive IS NULL OR c.IsActive = @IsActive)
              AND (
                  @Search IS NULL
                  OR COALESCE(c.Brand, '') ILIKE @Search
                  OR c.Model ILIKE @Search
                  OR COALESCE(c.SerialNumber, '') ILIKE @Search
                  OR cu.Name ILIKE @Search
              )
            """;

        const string selectColumns = """
            SELECT
                c.Id,
                c.CustomerId,
                cu.Name AS CustomerName,
                c.Brand,
                c.Model,
                c.BicycleType,
                c.SerialNumber,
                c.Colour,
                c.PurchaseDate,
                c.Notes,
                c.QrToken,
                c.IsActive,
                c.CreatedAt,
                c.UpdatedAt
            """;

        if (!isPaged)
        {
            var legacySql = $"""
                {selectColumns}
                {baseWhere}
                ORDER BY cu.Name ASC, c.Brand ASC NULLS LAST, c.Model ASC, c.Id ASC;
                """;

            var cycles = (await connection.QueryAsync<GetCyclesResponse>(
                new CommandDefinition(
                    legacySql,
                    new { req.CustomerId, req.IsActive, Search = searchPattern },
                    cancellationToken: ct)))
                .ToList();

            await Send.OkAsync(cycles, ct);
            return;
        }

        if (req.Page.HasValue && req.Page.Value < 1)
        {
            AddError(r => r.Page, "Page must be greater than or equal to 1.");
        }
        if (req.PageSize.HasValue && (req.PageSize.Value < 1 || req.PageSize.Value > MaxPageSize))
        {
            AddError(r => r.PageSize, $"PageSize must be between 1 and {MaxPageSize}.");
        }
        ThrowIfAnyErrors();

        var page = req.Page ?? 1;
        var pageSize = req.PageSize ?? DefaultPagedSize;
        var offset = (page - 1) * pageSize;

        await using var tx = await connection.BeginTransactionAsync(IsolationLevel.RepeatableRead, ct);

        var countSql = $"""
            SELECT COUNT(*)::int
            {baseWhere};
            """;

        var totalCount = await connection.QuerySingleAsync<int>(
            new CommandDefinition(
                countSql,
                new { req.CustomerId, req.IsActive, Search = searchPattern },
                transaction: tx,
                cancellationToken: ct));

        var pagedSql = $"""
            {selectColumns}
            {baseWhere}
            ORDER BY cu.Name ASC, c.Brand ASC NULLS LAST, c.Model ASC, c.Id ASC
            LIMIT @PageSize OFFSET @Offset;
            """;

        var items = (await connection.QueryAsync<GetCyclesResponse>(
            new CommandDefinition(
                pagedSql,
                new
                {
                    req.CustomerId,
                    req.IsActive,
                    Search = searchPattern,
                    PageSize = pageSize,
                    Offset = offset
                },
                transaction: tx,
                cancellationToken: ct)))
            .ToList();

        await tx.CommitAsync(ct);

        await Send.OkAsync(
            new PagedCyclesResponse
            {
                Items = items,
                TotalCount = totalCount,
                Page = page,
                PageSize = pageSize
            },
            ct);
    }
}
