using System.Text.Json;
using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Purchases.IncomingBatch;

public class PostIncomingBatchEndpoint : Endpoint<PostIncomingBatchEndpoint.Request, PostIncomingBatchEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly IInventoryValuationService _inventoryValuationService;
    private readonly IJournalPostingService _journalPostingService;
    private readonly IPurchasePostingHook _hook;

    public PostIncomingBatchEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser,
        IInventoryValuationService inventoryValuationService,
        IJournalPostingService journalPostingService,
        IPurchasePostingHook hook)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
        _inventoryValuationService = inventoryValuationService;
        _journalPostingService = journalPostingService;
        _hook = hook;
    }

    public override void Configure()
    {
        Post("/api/purchases/batch/post");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        var paymentMethod = string.Equals(req.PaymentMethod.Trim(), "UPI", StringComparison.OrdinalIgnoreCase)
            ? "UPI"
            : "Cash";
        var paymentReference = string.IsNullOrWhiteSpace(req.PaymentReference) ? null : req.PaymentReference.Trim();
        var idempotencyKey = string.IsNullOrWhiteSpace(req.IdempotencyKey) ? null : req.IdempotencyKey.Trim();

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        List<PurchaseRow> purchases;
        if (req.IncomingBatchId.HasValue && req.IncomingBatchId.Value != Guid.Empty)
        {
            const string byBatchSql = """
                SELECT Id, ServiceCenterId, SupplierId, PurchaseNumber, PurchaseDate, Status,
                       TaxEligibility, SubTotalBase, TotalTaxAmount, RecoverableTaxAmount,
                       NonRecoverableTaxAmount, GrandTotal, PaymentMethod, PaidAmount,
                       PostedAt, JournalEntryId, IdempotencyKey, IncomingBatchId
                FROM public.Purchases
                WHERE IncomingBatchId = @IncomingBatchId
                ORDER BY Id ASC
                FOR UPDATE;
                """;
            purchases = (await connection.QueryAsync<PurchaseRow>(
                new CommandDefinition(byBatchSql, new { IncomingBatchId = req.IncomingBatchId.Value }, transaction: transaction, cancellationToken: ct))).ToList();
        }
        else
        {
            var ids = (req.PurchaseIds ?? new()).Where(id => id != Guid.Empty).Distinct().ToArray();
            const string byIdsSql = """
                SELECT Id, ServiceCenterId, SupplierId, PurchaseNumber, PurchaseDate, Status,
                       TaxEligibility, SubTotalBase, TotalTaxAmount, RecoverableTaxAmount,
                       NonRecoverableTaxAmount, GrandTotal, PaymentMethod, PaidAmount,
                       PostedAt, JournalEntryId, IdempotencyKey, IncomingBatchId
                FROM public.Purchases
                WHERE Id = ANY(@Ids)
                ORDER BY Id ASC
                FOR UPDATE;
                """;
            purchases = (await connection.QueryAsync<PurchaseRow>(
                new CommandDefinition(byIdsSql, new { Ids = ids }, transaction: transaction, cancellationToken: ct))).ToList();
        }

        if (purchases.Count == 0)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "No matching purchases found for batch posting.", ct: ct);
            return;
        }

        if (purchases.All(p => p.Status == "Posted"))
        {
            await transaction.CommitAsync(ct);
            await Send.OkAsync(new Response
            {
                IncomingBatchId = req.IncomingBatchId ?? purchases[0].IncomingBatchId,
                IdempotentReplay = true,
                PostedCount = purchases.Count,
                BatchGrandTotal = PurchaseTaxCalculator.Round2(purchases.Sum(p => p.GrandTotal)),
                Purchases = purchases.Select(p => new PostedPurchaseSummary
                {
                    PurchaseId = p.Id,
                    PurchaseNumber = p.PurchaseNumber,
                    Status = p.Status,
                    GrandTotal = p.GrandTotal,
                    PaidAmount = p.PaidAmount,
                    PaymentMethod = p.PaymentMethod ?? paymentMethod,
                    PostedAt = p.PostedAt ?? DateTimeOffset.UtcNow,
                    JournalEntryId = p.JournalEntryId ?? Guid.Empty
                }).ToList()
            }, ct);
            return;
        }

        if (purchases.Any(p => p.Status != "Draft"))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.ValidationError, "All purchases in the batch must be in Draft status to post together.", ct: ct);
            return;
        }

        // Validate all active service centres and optional active suppliers
        var centerIds = purchases.Select(p => p.ServiceCenterId).Distinct().ToArray();
        const string activeCentersSql = "SELECT Id FROM public.ServiceCenters WHERE Id = ANY(@Ids) AND IsActive = TRUE;";
        var activeCenters = (await connection.QueryAsync<Guid>(
            new CommandDefinition(activeCentersSql, new { Ids = centerIds }, transaction: transaction, cancellationToken: ct))).ToHashSet();

        if (centerIds.Any(id => !activeCenters.Contains(id)))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "One or more service centres are inactive.", ct: ct);
            return;
        }

        var supplierIds = purchases.Where(p => p.SupplierId.HasValue).Select(p => p.SupplierId!.Value).Distinct().ToArray();
        if (supplierIds.Length > 0)
        {
            const string activeSuppliersSql = "SELECT Id FROM public.Suppliers WHERE Id = ANY(@Ids) AND IsActive = TRUE;";
            var activeSuppliers = (await connection.QueryAsync<Guid>(
                new CommandDefinition(activeSuppliersSql, new { Ids = supplierIds }, transaction: transaction, cancellationToken: ct))).ToHashSet();

            if (supplierIds.Any(id => !activeSuppliers.Contains(id)))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "One or more suppliers are inactive.", ct: ct);
                return;
            }
        }

        var purchaseIds = purchases.Select(p => p.Id).ToArray();
        const string itemsSql = """
            SELECT pi.Id, pi.PurchaseId, pi.ProductId, pi.Quantity, pi.InventoryCostAmount, pi.UnitInventoryCost,
                   p.IsActive AS ProductActive, p.Name AS ProductName, p.Sku, p.HsnSacCode
            FROM public.PurchaseItems pi
            INNER JOIN public.Products p ON p.Id = pi.ProductId
            WHERE pi.PurchaseId = ANY(@PurchaseIds)
            ORDER BY pi.ProductId ASC, pi.PurchaseId ASC, pi.Id ASC;
            """;

        var allItems = (await connection.QueryAsync<PurchaseItemRow>(
            new CommandDefinition(itemsSql, new { PurchaseIds = purchaseIds }, transaction: transaction, cancellationToken: ct))).ToList();

        var itemsByPurchase = allItems.GroupBy(i => i.PurchaseId).ToDictionary(g => g.Key, g => g.ToList());
        foreach (var purchase in purchases)
        {
            if (!itemsByPurchase.TryGetValue(purchase.Id, out var pItems) || pItems.Count == 0)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"Purchase '{purchase.PurchaseNumber}' has no items.", ct: ct);
                return;
            }
        }

        foreach (var item in allItems)
        {
            if (!item.ProductActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"Product '{item.ProductName}' is inactive.", ct: ct);
                return;
            }
            if (string.IsNullOrWhiteSpace(item.Sku) || string.IsNullOrWhiteSpace(item.HsnSacCode))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"Product '{item.ProductName}' is missing SKU or HSN/SAC code.", ct: ct);
                return;
            }
        }

        var purchaseLookup = purchases.ToDictionary(p => p.Id);

        // Deterministic ProductId ordering prevents deadlocks when multiple vendor documents share the same ProductId
        foreach (var item in allItems)
        {
            var purchase = purchaseLookup[item.PurchaseId];
            await _inventoryValuationService.RecordPurchaseReceiptAsync(
                connection,
                transaction,
                purchase.ServiceCenterId,
                item.ProductId,
                item.Quantity,
                item.InventoryCostAmount,
                item.UnitInventoryCost,
                purchase.Id,
                item.Id,
                purchase.PurchaseNumber,
                _currentUser.UserId,
                ct);
        }

        var postedAt = DateTimeOffset.UtcNow;
        var summaries = new List<PostedPurchaseSummary>();

        const string insertPaymentSql = """
            INSERT INTO public.PurchasePayments (
                PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId
            )
            VALUES (
                @PurchaseId, @PaymentMethod, @Amount, @PaymentReference, @PaidAt, @RecordedByUserId
            );
            """;

        const string updatePurchaseSql = """
            UPDATE public.Purchases
            SET Status = 'Posted',
                PaymentMethod = @PaymentMethod,
                PaymentReference = @PaymentReference,
                PaidAmount = @PaidAmount,
                PostedAt = @PostedAt,
                PostedBy = @PostedBy,
                JournalEntryId = @JournalEntryId,
                IdempotencyKey = COALESCE(@IdempotencyKey, IdempotencyKey),
                UpdatedAt = NOW(),
                UpdatedBy = @PostedBy
            WHERE Id = @Id;
            """;

        const string auditSql = """
            INSERT INTO public.AuditLogs (TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues)
            VALUES ('Purchases', @RecordId, 'STATUS_CHANGE', @ActorId, @OldValues::jsonb, @NewValues::jsonb);
            """;

        foreach (var purchase in purchases)
        {
            var pItems = itemsByPurchase[purchase.Id];

            await connection.ExecuteAsync(
                new CommandDefinition(
                    insertPaymentSql,
                    new
                    {
                        PurchaseId = purchase.Id,
                        PaymentMethod = paymentMethod,
                        Amount = purchase.GrandTotal,
                        PaymentReference = paymentReference,
                        PaidAt = postedAt,
                        RecordedByUserId = _currentUser.UserId
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            _hook.BeforeJournalInsert(purchase.Id);

            var inventoryDebit = pItems.Sum(i => i.InventoryCostAmount);
            var provisionalTax = string.Equals(purchase.TaxEligibility, PurchaseTaxCalculator.EligibilityUnknown, StringComparison.OrdinalIgnoreCase)
                ? purchase.TotalTaxAmount
                : 0.00m;

            var journalEntryId = await _journalPostingService.PostPurchaseJournalAsync(
                connection,
                transaction,
                new PurchaseJournalRequest(
                    purchase.ServiceCenterId,
                    purchase.Id,
                    purchase.PurchaseNumber,
                    purchase.PurchaseDate,
                    paymentMethod,
                    inventoryDebit,
                    purchase.RecoverableTaxAmount,
                    provisionalTax,
                    purchase.GrandTotal,
                    _currentUser.UserId),
                ct);

            var perPurchaseKey = idempotencyKey is null
                ? null
                : ($"{idempotencyKey}:{purchase.Id:N}" is var scopedKey && scopedKey.Length > 100 ? scopedKey[..100] : scopedKey);

            await connection.ExecuteAsync(
                new CommandDefinition(
                    updatePurchaseSql,
                    new
                    {
                        purchase.Id,
                        PaymentMethod = paymentMethod,
                        PaymentReference = paymentReference,
                        PaidAmount = purchase.GrandTotal,
                        PostedAt = postedAt,
                        PostedBy = _currentUser.UserId,
                        JournalEntryId = journalEntryId,
                        IdempotencyKey = perPurchaseKey
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            await connection.ExecuteAsync(
                new CommandDefinition(
                    auditSql,
                    new
                    {
                        RecordId = purchase.Id,
                        ActorId = _currentUser.UserId,
                        OldValues = JsonSerializer.Serialize(new { Status = "Draft" }),
                        NewValues = JsonSerializer.Serialize(new
                        {
                            Status = "Posted",
                            purchase.GrandTotal,
                            PaymentMethod = paymentMethod,
                            JournalEntryId = journalEntryId
                        })
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            summaries.Add(new PostedPurchaseSummary
            {
                PurchaseId = purchase.Id,
                PurchaseNumber = purchase.PurchaseNumber,
                Status = "Posted",
                GrandTotal = purchase.GrandTotal,
                PaidAmount = purchase.GrandTotal,
                PaymentMethod = paymentMethod,
                PostedAt = postedAt,
                JournalEntryId = journalEntryId
            });
        }

        await transaction.CommitAsync(ct);

        await Send.OkAsync(new Response
        {
            IncomingBatchId = req.IncomingBatchId ?? purchases[0].IncomingBatchId,
            IdempotentReplay = false,
            PostedCount = summaries.Count,
            BatchGrandTotal = PurchaseTaxCalculator.Round2(summaries.Sum(s => s.GrandTotal)),
            Purchases = summaries
        }, ct);
    }

    public class Request
    {
        public Guid? IncomingBatchId { get; set; }
        public List<Guid>? PurchaseIds { get; set; }
        public string PaymentMethod { get; set; } = "Cash";
        public string? PaymentReference { get; set; }
        public string? IdempotencyKey { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x)
                .Must(r => (r.IncomingBatchId.HasValue && r.IncomingBatchId.Value != Guid.Empty) ||
                           (r.PurchaseIds != null && r.PurchaseIds.Any(id => id != Guid.Empty)))
                .WithMessage("Either incomingBatchId or purchaseIds is required.");

            RuleFor(x => x.PaymentMethod)
                .NotEmpty().WithMessage("Payment method is required.")
                .Must(m => string.Equals(m?.Trim(), "Cash", StringComparison.OrdinalIgnoreCase) ||
                           string.Equals(m?.Trim(), "UPI", StringComparison.OrdinalIgnoreCase))
                .WithMessage("Payment method must be Cash or UPI.");

            RuleFor(x => x.PaymentReference)
                .MaximumLength(100).WithMessage("Payment reference cannot exceed 100 characters.")
                .When(x => !string.IsNullOrWhiteSpace(x.PaymentReference));

            RuleFor(x => x.IdempotencyKey)
                .MaximumLength(100).WithMessage("Idempotency key cannot exceed 100 characters.")
                .When(x => !string.IsNullOrWhiteSpace(x.IdempotencyKey));
        }
    }

    public new class Response
    {
        public Guid? IncomingBatchId { get; set; }
        public bool IdempotentReplay { get; set; }
        public int PostedCount { get; set; }
        public decimal BatchGrandTotal { get; set; }
        public List<PostedPurchaseSummary> Purchases { get; set; } = new();
    }

    public class PostedPurchaseSummary
    {
        public Guid PurchaseId { get; set; }
        public string PurchaseNumber { get; set; } = string.Empty;
        public string Status { get; set; } = string.Empty;
        public decimal GrandTotal { get; set; }
        public decimal PaidAmount { get; set; }
        public string PaymentMethod { get; set; } = string.Empty;
        public DateTimeOffset PostedAt { get; set; }
        public Guid JournalEntryId { get; set; }
    }

    private sealed class PurchaseRow
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public Guid? SupplierId { get; set; }
        public string PurchaseNumber { get; set; } = string.Empty;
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
        public Guid? JournalEntryId { get; set; }
        public string? IdempotencyKey { get; set; }
        public Guid? IncomingBatchId { get; set; }
    }

    private sealed class PurchaseItemRow
    {
        public Guid Id { get; set; }
        public Guid PurchaseId { get; set; }
        public Guid ProductId { get; set; }
        public int Quantity { get; set; }
        public decimal InventoryCostAmount { get; set; }
        public decimal UnitInventoryCost { get; set; }
        public bool ProductActive { get; set; }
        public string ProductName { get; set; } = string.Empty;
        public string? Sku { get; set; }
        public string? HsnSacCode { get; set; }
    }
}
