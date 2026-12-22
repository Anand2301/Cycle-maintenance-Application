using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Catalogue;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Suppliers.GetSuppliers;

public class GetSuppliersEndpoint : Endpoint<GetSuppliersEndpoint.Request, GetSuppliersEndpoint.PagedResponse>
{
    private const int DefaultPageSize = 20;
    private const int MaxPageSize = 100;

    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetSuppliersEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/suppliers");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        var page = req.Page ?? 1;
        var pageSize = req.PageSize ?? DefaultPageSize;

        if (page < 1)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Page must be greater than or equal to 1.", "page", ErrorCodes.ValidationError, "Invalid page.", ct);
            return;
        }

        if (pageSize < 1 || pageSize > MaxPageSize)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"PageSize must be between 1 and {MaxPageSize}.", "pageSize", ErrorCodes.ValidationError, "Invalid pageSize.", ct);
            return;
        }

        var sortKey = (req.SortBy ?? "name").Trim().ToLowerInvariant();
        var sortDir = string.Equals(req.SortDirection, "desc", StringComparison.OrdinalIgnoreCase) ? "DESC" : "ASC";

        var orderByClause = sortKey switch
        {
            "phone" => $"Phone {sortDir}, LOWER(Name) ASC, Id ASC",
            "isactive" => $"IsActive {sortDir}, LOWER(Name) ASC, Id ASC",
            "createdat" => $"CreatedAt {sortDir}, LOWER(Name) ASC, Id ASC",
            _ => $"LOWER(Name) {sortDir}, Id ASC",
        };

        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{CatalogueValidation.EscapeLikePattern(req.Search.Trim())}%";

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        var sql = $"""
            SELECT COUNT(*)
            FROM public.Suppliers
            WHERE (@IsActive IS NULL OR IsActive = @IsActive)
              AND (@Search IS NULL OR Name ILIKE @Search ESCAPE '\' OR Phone ILIKE @Search ESCAPE '\');

            SELECT
                Id,
                Name,
                Phone,
                Address,
                IsActive,
                CreatedAt,
                UpdatedAt,
                CreatedBy,
                UpdatedBy
            FROM public.Suppliers
            WHERE (@IsActive IS NULL OR IsActive = @IsActive)
              AND (@Search IS NULL OR Name ILIKE @Search ESCAPE '\' OR Phone ILIKE @Search ESCAPE '\')
            ORDER BY {orderByClause}
            LIMIT @PageSize OFFSET @Offset;
            """;

        using var multi = await connection.QueryMultipleAsync(
            new CommandDefinition(
                sql,
                new
                {
                    req.IsActive,
                    Search = searchPattern,
                    PageSize = pageSize,
                    Offset = (page - 1) * pageSize
                },
                cancellationToken: ct));

        var totalCount = await multi.ReadSingleAsync<int>();
        var items = (await multi.ReadAsync<ItemResponse>()).ToList();

        await Send.OkAsync(new PagedResponse
        {
            Items = items,
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize
        }, ct);
    }

    public class Request
    {
        public int? Page { get; set; }
        public int? PageSize { get; set; }
        public string? Search { get; set; }
        public bool? IsActive { get; set; }
        public string? SortBy { get; set; }
        public string? SortDirection { get; set; }
    }

    public class ItemResponse
    {
        public Guid Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public string Phone { get; set; } = string.Empty;
        public string? Address { get; set; }
        public bool IsActive { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
        public DateTimeOffset? UpdatedAt { get; set; }
        public Guid? CreatedBy { get; set; }
        public Guid? UpdatedBy { get; set; }
    }

    public class PagedResponse
    {
        public List<ItemResponse> Items { get; set; } = new();
        public int TotalCount { get; set; }
        public int Page { get; set; }
        public int PageSize { get; set; }
    }
}
