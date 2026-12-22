using Cycle_App.Common.Errors;
using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Purchases.GetPurchase;

public class GetPurchaseEndpoint : EndpointWithoutRequest<GetPurchaseEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetPurchaseEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/purchases/{id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid purchase ID.", "id", ErrorCodes.InvalidInputFormat, "Purchase ID must be a valid GUID.", ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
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
                p.PaymentReference,
                p.PaidAmount,
                p.Notes,
                p.PostedAt,
                p.PostedBy,
                p.JournalEntryId,
                p.CreatedAt,
                p.CreatedBy
            FROM public.Purchases p
            LEFT JOIN public.Suppliers s ON s.Id = p.SupplierId
            INNER JOIN public.ServiceCenters sc ON sc.Id = p.ServiceCenterId
            WHERE p.Id = @Id;

            SELECT
                pi.Id,
                pi.ProductId,
                pi.ProductNameSnapshot AS ProductName,
                pi.SkuSnapshot AS Sku,
                pi.HsnSacCodeSnapshot AS HsnSacCode,
                pi.Quantity,
                pi.TaxMode,
                pi.EnteredUnitCost,
                pi.GstRate,
                pi.BaseAmount,
                pi.TaxAmount,
                pi.GrossAmount,
                pi.InventoryCostAmount,
                pi.UnitInventoryCost
            FROM public.PurchaseItems pi
            WHERE pi.PurchaseId = @Id
            ORDER BY pi.CreatedAt ASC, pi.Id ASC;
            """;

        using var multi = await connection.QueryMultipleAsync(
            new CommandDefinition(sql, new { Id = id }, cancellationToken: ct));

        var purchase = await multi.ReadSingleOrDefaultAsync<Response>();
        if (purchase is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Purchase not found.", ct: ct);
            return;
        }

        purchase.Items = (await multi.ReadAsync<ItemResponse>()).ToList();
        await Send.OkAsync(purchase, ct);
    }

    public new class Response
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
        public string? PaymentReference { get; set; }
        public decimal PaidAmount { get; set; }
        public string? Notes { get; set; }
        public DateTimeOffset? PostedAt { get; set; }
        public Guid? PostedBy { get; set; }
        public Guid? JournalEntryId { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
        public Guid CreatedBy { get; set; }
        public List<ItemResponse> Items { get; set; } = new();
    }

    public class ItemResponse
    {
        public Guid Id { get; set; }
        public Guid ProductId { get; set; }
        public string ProductName { get; set; } = string.Empty;
        public string? Sku { get; set; }
        public string? HsnSacCode { get; set; }
        public int Quantity { get; set; }
        public string TaxMode { get; set; } = string.Empty;
        public decimal EnteredUnitCost { get; set; }
        public decimal GstRate { get; set; }
        public decimal BaseAmount { get; set; }
        public decimal TaxAmount { get; set; }
        public decimal GrossAmount { get; set; }
        public decimal InventoryCostAmount { get; set; }
        public decimal UnitInventoryCost { get; set; }
    }
}
