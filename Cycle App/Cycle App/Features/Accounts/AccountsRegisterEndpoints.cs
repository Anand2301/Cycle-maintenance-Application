using Cycle_App.Data;
using CycleMaintenance.Services.Accounts;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Accounts;

public class GetPurchaseRegisterEndpoint : Endpoint<AccountsFilterRequest>
{
    private readonly IDbConnectionFactory _db;
    private readonly AccountsReportingService _reporting;
    public GetPurchaseRegisterEndpoint(IDbConnectionFactory db, AccountsReportingService reporting) { _db = db; _reporting = reporting; }
    public override void Configure() { Get("/api/accounts/purchase-register"); Roles("Admin"); }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        var page = Math.Max(1, req.Page ?? 1);
        var pageSize = Math.Clamp(req.PageSize ?? 25, 1, 100);
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        var completeness = await _reporting.GetCompletenessAsync(conn, null, req.ServiceCenterId, fromDate, toDate, ct);
        const string sql = """
            SELECT COUNT(*) FROM public.Purchases
            WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId) AND Status = 'Posted' AND PurchaseDate BETWEEN @FromDate AND @ToDate;

            SELECT p.Id, p.PurchaseNumber, p.PurchaseDate, COALESCE(s.Name, 'Not specified') AS SupplierName, sc.Name AS ServiceCenterName,
                   p.TaxEligibility, p.SubTotalBase, p.TotalTaxAmount, p.GrandTotal, p.PaymentMethod, p.PaidAmount
            FROM public.Purchases p
            LEFT JOIN public.Suppliers s ON s.Id = p.SupplierId
            INNER JOIN public.ServiceCenters sc ON sc.Id = p.ServiceCenterId
            WHERE (@CenterId IS NULL OR p.ServiceCenterId = @CenterId) AND p.Status = 'Posted' AND p.PurchaseDate BETWEEN @FromDate AND @ToDate
            ORDER BY p.PurchaseDate DESC, p.CreatedAt DESC
            LIMIT @PageSize OFFSET @Offset;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { CenterId = req.ServiceCenterId, FromDate = fromDate, ToDate = toDate, PageSize = pageSize, Offset = (page - 1) * pageSize }, cancellationToken: ct));
        var total = await multi.ReadSingleAsync<int>();
        var items = (await multi.ReadAsync<dynamic>()).ToList();
        await Send.OkAsync(new { fromDate, toDate, totalCount = total, page, pageSize, items, completeness }, ct);
    }
}

public class GetSalesRegisterEndpoint : Endpoint<AccountsFilterRequest>
{
    private readonly IDbConnectionFactory _db;
    private readonly AccountsReportingService _reporting;
    public GetSalesRegisterEndpoint(IDbConnectionFactory db, AccountsReportingService reporting) { _db = db; _reporting = reporting; }
    public override void Configure() { Get("/api/accounts/sales-register"); Roles("Admin"); }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        var page = Math.Max(1, req.Page ?? 1);
        var pageSize = Math.Clamp(req.PageSize ?? 25, 1, 100);
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        var completeness = await _reporting.GetCompletenessAsync(conn, null, req.ServiceCenterId, fromDate, toDate, ct);
        const string sql = """
            SELECT COUNT(*) FROM public.Invoices
            WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId) AND InvoiceStatus NOT IN ('Draft', 'Cancelled')
              AND COALESCE(IssuedAt::date, CreatedAt::date) BETWEEN @FromDate AND @ToDate;

            SELECT Id, InvoiceNumber, COALESCE(IssuedAt::date, CreatedAt::date) AS InvoiceDate,
                   CustomerName, ServiceCenterName, TaxableAmount AS NetAmount, TotalTaxAmount, GrandTotal,
                   AdvanceAppliedAmount, PaidAmount, DueAmount, InvoiceStatus, PaymentStatus, HasUnknownCost
            FROM public.Invoices
            WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId) AND InvoiceStatus NOT IN ('Draft', 'Cancelled')
              AND COALESCE(IssuedAt::date, CreatedAt::date) BETWEEN @FromDate AND @ToDate
            ORDER BY COALESCE(IssuedAt, CreatedAt) DESC
            LIMIT @PageSize OFFSET @Offset;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { CenterId = req.ServiceCenterId, FromDate = fromDate, ToDate = toDate, PageSize = pageSize, Offset = (page - 1) * pageSize }, cancellationToken: ct));
        var total = await multi.ReadSingleAsync<int>();
        var items = (await multi.ReadAsync<dynamic>()).ToList();
        await Send.OkAsync(new { fromDate, toDate, totalCount = total, page, pageSize, items, completeness }, ct);
    }
}

public class GetStockValuationEndpoint : Endpoint<AccountsFilterRequest>
{
    private readonly IDbConnectionFactory _db;
    public GetStockValuationEndpoint(IDbConnectionFactory db) { _db = db; }
    public override void Configure() { Get("/api/accounts/stock-valuation"); Roles("Admin"); }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, _, _, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        const string sql = """
            SELECT sci.Id, sc.Name AS ServiceCenterName, p.Name AS ProductName, p.Sku,
                   sci.QuantityOnHand, sci.AverageUnitCost, sci.TotalInventoryValue, sci.ValuationStatus
            FROM public.ServiceCenterInventory sci
            INNER JOIN public.Products p ON p.Id = sci.ProductId
            INNER JOIN public.ServiceCenters sc ON sc.Id = sci.ServiceCenterId
            WHERE (@CenterId IS NULL OR sci.ServiceCenterId = @CenterId)
            ORDER BY sci.ValuationStatus DESC, LOWER(p.Name) ASC;
            """;

        var items = (await conn.QueryAsync<StockValRow>(new CommandDefinition(sql, new { CenterId = req.ServiceCenterId }, cancellationToken: ct))).ToList();
        var knownItems = items.Where(i => i.ValuationStatus != "Unknown").ToList();
        var unknownItems = items.Where(i => i.ValuationStatus == "Unknown").ToList();
        var knownSubtotal = PurchaseTaxCalculator.Round2(knownItems.Sum(i => i.TotalInventoryValue ?? 0m));

        await Send.OkAsync(new
        {
            asOfUtc = DateTimeOffset.UtcNow,
            knownSubtotal,
            hasUnknownStock = unknownItems.Count > 0,
            unknownCount = unknownItems.Count,
            knownItems,
            unknownItems
        }, ct);
    }

    private sealed class StockValRow
    {
        public Guid Id { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public string ProductName { get; set; } = string.Empty;
        public string? Sku { get; set; }
        public int QuantityOnHand { get; set; }
        public decimal? AverageUnitCost { get; set; }
        public decimal? TotalInventoryValue { get; set; }
        public string ValuationStatus { get; set; } = string.Empty;
    }
}

public class GetProductProfitabilityEndpoint : Endpoint<AccountsFilterRequest>
{
    private readonly IDbConnectionFactory _db;
    public GetProductProfitabilityEndpoint(IDbConnectionFactory db) { _db = db; }
    public override void Configure() { Get("/api/accounts/product-profitability"); Roles("Admin"); }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        const string sql = """
            WITH link_agg AS (
                SELECT InvoiceItemId,
                       SUM(MatchedQuantity) AS MatchedQty,
                       SUM(COALESCE(MatchedCostAmount, 0)) AS MatchedCostTotal,
                       BOOL_OR(CostValuationStatus = 'Unknown') AS HasUnknownLinkCost
                FROM public.InvoiceItemConsumptionLinks
                GROUP BY InvoiceItemId
            )
            SELECT ii.ProductId, p.Name AS ProductName,
                   SUM(ii.Quantity) AS QuantitySold,
                   SUM(ii.TaxableValue) AS NetRevenue,
                   SUM(COALESCE(ii.TotalCostSnapshot, la.MatchedCostTotal, 0)) AS KnownCostTotal,
                   BOOL_OR(
                       ii.CostValuationStatus = 'Unknown'
                       OR ii.PendingConsumptionQuantity > 0
                       OR COALESCE(la.HasUnknownLinkCost, FALSE)
                       OR (ii.CostValuationStatus IS NULL AND COALESCE(la.MatchedQty, 0) < ii.Quantity)
                   ) AS HasUnknownCost
            FROM public.InvoiceItems ii
            INNER JOIN public.Invoices i ON i.Id = ii.InvoiceId
            LEFT JOIN public.Products p ON p.Id = ii.ProductId
            LEFT JOIN link_agg la ON la.InvoiceItemId = ii.Id
            WHERE ii.ItemType = 'Part'
              AND i.InvoiceStatus NOT IN ('Draft', 'Cancelled')
              AND (@CenterId IS NULL OR i.ServiceCenterId = @CenterId)
              AND COALESCE(i.IssuedAt::date, i.CreatedAt::date) BETWEEN @FromDate AND @ToDate
            GROUP BY ii.ProductId, p.Name
            ORDER BY SUM(ii.TaxableValue) DESC;
            """;

        var raw = (await conn.QueryAsync<ProdProfitRaw>(new CommandDefinition(sql, new { CenterId = req.ServiceCenterId, FromDate = fromDate, ToDate = toDate }, cancellationToken: ct))).ToList();
        var items = raw.Select(r => new
        {
            r.ProductId,
            productName = r.ProductName ?? "Part",
            r.QuantitySold,
            r.NetRevenue,
            cost = r.HasUnknownCost ? (decimal?)null : r.KnownCostTotal,
            grossProfit = r.HasUnknownCost ? (decimal?)null : PurchaseTaxCalculator.Round2(r.NetRevenue - r.KnownCostTotal),
            marginPercent = r.HasUnknownCost || r.NetRevenue <= 0m ? (decimal?)null : PurchaseTaxCalculator.Round2(((r.NetRevenue - r.KnownCostTotal) / r.NetRevenue) * 100m),
            r.HasUnknownCost
        }).ToList();

        await Send.OkAsync(new { fromDate, toDate, items }, ct);
    }

    private sealed class ProdProfitRaw
    {
        public Guid? ProductId { get; set; }
        public string? ProductName { get; set; }
        public int QuantitySold { get; set; }
        public decimal NetRevenue { get; set; }
        public decimal KnownCostTotal { get; set; }
        public bool HasUnknownCost { get; set; }
    }
}

public class GetCustomerDuesEndpoint : Endpoint<AccountsFilterRequest>
{
    private readonly IDbConnectionFactory _db;
    public GetCustomerDuesEndpoint(IDbConnectionFactory db) { _db = db; }
    public override void Configure() { Get("/api/accounts/customer-dues"); Roles("Admin"); }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, _, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        const string sql = """
            SELECT Id AS InvoiceId, InvoiceNumber, CustomerName, CustomerPhone, ServiceCenterName,
                   GrandTotal, PaidAmount, DueAmount, InvoiceStatus, IssuedAt
            FROM public.Invoices
            WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId)
              AND InvoiceStatus NOT IN ('Draft', 'Cancelled')
              AND DueAmount > 0
              AND COALESCE(IssuedAt::date, CreatedAt::date) <= @AsOfDate
            ORDER BY IssuedAt ASC;

            SELECT ta.Id AS AdvanceId, ta.TicketId, t.TicketNumber, cp.Name AS CustomerName,
                   ta.PaymentMethod, ta.Amount, ta.AppliedAmount, (ta.Amount - ta.AppliedAmount) AS UnappliedAmount, ta.ReceivedAt
            FROM public.TicketAdvances ta
            INNER JOIN public.Tickets t ON t.Id = ta.TicketId
            INNER JOIN public.CustomerProfiles cp ON cp.Id = ta.CustomerId
            WHERE (@CenterId IS NULL OR ta.ServiceCenterId = @CenterId)
              AND ta.AppliedAmount < ta.Amount
              AND ta.ReceivedAt::date <= @AsOfDate
            ORDER BY ta.ReceivedAt ASC;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { CenterId = req.ServiceCenterId, AsOfDate = toDate }, cancellationToken: ct));
        var dueInvoices = (await multi.ReadAsync<dynamic>()).ToList();
        var unappliedAdvances = (await multi.ReadAsync<dynamic>()).ToList();

        await Send.OkAsync(new { asOfDate = toDate, dueInvoices, unappliedAdvances }, ct);
    }
}

public class GetSupplierDuesEndpoint : Endpoint<AccountsFilterRequest>
{
    private readonly IDbConnectionFactory _db;
    public GetSupplierDuesEndpoint(IDbConnectionFactory db) { _db = db; }
    public override void Configure() { Get("/api/accounts/supplier-dues"); Roles("Admin"); }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, _, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        const string sql = """
            SELECT s.Id AS SupplierId, s.Name AS SupplierName, s.Phone,
                   COUNT(p.Id) AS PostedPurchaseCount,
                   COALESCE(SUM(p.GrandTotal), 0) AS TotalPurchased,
                   COALESCE(SUM(p.PaidAmount), 0) AS TotalPaid,
                   COALESCE(SUM(p.GrandTotal - p.PaidAmount), 0) AS DueAmount
            FROM public.Suppliers s
            LEFT JOIN public.Purchases p ON p.SupplierId = s.Id AND p.Status = 'Posted'
              AND (@CenterId IS NULL OR p.ServiceCenterId = @CenterId)
              AND p.PurchaseDate <= @AsOfDate
            GROUP BY s.Id, s.Name, s.Phone
            HAVING COUNT(p.Id) > 0
            ORDER BY s.Name ASC;
            """;

        var items = (await conn.QueryAsync<dynamic>(new CommandDefinition(sql, new { CenterId = req.ServiceCenterId, AsOfDate = toDate }, cancellationToken: ct))).ToList();
        await Send.OkAsync(new { asOfDate = toDate, policyNote = "Full-payment purchase policy enforced; supplier dues are normally zero.", items }, ct);
    }
}

public class GetGstSummaryEndpoint : Endpoint<AccountsFilterRequest>
{
    private readonly IDbConnectionFactory _db;
    public GetGstSummaryEndpoint(IDbConnectionFactory db) { _db = db; }
    public override void Configure() { Get("/api/accounts/gst-summary"); Roles("Admin"); }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        const string sql = """
            SELECT pi.GstRate,
                   p.TaxEligibility,
                   COALESCE(SUM(pi.BaseAmount), 0) AS BaseAmount,
                   COALESCE(SUM(pi.TaxAmount), 0) AS TaxAmount
            FROM public.PurchaseItems pi
            INNER JOIN public.Purchases p ON p.Id = pi.PurchaseId
            WHERE p.Status = 'Posted'
              AND (@CenterId IS NULL OR p.ServiceCenterId = @CenterId)
              AND p.PurchaseDate BETWEEN @FromDate AND @ToDate
            GROUP BY pi.GstRate, p.TaxEligibility
            ORDER BY pi.GstRate ASC, p.TaxEligibility ASC;

            SELECT ii.GstRate,
                   COALESCE(SUM(ii.TaxableValue), 0) AS TaxableAmount,
                   COALESCE(SUM(ii.CgstAmount + ii.SgstAmount + ii.IgstAmount), 0) AS TaxAmount
            FROM public.InvoiceItems ii
            INNER JOIN public.Invoices i ON i.Id = ii.InvoiceId
            WHERE i.InvoiceStatus NOT IN ('Draft', 'Cancelled')
              AND (@CenterId IS NULL OR i.ServiceCenterId = @CenterId)
              AND COALESCE(i.IssuedAt::date, i.CreatedAt::date) BETWEEN @FromDate AND @ToDate
            GROUP BY ii.GstRate
            ORDER BY ii.GstRate ASC;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { CenterId = req.ServiceCenterId, FromDate = fromDate, ToDate = toDate }, cancellationToken: ct));
        var inputByRate = (await multi.ReadAsync<InputGstRow>()).ToList();
        var outputByRate = (await multi.ReadAsync<OutputGstRow>()).ToList();

        var eligibleInput = PurchaseTaxCalculator.Round2(inputByRate.Where(x => x.TaxEligibility == "Eligible").Sum(x => x.TaxAmount));
        var ineligibleInput = PurchaseTaxCalculator.Round2(inputByRate.Where(x => x.TaxEligibility == "Ineligible").Sum(x => x.TaxAmount));
        var unknownInput = PurchaseTaxCalculator.Round2(inputByRate.Where(x => x.TaxEligibility == "Unknown").Sum(x => x.TaxAmount));
        var totalOutput = PurchaseTaxCalculator.Round2(outputByRate.Sum(x => x.TaxAmount));

        await Send.OkAsync(new
        {
            fromDate,
            toDate,
            eligibleInputTax = eligibleInput,
            ineligibleInputTax = ineligibleInput,
            unknownInputTax = unknownInput,
            totalOutputTaxProvisional = totalOutput,
            provisionalNetDifference = PurchaseTaxCalculator.Round2(totalOutput - eligibleInput),
            disclaimer = "Provisional GST tracking summary only. Not a statutory GST return; ITC eligibility requires accountant confirmation.",
            inputByRate,
            outputByRate
        }, ct);
    }

    private sealed class InputGstRow
    {
        public decimal GstRate { get; set; }
        public string TaxEligibility { get; set; } = string.Empty;
        public decimal BaseAmount { get; set; }
        public decimal TaxAmount { get; set; }
    }

    private sealed class OutputGstRow
    {
        public decimal GstRate { get; set; }
        public decimal TaxableAmount { get; set; }
        public decimal TaxAmount { get; set; }
    }
}
