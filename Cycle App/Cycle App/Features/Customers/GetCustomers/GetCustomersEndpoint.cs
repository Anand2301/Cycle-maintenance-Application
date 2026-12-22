using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Customers.GetCustomers;

public class GetCustomersRequest
{
    public string? Search { get; set; }
    public bool? IsActive { get; set; }
    public string? SortBy { get; set; }
    public string? SortDir { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 25;
}

public class GetCustomersEndpoint
    : Endpoint<GetCustomersRequest, PagedCustomersResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetCustomersEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/customers");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(GetCustomersRequest req, CancellationToken ct)
    {
        var page = req.Page < 1 ? 1 : req.Page;
        var pageSize = req.PageSize < 1 ? 25 : Math.Min(req.PageSize, 100);
        var offset = (page - 1) * pageSize;

        var orderColumn = (req.SortBy ?? string.Empty).Trim().ToLowerInvariant() switch
        {
            "createdat" => "CreatedAt",
            "phonenumber" => "PhoneNumber",
            _ => "Name"
        };
        var orderDir = string.Equals(req.SortDir?.Trim(), "desc", StringComparison.OrdinalIgnoreCase)
            ? "DESC"
            : "ASC";

        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{req.Search.Trim()}%";

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string countSql = """
            SELECT COUNT(*)
            FROM CustomerProfiles
            WHERE DeletedAt IS NULL
              AND (@IsActive IS NULL OR IsActive = @IsActive)
              AND (
                  @Search IS NULL
                  OR Name ILIKE @Search
                  OR PhoneNumber ILIKE @Search
                  OR COALESCE(Email, '') ILIKE @Search
                  OR COALESCE(CustomerCode, '') ILIKE @Search
              );
            """;

        var totalCount = await connection.QuerySingleAsync<int>(
            new CommandDefinition(
                countSql,
                new { req.IsActive, Search = searchPattern },
                cancellationToken: ct));

        var listSql = $"""
            SELECT
                Id,
                CustomerCode,
                Name,
                PhoneNumber,
                Email,
                Address,
                PreferredContactChannel,
                Notes,
                IsActive,
                CreatedAt,
                UpdatedAt
            FROM CustomerProfiles
            WHERE DeletedAt IS NULL
              AND (@IsActive IS NULL OR IsActive = @IsActive)
              AND (
                  @Search IS NULL
                  OR Name ILIKE @Search
                  OR PhoneNumber ILIKE @Search
                  OR COALESCE(Email, '') ILIKE @Search
                  OR COALESCE(CustomerCode, '') ILIKE @Search
              )
            ORDER BY {orderColumn} {orderDir}, Id ASC
            LIMIT @PageSize OFFSET @Offset;
            """;

        var items = (await connection.QueryAsync<CustomerDetailResponse>(
            new CommandDefinition(
                listSql,
                new { req.IsActive, Search = searchPattern, PageSize = pageSize, Offset = offset },
                cancellationToken: ct)))
            .ToList();

        await Send.OkAsync(
            new PagedCustomersResponse
            {
                Items = items,
                TotalCount = totalCount,
                Page = page,
                PageSize = pageSize
            },
            ct);
    }
}
