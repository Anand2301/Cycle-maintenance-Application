using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Purchases.IncomingBatch;

public class CreateIncomingBatchEndpoint : Endpoint<CreateIncomingBatchEndpoint.Request, CreateIncomingBatchEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public CreateIncomingBatchEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Post("/api/purchases/batch");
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

        var serviceCenterId = req.ServiceCenterId.HasValue && req.ServiceCenterId.Value != Guid.Empty
            ? req.ServiceCenterId.Value
            : await ResolveDefaultServiceCenterIdAsync(connection, transaction, _currentUser.UserId, ct);

        if (serviceCenterId == Guid.Empty)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "No active service centre found.", "serviceCenterId", ErrorCodes.ValidationError, "Active service centre is required.", ct);
            return;
        }

        const string centerSql = "SELECT Id, Name, IsActive FROM public.ServiceCenters WHERE Id = @Id;";
        var center = await connection.QuerySingleOrDefaultAsync<(Guid Id, string Name, bool IsActive)>(
            new CommandDefinition(centerSql, new { Id = serviceCenterId }, transaction: transaction, cancellationToken: ct));

        if (center.Id == Guid.Empty || !center.IsActive)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Selected service centre is invalid or inactive.", "serviceCenterId", ErrorCodes.ValidationError, "Invalid service centre.", ct);
            return;
        }

        var batchIdempotencyKey = string.IsNullOrWhiteSpace(req.BatchIdempotencyKey) ? null : req.BatchIdempotencyKey.Trim();
        if (!string.IsNullOrWhiteSpace(batchIdempotencyKey))
        {
            var existing = await LoadBatchByIdempotencyKeyAsync(connection, transaction, serviceCenterId, batchIdempotencyKey, center.Name, ct);
            if (existing is not null)
            {
                await transaction.CommitAsync(ct);
                existing.IdempotentReplay = true;
                await Send.OkAsync(existing, ct);
                return;
            }
        }

        // Validate distinct non-null suppliers
        var supplierIds = req.Groups
            .Where(g => g.SupplierId.HasValue && g.SupplierId.Value != Guid.Empty)
            .Select(g => g.SupplierId!.Value)
            .Distinct()
            .ToArray();

        var suppliers = new Dictionary<Guid, (Guid Id, string Name, bool IsActive)>();
        if (supplierIds.Length > 0)
        {
            const string suppliersSql = "SELECT Id, Name, IsActive FROM public.Suppliers WHERE Id = ANY(@Ids);";
            suppliers = (await connection.QueryAsync<(Guid Id, string Name, bool IsActive)>(
                new CommandDefinition(suppliersSql, new { Ids = supplierIds }, transaction: transaction, cancellationToken: ct)))
                .ToDictionary(s => s.Id);

            foreach (var sid in supplierIds)
            {
                if (!suppliers.TryGetValue(sid, out var sup))
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, $"Supplier {sid} not found.", "groups", ErrorCodes.NotFound, "Supplier not found.", ct);
                    return;
                }
                if (!sup.IsActive)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"Supplier '{sup.Name}' is inactive.", "groups", ErrorCodes.ValidationError, "Supplier is inactive.", ct);
                    return;
                }
            }
        }

        // Validate all distinct products exist, are active, and have SKU + HSN
        var productIds = req.Groups.SelectMany(g => g.Items).Select(i => i.ProductId).Distinct().ToArray();
        const string productsSql = """
            SELECT Id, Name, Sku, HsnSacCode, IsActive
            FROM public.Products
            WHERE Id = ANY(@Ids);
            """;

        var products = (await connection.QueryAsync<(Guid Id, string Name, string? Sku, string? HsnSacCode, bool IsActive)>(
            new CommandDefinition(productsSql, new { Ids = productIds }, transaction: transaction, cancellationToken: ct)))
            .ToDictionary(p => p.Id);

        foreach (var pid in productIds)
        {
            if (!products.TryGetValue(pid, out var prod))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, $"Product {pid} not found.", "groups", ErrorCodes.NotFound, "Product not found.", ct);
                return;
            }
            if (!prod.IsActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"Product '{prod.Name}' is inactive.", "groups", ErrorCodes.ValidationError, "Inactive product.", ct);
                return;
            }
            if (string.IsNullOrWhiteSpace(prod.Sku) || string.IsNullOrWhiteSpace(prod.HsnSacCode))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.ValidationError,
                    $"Product '{prod.Name}' is missing SKU or HSN/SAC code. Update it in Parts Catalogue before purchasing.",
                    "groups",
                    ErrorCodes.ValidationError,
                    "Product SKU and HSN/SAC code are required.",
                    ct);
                return;
            }
        }

        var incomingBatchId = Guid.NewGuid();
        var groupResponses = new List<GroupResponse>();
        var usedGroupKeys = new HashSet<string>(StringComparer.OrdinalIgnoreCase);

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

        for (var idx = 0; idx < req.Groups.Count; idx++)
        {
            var group = req.Groups[idx];
            var rawGroupKey = string.IsNullOrWhiteSpace(group.GroupKey) ? $"group-{idx + 1}" : group.GroupKey.Trim();
            if (!usedGroupKeys.Add(rawGroupKey))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"Duplicate incoming group key '{rawGroupKey}'.", "groups", ErrorCodes.ValidationError, "Group keys must be unique within a batch.", ct);
                return;
            }

            var taxEligibility = PurchaseTaxCalculator.NormalizeTaxEligibility(group.TaxEligibility);
            decimal subTotalBase = 0m, totalTax = 0m, recoverableTax = 0m, nonRecoverableTax = 0m, grandTotal = 0m;
            var calculatedLines = new List<(ItemRequest Req, string ProductName, string Sku, string HsnSacCode, string TaxMode, PurchaseLineCalculation Calc)>();

            foreach (var item in group.Items)
            {
                var mode = PurchaseTaxCalculator.NormalizeTaxMode(item.TaxMode);
                var calc = PurchaseTaxCalculator.CalculateLine(item.Quantity, item.EnteredUnitCost, mode, item.GstRate, taxEligibility);
                subTotalBase += calc.BaseAmount;
                totalTax += calc.TaxAmount;
                recoverableTax += calc.RecoverableTaxAmount;
                nonRecoverableTax += calc.NonRecoverableTaxAmount;
                grandTotal += calc.GrossAmount;

                var prod = products[item.ProductId];
                calculatedLines.Add((item, prod.Name, prod.Sku!.Trim(), prod.HsnSacCode!.Trim(), mode, calc));
            }

            var normalizedSupplierId = group.SupplierId.HasValue && group.SupplierId.Value != Guid.Empty ? group.SupplierId : null;
            var supplierName = normalizedSupplierId.HasValue ? suppliers[normalizedSupplierId.Value].Name : "Not specified";
            var purchaseNumber = $"PUR-{DateTimeOffset.UtcNow:yyyyMMdd}-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
            var purchaseDate = group.PurchaseDate ?? DateOnly.FromDateTime(DateTime.UtcNow);
            var supplierReference = string.IsNullOrWhiteSpace(group.SupplierReference) ? null : group.SupplierReference.Trim();

            var inserted = await connection.QuerySingleAsync<(Guid Id, DateTimeOffset CreatedAt)>(
                new CommandDefinition(
                    insertPurchaseSql,
                    new
                    {
                        ServiceCenterId = serviceCenterId,
                        SupplierId = normalizedSupplierId,
                        PurchaseNumber = purchaseNumber,
                        SupplierReference = supplierReference,
                        PurchaseDate = purchaseDate,
                        TaxEligibility = taxEligibility,
                        SubTotalBase = subTotalBase,
                        TotalTaxAmount = totalTax,
                        RecoverableTaxAmount = recoverableTax,
                        NonRecoverableTaxAmount = nonRecoverableTax,
                        GrandTotal = grandTotal,
                        Notes = string.IsNullOrWhiteSpace(group.Notes) ? null : group.Notes.Trim(),
                        CreatedBy = _currentUser.UserId,
                        IncomingBatchId = incomingBatchId,
                        IncomingGroupKey = rawGroupKey,
                        BatchIdempotencyKey = batchIdempotencyKey
                    },
                    transaction: transaction,
                    cancellationToken: ct));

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

            groupResponses.Add(new GroupResponse
            {
                PurchaseId = inserted.Id,
                IncomingGroupKey = rawGroupKey,
                SupplierId = normalizedSupplierId,
                SupplierName = supplierName,
                PurchaseNumber = purchaseNumber,
                SupplierReference = supplierReference,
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
            });
        }

        await transaction.CommitAsync(ct);

        await Send.ResponseAsync(new Response
        {
            IncomingBatchId = incomingBatchId,
            ServiceCenterId = serviceCenterId,
            ServiceCenterName = center.Name,
            IdempotentReplay = false,
            TotalGroups = groupResponses.Count,
            BatchGrandTotal = PurchaseTaxCalculator.Round2(groupResponses.Sum(g => g.GrandTotal)),
            Groups = groupResponses
        }, StatusCodes.Status201Created, ct);
    }

    private static async Task<Response?> LoadBatchByIdempotencyKeyAsync(
        System.Data.IDbConnection connection,
        System.Data.IDbTransaction transaction,
        Guid serviceCenterId,
        string batchIdempotencyKey,
        string serviceCenterName,
        CancellationToken ct)
    {
        const string purchasesSql = """
            SELECT
                p.Id AS PurchaseId,
                p.IncomingBatchId,
                COALESCE(p.IncomingGroupKey, '') AS IncomingGroupKey,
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
                p.CreatedAt
            FROM public.Purchases p
            LEFT JOIN public.Suppliers s ON s.Id = p.SupplierId
            WHERE p.ServiceCenterId = @ServiceCenterId
              AND p.BatchIdempotencyKey = @BatchIdempotencyKey
            ORDER BY p.CreatedAt ASC, p.Id ASC;
            """;

        var purchases = (await connection.QueryAsync<GroupRow>(
            new CommandDefinition(purchasesSql, new { ServiceCenterId = serviceCenterId, BatchIdempotencyKey = batchIdempotencyKey }, transaction: transaction, cancellationToken: ct))).ToList();

        if (purchases.Count == 0)
            return null;

        var purchaseIds = purchases.Select(p => p.PurchaseId).ToArray();
        const string itemsSql = """
            SELECT
                pi.Id,
                pi.PurchaseId,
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
            WHERE pi.PurchaseId = ANY(@PurchaseIds)
            ORDER BY pi.CreatedAt ASC, pi.Id ASC;
            """;

        var itemsByPurchase = (await connection.QueryAsync<ItemRow>(
            new CommandDefinition(itemsSql, new { PurchaseIds = purchaseIds }, transaction: transaction, cancellationToken: ct)))
            .GroupBy(i => i.PurchaseId)
            .ToDictionary(g => g.Key, g => g.Select(i => new ItemResponse
            {
                Id = i.Id,
                ProductId = i.ProductId,
                ProductName = i.ProductName,
                Sku = i.Sku,
                HsnSacCode = i.HsnSacCode,
                Quantity = i.Quantity,
                TaxMode = i.TaxMode,
                EnteredUnitCost = i.EnteredUnitCost,
                GstRate = i.GstRate,
                BaseAmount = i.BaseAmount,
                TaxAmount = i.TaxAmount,
                GrossAmount = i.GrossAmount,
                InventoryCostAmount = i.InventoryCostAmount,
                UnitInventoryCost = i.UnitInventoryCost
            }).ToList());

        var groups = purchases.Select(p => new GroupResponse
        {
            PurchaseId = p.PurchaseId,
            IncomingGroupKey = p.IncomingGroupKey,
            SupplierId = p.SupplierId,
            SupplierName = p.SupplierName,
            PurchaseNumber = p.PurchaseNumber,
            SupplierReference = p.SupplierReference,
            PurchaseDate = p.PurchaseDate,
            Status = p.Status,
            TaxEligibility = p.TaxEligibility,
            SubTotalBase = p.SubTotalBase,
            TotalTaxAmount = p.TotalTaxAmount,
            RecoverableTaxAmount = p.RecoverableTaxAmount,
            NonRecoverableTaxAmount = p.NonRecoverableTaxAmount,
            GrandTotal = p.GrandTotal,
            CreatedAt = p.CreatedAt,
            Items = itemsByPurchase.GetValueOrDefault(p.PurchaseId) ?? new()
        }).ToList();

        return new Response
        {
            IncomingBatchId = purchases[0].IncomingBatchId ?? Guid.Empty,
            ServiceCenterId = serviceCenterId,
            ServiceCenterName = serviceCenterName,
            IdempotentReplay = true,
            TotalGroups = groups.Count,
            BatchGrandTotal = PurchaseTaxCalculator.Round2(groups.Sum(g => g.GrandTotal)),
            Groups = groups
        };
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
        public string? BatchIdempotencyKey { get; set; }
        public List<GroupRequest> Groups { get; set; } = new();
    }

    public class GroupRequest
    {
        public string? GroupKey { get; set; }
        public Guid? SupplierId { get; set; }
        public string? SupplierReference { get; set; }
        public DateOnly? PurchaseDate { get; set; }
        public string? TaxEligibility { get; set; }
        public string? Notes { get; set; }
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
            RuleFor(x => x.BatchIdempotencyKey)
                .MaximumLength(100).WithMessage("Batch idempotency key cannot exceed 100 characters.")
                .When(x => !string.IsNullOrWhiteSpace(x.BatchIdempotencyKey));

            RuleFor(x => x.Groups)
                .NotEmpty().WithMessage("At least one incoming vendor/receipt group is required.")
                .Must(g => g.Count <= 50).WithMessage("A single incoming batch cannot exceed 50 vendor groups.");

            RuleForEach(x => x.Groups).ChildRules(group =>
            {
                group.RuleFor(g => g.GroupKey)
                    .MaximumLength(100).WithMessage("Group key cannot exceed 100 characters.")
                    .When(g => !string.IsNullOrWhiteSpace(g.GroupKey));

                group.RuleFor(g => g.SupplierReference)
                    .MaximumLength(100).WithMessage("Supplier reference cannot exceed 100 characters.")
                    .When(g => !string.IsNullOrWhiteSpace(g.SupplierReference));

                group.RuleFor(g => g.TaxEligibility)
                    .Must(e => string.IsNullOrWhiteSpace(e) ||
                               string.Equals(e.Trim(), "Unknown", StringComparison.OrdinalIgnoreCase) ||
                               string.Equals(e.Trim(), "Eligible", StringComparison.OrdinalIgnoreCase) ||
                               string.Equals(e.Trim(), "Ineligible", StringComparison.OrdinalIgnoreCase))
                    .WithMessage("Tax eligibility must be Unknown, Eligible, or Ineligible.");

                group.RuleFor(g => g.Items)
                    .NotEmpty().WithMessage("Each vendor group must contain at least one item.");

                group.RuleForEach(g => g.Items).ChildRules(item =>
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
            });
        }
    }

    public new class Response
    {
        public Guid IncomingBatchId { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public bool IdempotentReplay { get; set; }
        public int TotalGroups { get; set; }
        public decimal BatchGrandTotal { get; set; }
        public List<GroupResponse> Groups { get; set; } = new();
    }

    public class GroupResponse
    {
        public Guid PurchaseId { get; set; }
        public string IncomingGroupKey { get; set; } = string.Empty;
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

    private sealed class GroupRow
    {
        public Guid PurchaseId { get; set; }
        public Guid? IncomingBatchId { get; set; }
        public string IncomingGroupKey { get; set; } = string.Empty;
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
    }

    private sealed class ItemRow : ItemResponse
    {
        public Guid PurchaseId { get; set; }
    }
}
