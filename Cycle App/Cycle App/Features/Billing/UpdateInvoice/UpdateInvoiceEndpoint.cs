using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Billing.CreateInvoice;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Billing.UpdateInvoice;

public class UpdateInvoiceEndpoint : Endpoint<UpdateInvoiceEndpoint.Request, CreateInvoiceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public UpdateInvoiceEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Put("/api/invoices/{id}");
        Roles("Admin", "Manager", "Technician");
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
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid invoice ID.", "id", ErrorCodes.InvalidInputFormat, "Invalid ID.", ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        const string lockSql = """
            SELECT i.Id, i.TicketId, i.ServiceCenterId, i.InvoiceNumber, i.InvoiceStatus, i.IsLocked, i.CreatedAt,
                   i.DiscountAmount, t.AssigneeId
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE i.Id = @Id
            FOR UPDATE OF i;
            """;

        var inv = await connection.QuerySingleOrDefaultAsync<(Guid Id, Guid TicketId, Guid ServiceCenterId, string InvoiceNumber, string InvoiceStatus, bool IsLocked, DateTimeOffset CreatedAt, decimal DiscountAmount, Guid? AssigneeId)>(
            new CommandDefinition(lockSql, new { Id = id }, transaction: transaction, cancellationToken: ct));

        if (inv.Id == Guid.Empty)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }

        if (!await WorkshopScopeHelper.CanAccessTicketForBillingAsync(connection, transaction, _currentUser, inv.ServiceCenterId, inv.AssigneeId, ct))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "You do not have permission to update this invoice.", ct: ct);
            return;
        }

        if (!_currentUser.IsAdmin && !_currentUser.IsManager)
        {
            if (inv.DiscountAmount > 0m)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Technicians cannot modify an approved discounted draft.", ct: ct);
                return;
            }

            var techErr = await BillingAuthorizationHelper.ValidateTechnicianPricingAndDiscountsAsync(connection, transaction, req.Items, ct);
            if (techErr is not null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, techErr, ct: ct);
                return;
            }
        }

        if (inv.IsLocked || !string.Equals(inv.InvoiceStatus, "Draft", StringComparison.OrdinalIgnoreCase))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, "Issued or locked invoices are immutable and cannot be edited.", ct: ct);
            return;
        }

        var taxMode = BillingTaxCalculator.NormalizeTaxMode(req.TaxMode);
        var calculatedLines = new List<(CreateInvoiceEndpoint.ItemRequest Req, BillingLineCalculation Calc)>();

        foreach (var item in req.Items)
        {
            try
            {
                var calc = BillingTaxCalculator.CalculateLine(
                    item.Quantity,
                    item.UnitPrice,
                    item.DiscountAmount,
                    taxMode,
                    item.GstRate);
                calculatedLines.Add((item, calc));
            }
            catch (ArgumentOutOfRangeException ex)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, ex.Message, "items", ErrorCodes.ValidationError, ex.Message, ct);
                return;
            }
        }

        var subTotal = PurchaseTaxCalculator.Round2(calculatedLines.Sum(l => l.Calc.StoredUnitPrice * l.Req.Quantity));
        var discountTotal = PurchaseTaxCalculator.Round2(calculatedLines.Sum(l => l.Calc.StoredDiscountAmount));
        var taxableTotal = PurchaseTaxCalculator.Round2(calculatedLines.Sum(l => l.Calc.TaxableValue));
        var taxTotal = PurchaseTaxCalculator.Round2(calculatedLines.Sum(l => l.Calc.TaxAmount));
        var grandTotal = PurchaseTaxCalculator.Round2(taxableTotal + taxTotal);

        await connection.ExecuteAsync(
            new CommandDefinition("DELETE FROM public.InvoiceItems WHERE InvoiceId = @Id;", new { Id = id }, transaction: transaction, cancellationToken: ct));

        const string insertItemSql = """
            INSERT INTO public.InvoiceItems (
                InvoiceId, ItemType, Description, HsnSacCode, Quantity,
                UnitPrice, DiscountAmount, TaxableValue, GstRate,
                CgstAmount, SgstAmount, IgstAmount, TotalAmount,
                ProductId, ServiceId, TicketPartId
            )
            VALUES (
                @InvoiceId, @ItemType, @Description, @HsnSacCode, @Quantity,
                @UnitPrice, @DiscountAmount, @TaxableValue, @GstRate,
                0.00, 0.00, @TaxAmount, @TotalAmount,
                @ProductId, @ServiceId, @TicketPartId
            );
            """;

        foreach (var line in calculatedLines)
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    insertItemSql,
                    new
                    {
                        InvoiceId = id,
                        ItemType = line.Req.ItemType.Trim(),
                        Description = line.Req.Description.Trim(),
                        HsnSacCode = string.IsNullOrWhiteSpace(line.Req.HsnSacCode) ? null : line.Req.HsnSacCode.Trim(),
                        line.Req.Quantity,
                        UnitPrice = line.Calc.StoredUnitPrice,
                        DiscountAmount = line.Calc.StoredDiscountAmount,
                        line.Calc.TaxableValue,
                        line.Req.GstRate,
                        line.Calc.TaxAmount,
                        line.Calc.TotalAmount,
                        line.Req.ProductId,
                        line.Req.ServiceId,
                        line.Req.TicketPartId
                    },
                    transaction: transaction,
                    cancellationToken: ct));
        }

        var discountApprovedBy = discountTotal > 0m && (_currentUser.IsAdmin || _currentUser.IsManager) ? _currentUser.UserId : (Guid?)null;
        var discountApprovedAt = discountApprovedBy.HasValue ? DateTimeOffset.UtcNow : (DateTimeOffset?)null;
        var discountSnapshotHash = discountApprovedBy.HasValue
            ? WorkshopScopeHelper.ComputeInvoiceSnapshotHash(calculatedLines.Select(l => (
                l.Req.ItemType.Trim(), l.Req.ProductId, l.Req.ServiceId, l.Req.Description.Trim(),
                l.Req.Quantity, l.Calc.StoredUnitPrice, l.Calc.StoredDiscountAmount, l.Req.GstRate)))
            : null;

        const string updateInvSql = """
            UPDATE public.Invoices
            SET TaxMode = @TaxMode,
                SubTotal = @SubTotal,
                DiscountAmount = @DiscountAmount,
                TaxableAmount = @TaxableAmount,
                CgstAmount = 0.00,
                SgstAmount = 0.00,
                IgstAmount = @TotalTaxAmount,
                TotalTaxAmount = @TotalTaxAmount,
                GrandTotal = @GrandTotal,
                DueAmount = @GrandTotal,
                Notes = @Notes,
                DiscountApprovedByUserId = @DiscountApprovedByUserId,
                DiscountApprovedAt = @DiscountApprovedAt,
                DiscountApprovedSnapshotHash = @DiscountApprovedSnapshotHash,
                UpdatedBy = @ActorId,
                UpdatedAt = NOW()
            WHERE Id = @Id;
            """;

        await connection.ExecuteAsync(
            new CommandDefinition(
                updateInvSql,
                new
                {
                    Id = id,
                    TaxMode = taxMode,
                    SubTotal = subTotal,
                    DiscountAmount = discountTotal,
                    TaxableAmount = taxableTotal,
                    TotalTaxAmount = taxTotal,
                    GrandTotal = grandTotal,
                    Notes = string.IsNullOrWhiteSpace(req.Notes) ? null : req.Notes.Trim(),
                    DiscountApprovedByUserId = discountApprovedBy,
                    DiscountApprovedAt = discountApprovedAt,
                    DiscountApprovedSnapshotHash = discountSnapshotHash,
                    ActorId = _currentUser.UserId
                },
                transaction: transaction,
                cancellationToken: ct));

        await transaction.CommitAsync(ct);

        await Send.OkAsync(new CreateInvoiceEndpoint.Response
        {
            Id = inv.Id,
            TicketId = inv.TicketId,
            ServiceCenterId = inv.ServiceCenterId,
            InvoiceNumber = inv.InvoiceNumber,
            InvoiceStatus = inv.InvoiceStatus,
            SubTotal = subTotal,
            DiscountAmount = discountTotal,
            TaxableAmount = taxableTotal,
            TotalTaxAmount = taxTotal,
            GrandTotal = grandTotal,
            DueAmount = grandTotal,
            CreatedAt = inv.CreatedAt
        }, ct);
    }

    public class Request
    {
        public string? TaxMode { get; set; }
        public string? Notes { get; set; }
        public List<CreateInvoiceEndpoint.ItemRequest> Items { get; set; } = new();
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.Items).NotEmpty().WithMessage("At least one invoice line item is required.");
            RuleForEach(x => x.Items).ChildRules(item =>
            {
                item.RuleFor(i => i.ItemType).Must(t => t is "Service" or "Part" or "Fee" or "Other");
                item.RuleFor(i => i.Description).NotEmpty().MaximumLength(255);
                item.RuleFor(i => i.Quantity).GreaterThan(0).LessThanOrEqualTo(1_000_000);
                item.RuleFor(i => i.UnitPrice).GreaterThanOrEqualTo(0m).LessThanOrEqualTo(CatalogueValidation.MaxMonetaryAmount);
                item.RuleFor(i => i.DiscountAmount).GreaterThanOrEqualTo(0m).LessThanOrEqualTo(CatalogueValidation.MaxMonetaryAmount);
                item.RuleFor(i => i.GstRate).InclusiveBetween(0m, 100m);
            });
        }
    }
}
