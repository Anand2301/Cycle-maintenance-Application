using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Inventory.GetInventory;

public class GetInventoryEndpoint : Endpoint<GetInventoryEndpoint.Request, GetInventoryEndpoint.PagedResponse>
{
    private const int DefaultPageSize = 20;
    private const int MaxPageSize = 100;

    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetInventoryEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/inventory");
        Roles("Admin", "Manager", "Employee", "Technician");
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

        var isAdmin = _currentUser.IsAdmin;
        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{CatalogueValidation.EscapeLikePattern(req.Search.Trim())}%";

        var stockStatus = (req.StockStatus ?? "all").Trim().ToLowerInvariant();
        var valuationStatus = string.IsNullOrWhiteSpace(req.ValuationStatus) || string.Equals(req.ValuationStatus.Trim(), "all", StringComparison.OrdinalIgnoreCase)
            ? null
            : req.ValuationStatus.Trim();

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        // Enforce service-center scope for non-Admin staff
        Guid? scopedCenterId = req.ServiceCenterId;
        if (!isAdmin)
        {
            const string userCentersSql = """
                SELECT ServiceCenterId
                FROM public.UserServiceCenters
                WHERE UserId = @UserId
                ORDER BY IsPrimary DESC, AssignedAt ASC
                LIMIT 1;
                """;
            var assignedCenter = await connection.QuerySingleOrDefaultAsync<Guid?>(
                new CommandDefinition(userCentersSql, new { _currentUser.UserId }, cancellationToken: ct));

            if (assignedCenter.HasValue && (!scopedCenterId.HasValue || scopedCenterId.Value != assignedCenter.Value))
            {
                if (scopedCenterId.HasValue)
                {
                    await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Access denied for requested service centre.", ct: ct);
                    return;
                }
                scopedCenterId = assignedCenter.Value;
            }
        }

        const string sql = """
            SELECT
                COUNT(*) AS TotalSkus,
                COALESCE(SUM(CASE WHEN sci.QuantityOnHand = 0 THEN 1 ELSE 0 END), 0) AS OutOfStockCount,
                COALESCE(SUM(CASE WHEN sci.QuantityOnHand > 0 AND sci.QuantityOnHand <= sci.ReorderThreshold THEN 1 ELSE 0 END), 0) AS LowStockCount,
                COALESCE(SUM(CASE WHEN sci.ValuationStatus = 'Unknown' THEN 1 ELSE 0 END), 0) AS UnknownValuationCount,
                COALESCE(SUM(COALESCE(sci.TotalInventoryValue, 0)), 0) AS TotalInventoryValue
            FROM public.ServiceCenterInventory sci
            INNER JOIN public.Products p ON p.Id = sci.ProductId
            WHERE (@ServiceCenterId IS NULL OR sci.ServiceCenterId = @ServiceCenterId)
              AND p.IsActive = TRUE;

            SELECT COUNT(*)
            FROM public.ServiceCenterInventory sci
            INNER JOIN public.Products p ON p.Id = sci.ProductId
            WHERE (@ServiceCenterId IS NULL OR sci.ServiceCenterId = @ServiceCenterId)
              AND p.IsActive = TRUE
              AND (@Search IS NULL OR p.Name ILIKE @Search ESCAPE '\' OR COALESCE(p.Sku, '') ILIKE @Search ESCAPE '\')
              AND (@ValuationStatus IS NULL OR sci.ValuationStatus = @ValuationStatus)
              AND (
                  @StockStatus = 'all'
                  OR (@StockStatus = 'out' AND sci.QuantityOnHand = 0)
                  OR (@StockStatus = 'low' AND sci.QuantityOnHand > 0 AND sci.QuantityOnHand <= sci.ReorderThreshold)
                  OR (@StockStatus = 'in' AND sci.QuantityOnHand > sci.ReorderThreshold)
              );

            SELECT
                sci.Id,
                sci.ServiceCenterId,
                sc.Name AS ServiceCenterName,
                sci.ProductId,
                p.Name AS ProductName,
                p.Sku,
                p.Category,
                p.UnitPrice AS SellingPrice,
                sci.QuantityOnHand,
                sci.ReservedQuantity,
                GREATEST(0, sci.QuantityOnHand - sci.ReservedQuantity) AS AvailableQuantity,
                sci.ReorderThreshold,
                CASE
                    WHEN sci.QuantityOnHand = 0 THEN 'OutOfStock'
                    WHEN sci.QuantityOnHand <= sci.ReorderThreshold THEN 'LowStock'
                    ELSE 'InStock'
                END AS StockAlertStatus,
                sci.AverageUnitCost,
                sci.TotalInventoryValue,
                sci.ValuationStatus,
                sci.LastRestockedAt,
                sci.UpdatedAt
            FROM public.ServiceCenterInventory sci
            INNER JOIN public.Products p ON p.Id = sci.ProductId
            INNER JOIN public.ServiceCenters sc ON sc.Id = sci.ServiceCenterId
            WHERE (@ServiceCenterId IS NULL OR sci.ServiceCenterId = @ServiceCenterId)
              AND p.IsActive = TRUE
              AND (@Search IS NULL OR p.Name ILIKE @Search ESCAPE '\' OR COALESCE(p.Sku, '') ILIKE @Search ESCAPE '\')
              AND (@ValuationStatus IS NULL OR sci.ValuationStatus = @ValuationStatus)
              AND (
                  @StockStatus = 'all'
                  OR (@StockStatus = 'out' AND sci.QuantityOnHand = 0)
                  OR (@StockStatus = 'low' AND sci.QuantityOnHand > 0 AND sci.QuantityOnHand <= sci.ReorderThreshold)
                  OR (@StockStatus = 'in' AND sci.QuantityOnHand > sci.ReorderThreshold)
              )
            ORDER BY
                CASE WHEN sci.QuantityOnHand = 0 THEN 0 WHEN sci.QuantityOnHand <= sci.ReorderThreshold THEN 1 ELSE 2 END ASC,
                LOWER(p.Name) ASC,
                sci.Id ASC
            LIMIT @PageSize OFFSET @Offset;
            """;

        using var multi = await connection.QueryMultipleAsync(
            new CommandDefinition(
                sql,
                new
                {
                    ServiceCenterId = scopedCenterId,
                    Search = searchPattern,
                    StockStatus = stockStatus,
                    ValuationStatus = valuationStatus,
                    PageSize = pageSize,
                    Offset = (page - 1) * pageSize
                },
                cancellationToken: ct));

        var summary = await multi.ReadSingleAsync<SummaryResponse>();
        var totalCount = await multi.ReadSingleAsync<int>();
        var items = (await multi.ReadAsync<ItemResponse>()).ToList();

        summary.ProfitReportingBlocked = summary.UnknownValuationCount > 0;
        if (!isAdmin)
        {
            summary.TotalInventoryValue = null;
            foreach (var item in items)
            {
                item.AverageUnitCost = null;
                item.TotalInventoryValue = null;
            }
        }

        await Send.OkAsync(new PagedResponse
        {
            Items = items,
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize,
            Summary = summary
        }, ct);
    }

    public class Request
    {
        public int? Page { get; set; }
        public int? PageSize { get; set; }
        public Guid? ServiceCenterId { get; set; }
        public string? StockStatus { get; set; }
        public string? ValuationStatus { get; set; }
        public string? Search { get; set; }
    }

    public class SummaryResponse
    {
        public int TotalSkus { get; set; }
        public int OutOfStockCount { get; set; }
        public int LowStockCount { get; set; }
        public int UnknownValuationCount { get; set; }
        public bool ProfitReportingBlocked { get; set; }
        public decimal? TotalInventoryValue { get; set; }
    }

    public class ItemResponse
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public Guid ProductId { get; set; }
        public string ProductName { get; set; } = string.Empty;
        public string? Sku { get; set; }
        public string? Category { get; set; }
        public decimal SellingPrice { get; set; }
        public int QuantityOnHand { get; set; }
        public int ReservedQuantity { get; set; }
        public int AvailableQuantity { get; set; }
        public int ReorderThreshold { get; set; }
        public string StockAlertStatus { get; set; } = string.Empty;
        public decimal? AverageUnitCost { get; set; }
        public decimal? TotalInventoryValue { get; set; }
        public string ValuationStatus { get; set; } = string.Empty;
        public DateTimeOffset? LastRestockedAt { get; set; }
        public DateTimeOffset UpdatedAt { get; set; }
    }

    public class PagedResponse
    {
        public List<ItemResponse> Items { get; set; } = new();
        public int TotalCount { get; set; }
        public int Page { get; set; }
        public int PageSize { get; set; }
        public SummaryResponse Summary { get; set; } = new();
    }
}
