using System.Text.Json;
using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Purchases.PostPurchase;

public class PostPurchaseEndpoint : Endpoint<PostPurchaseEndpoint.Request, PostPurchaseEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly IInventoryValuationService _inventoryValuationService;
    private readonly IJournalPostingService _journalPostingService;
    private readonly IPurchasePostingHook _hook;

    public PostPurchaseEndpoint(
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
        Post("/api/purchases/{id}/post");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid purchase ID.", "id", ErrorCodes.InvalidInputFormat, "Purchase ID must be a valid GUID.", ct);
            return;
        }

        var paymentMethod = string.Equals(req.PaymentMethod.Trim(), "UPI", StringComparison.OrdinalIgnoreCase)
            ? "UPI"
            : "Cash";
        var idempotencyKey = string.IsNullOrWhiteSpace(req.IdempotencyKey) ? null : req.IdempotencyKey.Trim();

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        const string lockPurchaseSql = """
            SELECT
                Id, ServiceCenterId, SupplierId, PurchaseNumber, PurchaseDate,
                Status, TaxEligibility, SubTotalBase, TotalTaxAmount,
                RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
                PaymentMethod, PaidAmount, PostedAt, JournalEntryId, IdempotencyKey
            FROM public.Purchases
            WHERE Id = @Id
            FOR UPDATE;
            """;

        var purchase = await connection.QuerySingleOrDefaultAsync<PurchaseRow>(
            new CommandDefinition(lockPurchaseSql, new { Id = id }, transaction: transaction, cancellationToken: ct));

        if (purchase is null)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Purchase not found.", ct: ct);
            return;
        }

        if (string.Equals(purchase.Status, "Posted", StringComparison.OrdinalIgnoreCase))
        {
            if (idempotencyKey is not null && string.Equals(purchase.IdempotencyKey, idempotencyKey, StringComparison.Ordinal))
            {
                await transaction.CommitAsync(ct);
                await Send.OkAsync(new Response
                {
                    PurchaseId = purchase.Id,
                    PurchaseNumber = purchase.PurchaseNumber,
                    Status = purchase.Status,
                    GrandTotal = purchase.GrandTotal,
                    PaidAmount = purchase.PaidAmount,
                    PaymentMethod = purchase.PaymentMethod ?? paymentMethod,
                    PostedAt = purchase.PostedAt!.Value,
                    JournalEntryId = purchase.JournalEntryId!.Value,
                    IdempotentReplay = true
                }, ct);
                return;
            }

            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(
                StatusCodes.Status409Conflict,
                ErrorCodes.Conflict,
                "This purchase has already been posted and cannot be posted again.",
                ct: ct);
            return;
        }

        if (purchase.GrandTotal <= 0m)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Purchase total must be greater than zero to post.", ct: ct);
            return;
        }

        if (req.PaidAmount.HasValue && req.PaidAmount.Value != purchase.GrandTotal)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                $"Full payment is required. Expected {purchase.GrandTotal:F2}, got {req.PaidAmount.Value:F2}.",
                "paidAmount",
                ErrorCodes.ValidationError,
                "Partial or mismatched payment is not allowed.",
                ct);
            return;
        }

        // Verify supplier, service centre, and items are still active
        const string validateRefsSql = """
            SELECT
                (SELECT IsActive FROM public.ServiceCenters WHERE Id = @ServiceCenterId) AS CenterActive,
                (SELECT IsActive FROM public.Suppliers WHERE Id = @SupplierId) AS SupplierActive;
            """;

        var refs = await connection.QuerySingleAsync<(bool? CenterActive, bool? SupplierActive)>(
            new CommandDefinition(validateRefsSql, new { purchase.ServiceCenterId, purchase.SupplierId }, transaction: transaction, cancellationToken: ct));

        if (refs.CenterActive != true || (purchase.SupplierId.HasValue && refs.SupplierActive != true))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Service centre or supplier is inactive.", ct: ct);
            return;
        }

        const string itemsSql = """
            SELECT pi.Id, pi.ProductId, pi.Quantity, pi.InventoryCostAmount, pi.UnitInventoryCost, p.IsActive AS ProductActive, p.Name AS ProductName
            FROM public.PurchaseItems pi
            INNER JOIN public.Products p ON p.Id = pi.ProductId
            WHERE pi.PurchaseId = @PurchaseId
            ORDER BY pi.ProductId ASC, pi.Id ASC;
            """;

        var items = (await connection.QueryAsync<PurchaseItemRow>(
            new CommandDefinition(itemsSql, new { PurchaseId = purchase.Id }, transaction: transaction, cancellationToken: ct))).ToList();

        if (items.Count == 0)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Cannot post a purchase with no items.", ct: ct);
            return;
        }

        foreach (var item in items)
        {
            if (!item.ProductActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"Product '{item.ProductName}' is inactive.", ct: ct);
                return;
            }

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
        var paymentReference = string.IsNullOrWhiteSpace(req.PaymentReference) ? null : req.PaymentReference.Trim();

        const string insertPaymentSql = """
            INSERT INTO public.PurchasePayments (
                PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId
            )
            VALUES (
                @PurchaseId, @PaymentMethod, @Amount, @PaymentReference, @PaidAt, @RecordedByUserId
            );
            """;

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

        var inventoryDebit = items.Sum(i => i.InventoryCostAmount);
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
                    IdempotencyKey = idempotencyKey
                },
                transaction: transaction,
                cancellationToken: ct));

        const string auditSql = """
            INSERT INTO public.AuditLogs (TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues)
            VALUES ('Purchases', @RecordId, 'STATUS_CHANGE', @ActorId, @OldValues::jsonb, @NewValues::jsonb);
            """;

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

        await transaction.CommitAsync(ct);

        await Send.OkAsync(new Response
        {
            PurchaseId = purchase.Id,
            PurchaseNumber = purchase.PurchaseNumber,
            Status = "Posted",
            GrandTotal = purchase.GrandTotal,
            PaidAmount = purchase.GrandTotal,
            PaymentMethod = paymentMethod,
            PostedAt = postedAt,
            JournalEntryId = journalEntryId,
            IdempotentReplay = false
        }, ct);
    }

    public class Request
    {
        public string PaymentMethod { get; set; } = "Cash";
        public string? PaymentReference { get; set; }
        public decimal? PaidAmount { get; set; }
        public string? IdempotencyKey { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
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
        public Guid PurchaseId { get; set; }
        public string PurchaseNumber { get; set; } = string.Empty;
        public string Status { get; set; } = string.Empty;
        public decimal GrandTotal { get; set; }
        public decimal PaidAmount { get; set; }
        public string PaymentMethod { get; set; } = string.Empty;
        public DateTimeOffset PostedAt { get; set; }
        public Guid JournalEntryId { get; set; }
        public bool IdempotentReplay { get; set; }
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
    }

    private sealed class PurchaseItemRow
    {
        public Guid Id { get; set; }
        public Guid ProductId { get; set; }
        public int Quantity { get; set; }
        public decimal InventoryCostAmount { get; set; }
        public decimal UnitInventoryCost { get; set; }
        public bool ProductActive { get; set; }
        public string ProductName { get; set; } = string.Empty;
    }
}
