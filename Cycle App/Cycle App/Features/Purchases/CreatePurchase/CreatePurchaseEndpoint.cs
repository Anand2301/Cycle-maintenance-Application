using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Purchases.CreatePurchase;

public class CreatePurchaseEndpoint : Endpoint<CreatePurchaseEndpoint.Request, CreatePurchaseEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public CreatePurchaseEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Post("/api/purchases");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        var serviceCenterId = req.ServiceCenterId ?? await ResolveDefaultServiceCenterIdAsync(connection, transaction, _currentUser.UserId, ct);
        if (serviceCenterId == Guid.Empty)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "No active service centre found.", "serviceCenterId", ErrorCodes.ValidationError, "Service centre is required.", ct);
            return;
        }

        const string centerSql = "SELECT Id, Name FROM public.ServiceCenters WHERE Id = @Id AND IsActive = TRUE;";
        var center = await connection.QuerySingleOrDefaultAsync<(Guid Id, string Name)>(
            new CommandDefinition(centerSql, new { Id = serviceCenterId }, transaction: transaction, cancellationToken: ct));

        if (center.Id == Guid.Empty)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Selected service centre does not exist or is inactive.", "serviceCenterId", ErrorCodes.ValidationError, "Inactive or missing service centre.", ct);
            return;
        }

        string supplierName = "Not specified";
        if (req.SupplierId.HasValue && req.SupplierId.Value != Guid.Empty)
        {
            const string supplierSql = "SELECT Id, Name, IsActive FROM public.Suppliers WHERE Id = @Id;";
            var supplier = await connection.QuerySingleOrDefaultAsync<(Guid Id, string Name, bool IsActive)>(
                new CommandDefinition(supplierSql, new { Id = req.SupplierId.Value }, transaction: transaction, cancellationToken: ct));

            if (supplier.Id == Guid.Empty)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Supplier not found.", "supplierId", ErrorCodes.NotFound, "Supplier not found.", ct);
                return;
            }

            if (!supplier.IsActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Selected supplier is inactive.", "supplierId", ErrorCodes.ValidationError, "Supplier is inactive.", ct);
                return;
            }

            supplierName = supplier.Name;
        }

        var productIds = req.Items.Select(i => i.ProductId).Distinct().ToArray();
        const string productsSql = """
            SELECT Id, Name, Sku, HsnSacCode, IsActive
            FROM public.Products
            WHERE Id = ANY(@Ids);
            """;

        var products = (await connection.QueryAsync<(Guid Id, string Name, string? Sku, string? HsnSacCode, bool IsActive)>(
            new CommandDefinition(productsSql, new { Ids = productIds }, transaction: transaction, cancellationToken: ct)))
            .ToDictionary(p => p.Id);

        foreach (var item in req.Items)
        {
            if (!products.TryGetValue(item.ProductId, out var prod))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, $"Product {item.ProductId} not found.", "items", ErrorCodes.NotFound, "Product not found.", ct);
                return;
            }
            if (!prod.IsActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"Product '{prod.Name}' is inactive.", "items", ErrorCodes.ValidationError, "Inactive product.", ct);
                return;
            }
            if (string.IsNullOrWhiteSpace(prod.Sku) || string.IsNullOrWhiteSpace(prod.HsnSacCode))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.ValidationError,
                    $"Product '{prod.Name}' is missing SKU or HSN/SAC code. Update it in Parts Catalogue before purchasing.",
                    "items",
                    ErrorCodes.ValidationError,
                    "Product SKU and HSN/SAC code are required.",
                    ct);
                return;
            }
        }

        var taxEligibility = PurchaseTaxCalculator.NormalizeTaxEligibility(req.TaxEligibility);
        var calculatedLines = new List<(ItemRequest Req, string ProductName, string Sku, string HsnSacCode, string TaxMode, PurchaseLineCalculation Calc)>();

        decimal subTotalBase = 0m;
        decimal totalTax = 0m;
        decimal recoverableTax = 0m;
        decimal nonRecoverableTax = 0m;
        decimal grandTotal = 0m;

        foreach (var item in req.Items)
        {
            var mode = PurchaseTaxCalculator.NormalizeTaxMode(item.TaxMode);
            var calc = PurchaseTaxCalculator.CalculateLine(
                item.Quantity,
                item.EnteredUnitCost,
                mode,
                item.GstRate,
                taxEligibility);

            subTotalBase += calc.BaseAmount;
            totalTax += calc.TaxAmount;
            recoverableTax += calc.RecoverableTaxAmount;
            nonRecoverableTax += calc.NonRecoverableTaxAmount;
            grandTotal += calc.GrossAmount;

            var prod = products[item.ProductId];
            calculatedLines.Add((item, prod.Name, prod.Sku!.Trim(), prod.HsnSacCode!.Trim(), mode, calc));
        }

        var purchaseNumber = $"PUR-{DateTimeOffset.UtcNow:yyyyMMdd}-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
        var purchaseDate = req.PurchaseDate ?? DateOnly.FromDateTime(DateTime.UtcNow);
        var normalizedSupplierId = req.SupplierId.HasValue && req.SupplierId.Value != Guid.Empty ? req.SupplierId : null;

        const string insertPurchaseSql = """
            INSERT INTO public.Purchases (
                ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate,
                Status, TaxEligibility, SubTotalBase, TotalTaxAmount, RecoverableTaxAmount,
                NonRecoverableTaxAmount, GrandTotal, Notes, CreatedBy,
                IncomingBatchId, IncomingGroupKey, BatchIdempotencyKey
            )
            VALUES (
                @ServiceCenterId, @SupplierId, @PurchaseNumber, @SupplierReference, @PurchaseDate,
                'Draft', @TaxEligibility, @SubTotalBase, @TotalTaxAmount, @RecoverableTaxAmount,
                @NonRecoverableTaxAmount, @GrandTotal, @Notes, @CreatedBy,
                @IncomingBatchId, @IncomingGroupKey, @BatchIdempotencyKey
            )
            RETURNING Id, CreatedAt;
            """;

        var inserted = await connection.QuerySingleAsync<(Guid Id, DateTimeOffset CreatedAt)>(
            new CommandDefinition(
                insertPurchaseSql,
                new
                {
                    ServiceCenterId = serviceCenterId,
                    SupplierId = normalizedSupplierId,
                    PurchaseNumber = purchaseNumber,
                    SupplierReference = string.IsNullOrWhiteSpace(req.SupplierReference) ? null : req.SupplierReference.Trim(),
                    PurchaseDate = purchaseDate,
                    TaxEligibility = taxEligibility,
                    SubTotalBase = subTotalBase,
                    TotalTaxAmount = totalTax,
                    RecoverableTaxAmount = recoverableTax,
                    NonRecoverableTaxAmount = nonRecoverableTax,
                    GrandTotal = grandTotal,
                    Notes = string.IsNullOrWhiteSpace(req.Notes) ? null : req.Notes.Trim(),
                    CreatedBy = _currentUser.UserId,
                    req.IncomingBatchId,
                    IncomingGroupKey = string.IsNullOrWhiteSpace(req.IncomingGroupKey) ? null : req.IncomingGroupKey.Trim(),
                    BatchIdempotencyKey = string.IsNullOrWhiteSpace(req.BatchIdempotencyKey) ? null : req.BatchIdempotencyKey.Trim()
                },
                transaction: transaction,
                cancellationToken: ct));

        const string insertItemSql = """
            INSERT INTO public.PurchaseItems (
                PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
                Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount,
                InventoryCostAmount, UnitInventoryCost
            )
            VALUES (
                @PurchaseId, @ProductId, @ProductNameSnapshot, @SkuSnapshot, @HsnSacCodeSnapshot,
                @Quantity, @TaxMode, @EnteredUnitCost, @GstRate, @BaseAmount, @TaxAmount, @GrossAmount,
                @InventoryCostAmount, @UnitInventoryCost
            )
            RETURNING Id;
            """;

        var responseItems = new List<ItemResponse>();
        foreach (var line in calculatedLines)
        {
            var itemId = await connection.QuerySingleAsync<Guid>(
                new CommandDefinition(
                    insertItemSql,
                    new
                    {
                        PurchaseId = inserted.Id,
                        line.Req.ProductId,
                        ProductNameSnapshot = line.ProductName,
                        SkuSnapshot = line.Sku,
                        HsnSacCodeSnapshot = line.HsnSacCode,
                        line.Req.Quantity,
                        line.TaxMode,
                        line.Req.EnteredUnitCost,
                        line.Req.GstRate,
                        line.Calc.BaseAmount,
                        line.Calc.TaxAmount,
                        line.Calc.GrossAmount,
                        line.Calc.InventoryCostAmount,
                        line.Calc.UnitInventoryCost
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            responseItems.Add(new ItemResponse
            {
                Id = itemId,
                ProductId = line.Req.ProductId,
                ProductName = line.ProductName,
                Sku = line.Sku,
                HsnSacCode = line.HsnSacCode,
                Quantity = line.Req.Quantity,
                TaxMode = line.TaxMode,
                EnteredUnitCost = line.Req.EnteredUnitCost,
                GstRate = line.Req.GstRate,
                BaseAmount = line.Calc.BaseAmount,
                TaxAmount = line.Calc.TaxAmount,
                GrossAmount = line.Calc.GrossAmount,
                InventoryCostAmount = line.Calc.InventoryCostAmount,
                UnitInventoryCost = line.Calc.UnitInventoryCost
            });
        }

        await transaction.CommitAsync(ct);

        await Send.ResponseAsync(new Response
        {
            Id = inserted.Id,
            ServiceCenterId = serviceCenterId,
            ServiceCenterName = center.Name,
            SupplierId = normalizedSupplierId,
            SupplierName = supplierName,
            PurchaseNumber = purchaseNumber,
            SupplierReference = string.IsNullOrWhiteSpace(req.SupplierReference) ? null : req.SupplierReference.Trim(),
            PurchaseDate = purchaseDate,
            Status = "Draft",
            TaxEligibility = taxEligibility,
            SubTotalBase = subTotalBase,
            TotalTaxAmount = totalTax,
            RecoverableTaxAmount = recoverableTax,
            NonRecoverableTaxAmount = nonRecoverableTax,
            GrandTotal = grandTotal,
            CreatedAt = inserted.CreatedAt,
            Items = responseItems
        }, StatusCodes.Status201Created, ct);
    }

    private static async Task<Guid> ResolveDefaultServiceCenterIdAsync(
        System.Data.IDbConnection connection,
        System.Data.IDbTransaction transaction,
        Guid userId,
        CancellationToken ct)
    {
        const string userCenterSql = """
            SELECT usc.ServiceCenterId
            FROM public.UserServiceCenters usc
            INNER JOIN public.ServiceCenters sc ON sc.Id = usc.ServiceCenterId
            WHERE usc.UserId = @UserId AND sc.IsActive = TRUE
            ORDER BY usc.IsPrimary DESC, usc.AssignedAt ASC
            LIMIT 1;
            """;

        var centerId = await connection.QuerySingleOrDefaultAsync<Guid?>(
            new CommandDefinition(userCenterSql, new { UserId = userId }, transaction: transaction, cancellationToken: ct));

        if (centerId.HasValue && centerId.Value != Guid.Empty)
            return centerId.Value;

        const string fallbackSql = """
            SELECT Id
            FROM public.ServiceCenters
            WHERE IsActive = TRUE
            ORDER BY CASE WHEN Code = 'MAIN' THEN 0 ELSE 1 END, CreatedAt ASC
            LIMIT 1;
            """;

        return await connection.QuerySingleOrDefaultAsync<Guid>(
            new CommandDefinition(fallbackSql, transaction: transaction, cancellationToken: ct));
    }

    public class Request
    {
        public Guid? ServiceCenterId { get; set; }
        public Guid? SupplierId { get; set; }
        public string? SupplierReference { get; set; }
        public DateOnly? PurchaseDate { get; set; }
        public string? TaxEligibility { get; set; }
        public string? Notes { get; set; }
        public Guid? IncomingBatchId { get; set; }
        public string? IncomingGroupKey { get; set; }
        public string? BatchIdempotencyKey { get; set; }
        public List<ItemRequest> Items { get; set; } = new();
    }

    public class ItemRequest
    {
        public Guid ProductId { get; set; }
        public int Quantity { get; set; }
        public decimal EnteredUnitCost { get; set; }
        public string TaxMode { get; set; } = PurchaseTaxCalculator.TaxModeExclusive;
        public decimal GstRate { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.SupplierReference)
                .MaximumLength(100).WithMessage("Supplier reference cannot exceed 100 characters.")
                .When(x => !string.IsNullOrWhiteSpace(x.SupplierReference));

            RuleFor(x => x.TaxEligibility)
                .Must(e => string.IsNullOrWhiteSpace(e) ||
                           string.Equals(e.Trim(), "Unknown", StringComparison.OrdinalIgnoreCase) ||
                           string.Equals(e.Trim(), "Eligible", StringComparison.OrdinalIgnoreCase) ||
                           string.Equals(e.Trim(), "Ineligible", StringComparison.OrdinalIgnoreCase))
                .WithMessage("Tax eligibility must be Unknown, Eligible, or Ineligible.");

            RuleFor(x => x.Items)
                .NotEmpty().WithMessage("At least one purchase item is required.");

            RuleForEach(x => x.Items).ChildRules(item =>
            {
                item.RuleFor(i => i.ProductId)
                    .NotEmpty().WithMessage("Product is required.");
                item.RuleFor(i => i.Quantity)
                    .GreaterThan(0).WithMessage("Quantity must be greater than zero.")
                    .LessThanOrEqualTo(1_000_000).WithMessage("Quantity exceeds maximum allowed.");
                item.RuleFor(i => i.EnteredUnitCost)
                    .GreaterThanOrEqualTo(0m).WithMessage("Unit cost must be non-negative.")
                    .LessThanOrEqualTo(CatalogueValidation.MaxMonetaryAmount).WithMessage("Unit cost exceeds maximum allowed.")
                    .Must(CatalogueValidation.HasAtMostTwoDecimalPlaces).WithMessage("Unit cost cannot have more than two decimal places.");
                item.RuleFor(i => i.TaxMode)
                    .Must(m => string.Equals(m?.Trim(), "Exclusive", StringComparison.OrdinalIgnoreCase) ||
                               string.Equals(m?.Trim(), "Inclusive", StringComparison.OrdinalIgnoreCase))
                    .WithMessage("Tax mode must be Exclusive or Inclusive.");
                item.RuleFor(i => i.GstRate)
                    .InclusiveBetween(0m, 100m).WithMessage("GST rate must be between 0 and 100.")
                    .Must(CatalogueValidation.HasAtMostTwoDecimalPlaces).WithMessage("GST rate cannot have more than two decimal places.");
            });
        }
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
        public DateTimeOffset CreatedAt { get; set; }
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
