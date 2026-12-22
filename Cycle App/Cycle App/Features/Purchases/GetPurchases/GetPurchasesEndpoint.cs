using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Catalogue;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Purchases.GetPurchases;

public class GetPurchasesEndpoint : Endpoint<GetPurchasesEndpoint.Request, GetPurchasesEndpoint.PagedResponse>
{
    private const int DefaultPageSize = 20;
    private const int MaxPageSize = 100;

    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetPurchasesEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/purchases");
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

        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{CatalogueValidation.EscapeLikePattern(req.Search.Trim())}%";

        var statusFilter = string.IsNullOrWhiteSpace(req.Status) ? null : req.Status.Trim();

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT COUNT(*)
            FROM public.Purchases p
            LEFT JOIN public.Suppliers s ON s.Id = p.SupplierId
            WHERE (CAST(@ServiceCenterId AS uuid) IS NULL OR p.ServiceCenterId = CAST(@ServiceCenterId AS uuid))
              AND (CAST(@SupplierId AS uuid) IS NULL OR p.SupplierId = CAST(@SupplierId AS uuid))
              AND (CAST(@Status AS text) IS NULL OR p.Status = CAST(@Status AS text))
              AND (CAST(@FromDate AS date) IS NULL OR p.PurchaseDate >= CAST(@FromDate AS date))
              AND (CAST(@ToDate AS date) IS NULL OR p.PurchaseDate <= CAST(@ToDate AS date))
              AND (CAST(@Search AS text) IS NULL OR p.PurchaseNumber ILIKE CAST(@Search AS text) ESCAPE '\'
                   OR COALESCE(p.SupplierReference, '') ILIKE CAST(@Search AS text) ESCAPE '\'
                   OR COALESCE(s.Name, '') ILIKE CAST(@Search AS text) ESCAPE '\');

            SELECT
                p.Id,
                p.ServiceCenterId,
                sc.Name AS ServiceCenterName,
                p.SupplierId,
                COALESCE(s.Name, 'Not specified') AS SupplierName,
                p.PurchaseNumber,
                p.SupplierReference,
                p.PurchaseDate,
                p.Status,
                p.TaxEligibility,
                p.SubTotalBase,
                p.TotalTaxAmount,
                p.RecoverableTaxAmount,
                p.NonRecoverableTaxAmount,
                p.GrandTotal,
                p.PaymentMethod,
                p.PaidAmount,
                p.PostedAt,
                p.CreatedAt
            FROM public.Purchases p
            LEFT JOIN public.Suppliers s ON s.Id = p.SupplierId
            INNER JOIN public.ServiceCenters sc ON sc.Id = p.ServiceCenterId
            WHERE (CAST(@ServiceCenterId AS uuid) IS NULL OR p.ServiceCenterId = CAST(@ServiceCenterId AS uuid))
              AND (CAST(@SupplierId AS uuid) IS NULL OR p.SupplierId = CAST(@SupplierId AS uuid))
              AND (CAST(@Status AS text) IS NULL OR p.Status = CAST(@Status AS text))
              AND (CAST(@FromDate AS date) IS NULL OR p.PurchaseDate >= CAST(@FromDate AS date))
              AND (CAST(@ToDate AS date) IS NULL OR p.PurchaseDate <= CAST(@ToDate AS date))
              AND (CAST(@Search AS text) IS NULL OR p.PurchaseNumber ILIKE CAST(@Search AS text) ESCAPE '\'
                   OR COALESCE(p.SupplierReference, '') ILIKE CAST(@Search AS text) ESCAPE '\'
                   OR COALESCE(s.Name, '') ILIKE CAST(@Search AS text) ESCAPE '\')
            ORDER BY p.PurchaseDate DESC, p.CreatedAt DESC, p.Id DESC
            LIMIT @PageSize OFFSET @Offset;
            """;

        using var multi = await connection.QueryMultipleAsync(
            new CommandDefinition(
                sql,
                new
                {
                    req.ServiceCenterId,
                    req.SupplierId,
                    Status = statusFilter,
                    req.FromDate,
                    req.ToDate,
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
        public Guid? ServiceCenterId { get; set; }
        public Guid? SupplierId { get; set; }
        public string? Status { get; set; }
        public DateOnly? FromDate { get; set; }
        public DateOnly? ToDate { get; set; }
        public string? Search { get; set; }
    }

    public class ItemResponse
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public Guid? SupplierId { get; set; }
        public string SupplierName { get; set; } = string.Empty;
        public string PurchaseNumber { get; set; } = string.Empty;
        public string? SupplierReference { get; set; }
        public DateOnly PurchaseDate { get; set; }
        public string Status { get; set; } = string.Empty;
        public string TaxEligibility { get; set; } = string.Empty;
        public decimal SubTotalBase { get; set; }
        public decimal TotalTaxAmount { get; set; }
        public decimal RecoverableTaxAmount { get; set; }
        public decimal NonRecoverableTaxAmount { get; set; }
        public decimal GrandTotal { get; set; }
        public string? PaymentMethod { get; set; }
        public decimal PaidAmount { get; set; }
        public DateTimeOffset? PostedAt { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
    }

    public class PagedResponse
    {
        public List<ItemResponse> Items { get; set; } = new();
        public int TotalCount { get; set; }
        public int Page { get; set; }
        public int PageSize { get; set; }
    }
}
