using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Billing.CreateInvoice;

public class CreateInvoiceEndpoint : Endpoint<CreateInvoiceEndpoint.Request, CreateInvoiceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public CreateInvoiceEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Post("/api/invoices");
        Roles("Admin", "Manager", "Technician");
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

        const string ticketSql = """
            SELECT
                t.Id,
                t.TicketNumber,
                t.ServiceCenterId,
                t.AssigneeId,
                sc.Name AS ServiceCenterName,
                sc.Address AS ServiceCenterAddress,
                sc.PhoneNumber AS ServiceCenterPhone,
                cp.Name AS CustomerName,
                cp.PhoneNumber AS CustomerPhone,
                cp.Email AS CustomerEmail,
                CONCAT_WS(' ', c.Brand, c.Model, CASE WHEN c.SerialNumber IS NOT NULL THEN '(SN: ' || c.SerialNumber || ')' ELSE NULL END) AS BicycleSnapshot,
                s.Name AS StatusName,
                t.IsLocked,
                s.IsTerminal
            FROM public.Tickets t
            INNER JOIN public.ServiceCenters sc ON sc.Id = t.ServiceCenterId
            INNER JOIN public.CustomerProfiles cp ON cp.Id = t.CustomerId
            INNER JOIN public.Cycles c ON c.Id = t.CycleId
            INNER JOIN public.Statuses s ON s.Id = t.StatusId
            WHERE t.Id = @TicketId AND t.DeletedAt IS NULL
            FOR UPDATE OF t;
            """;

        var ticket = await connection.QuerySingleOrDefaultAsync<TicketSnapshotRow>(
            new CommandDefinition(ticketSql, new { req.TicketId }, transaction: transaction, cancellationToken: ct));

        if (ticket is null)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.TicketNotFound, "Ticket not found.", "ticketId", ErrorCodes.TicketNotFound, "Ticket not found.", ct);
            return;
        }

        if (!await WorkshopScopeHelper.CanAccessTicketForBillingAsync(connection, transaction, _currentUser, ticket.ServiceCenterId, ticket.AssigneeId, ct))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "You do not have permission to generate an invoice for this ticket.", ct: ct);
            return;
        }

        if (!_currentUser.IsAdmin && !_currentUser.IsManager)
        {
            var techErr = await BillingAuthorizationHelper.ValidateTechnicianPricingAndDiscountsAsync(connection, transaction, req.Items, ct);
            if (techErr is not null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, techErr, ct: ct);
                return;
            }
        }

        if (string.Equals(ticket.StatusName, "Cancelled", StringComparison.OrdinalIgnoreCase))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Cannot create an invoice for a cancelled ticket.", ct: ct);
            return;
        }

        // Enforce one active original invoice per ticket
        const string existingSql = """
            SELECT Id, InvoiceNumber, InvoiceStatus
            FROM public.Invoices
            WHERE TicketId = @TicketId AND InvoiceStatus <> 'Cancelled'
            LIMIT 1;
            """;

        var existing = await connection.QuerySingleOrDefaultAsync<(Guid Id, string InvoiceNumber, string InvoiceStatus)>(
            new CommandDefinition(existingSql, new { req.TicketId }, transaction: transaction, cancellationToken: ct));

        if (existing.Id != Guid.Empty)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(
                StatusCodes.Status409Conflict,
                ErrorCodes.Conflict,
                $"An active invoice ({existing.InvoiceNumber}, {existing.InvoiceStatus}) already exists for this ticket.",
                "ticketId",
                ErrorCodes.Conflict,
                "Duplicate active invoice for ticket.",
                ct);
            return;
        }

        var ticketParts = (await connection.QueryAsync<TicketPartBillingRow>(new CommandDefinition("""
            SELECT Id, ProductId, ProductName, UnitPrice, GstRate, ReservedQuantity, ConsumedQuantity
            FROM public.TicketParts
            WHERE TicketId = @TicketId
            ORDER BY CreatedAt ASC, Id ASC;
            """, new { req.TicketId }, transaction: transaction, cancellationToken: ct))).ToList();

        var isTicketConsumptionMode = ticketParts.Count > 0;
        var effectiveItems = new List<ItemRequest>();

        if (isTicketConsumptionMode)
        {
            if (req.Items.Any(i => string.Equals(i.ItemType, "Part", StringComparison.OrdinalIgnoreCase)))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.ValidationError,
                    "Workshop parts must come from authoritative TicketParts rather than manual invoice part lines.",
                    "items",
                    ErrorCodes.ValidationError,
                    "Manual Part lines are not allowed when ticket has TicketParts.",
                    ct);
                return;
            }

            foreach (var tp in ticketParts)
            {
                var billableQty = (ticket.IsLocked || ticket.IsTerminal)
                    ? tp.ConsumedQuantity
                    : (tp.ConsumedQuantity + tp.ReservedQuantity);

                if (billableQty <= 0)
                    continue;

                effectiveItems.Add(new ItemRequest
                {
                    ItemType = "Part",
                    Description = tp.ProductName,
                    Quantity = billableQty,
                    UnitPrice = tp.UnitPrice,
                    DiscountAmount = 0m,
                    GstRate = tp.GstRate,
                    ProductId = tp.ProductId,
                    TicketPartId = tp.Id
                });
            }

            effectiveItems.AddRange(req.Items.Where(i => !string.Equals(i.ItemType, "Part", StringComparison.OrdinalIgnoreCase)));
        }
        else
        {
            effectiveItems.AddRange(req.Items);
        }

        if (effectiveItems.Count == 0)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "At least one invoice line item is required.", "items", ErrorCodes.ValidationError, "At least one invoice line item is required.", ct);
            return;
        }

        var taxMode = BillingTaxCalculator.NormalizeTaxMode(req.TaxMode);
        var calculatedLines = new List<(ItemRequest Req, BillingLineCalculation Calc)>();

        foreach (var item in effectiveItems)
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

        var draftNumber = $"DRF-{Guid.NewGuid().ToString("N")[..8].ToUpperInvariant()}";

        var discountApprovedBy = discountTotal > 0m && (_currentUser.IsAdmin || _currentUser.IsManager) ? _currentUser.UserId : (Guid?)null;
        var discountApprovedAt = discountApprovedBy.HasValue ? DateTimeOffset.UtcNow : (DateTimeOffset?)null;
        var discountSnapshotHash = discountApprovedBy.HasValue
            ? WorkshopScopeHelper.ComputeInvoiceSnapshotHash(calculatedLines.Select(l => (
                l.Req.ItemType.Trim(), l.Req.ProductId, l.Req.ServiceId, l.Req.Description.Trim(),
                l.Req.Quantity, l.Calc.StoredUnitPrice, l.Calc.StoredDiscountAmount, l.Req.GstRate)))
            : null;

        const string insertInvSql = """
            INSERT INTO public.Invoices (
                TicketId, ServiceCenterId, InvoiceNumber,
                CustomerName, CustomerPhone, CustomerEmail,
                ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone,
                BicycleSnapshot, TaxMode,
                SubTotal, DiscountAmount, TaxableAmount,
                CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount,
                GrandTotal, PaidAmount, DueAmount,
                InvoiceStatus, PaymentStatus, IsLocked, Notes, CreatedBy,
                DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
                StockHandlingMode
            )
            VALUES (
                @TicketId, @ServiceCenterId, @InvoiceNumber,
                @CustomerName, @CustomerPhone, @CustomerEmail,
                @ServiceCenterName, @ServiceCenterAddress, @ServiceCenterPhone,
                @BicycleSnapshot, @TaxMode,
                @SubTotal, @DiscountAmount, @TaxableAmount,
                0.00, 0.00, @TotalTaxAmount, @TotalTaxAmount,
                @GrandTotal, 0.00, @GrandTotal,
                'Draft', 'Unpaid', FALSE, @Notes, @CreatedBy,
                @DiscountApprovedByUserId, @DiscountApprovedAt, @DiscountApprovedSnapshotHash,
                @StockHandlingMode
            )
            RETURNING Id, CreatedAt;
            """;

        var inserted = await connection.QuerySingleAsync<(Guid Id, DateTimeOffset CreatedAt)>(
            new CommandDefinition(
                insertInvSql,
                new
                {
                    req.TicketId,
                    ticket.ServiceCenterId,
                    InvoiceNumber = draftNumber,
                    ticket.CustomerName,
                    ticket.CustomerPhone,
                    ticket.CustomerEmail,
                    ticket.ServiceCenterName,
                    ticket.ServiceCenterAddress,
                    ticket.ServiceCenterPhone,
                    ticket.BicycleSnapshot,
                    TaxMode = taxMode,
                    SubTotal = subTotal,
                    DiscountAmount = discountTotal,
                    TaxableAmount = taxableTotal,
                    TotalTaxAmount = taxTotal,
                    GrandTotal = grandTotal,
                    Notes = string.IsNullOrWhiteSpace(req.Notes) ? null : req.Notes.Trim(),
                    CreatedBy = _currentUser.UserId,
                    DiscountApprovedByUserId = discountApprovedBy,
                    DiscountApprovedAt = discountApprovedAt,
                    DiscountApprovedSnapshotHash = discountSnapshotHash,
                    StockHandlingMode = isTicketConsumptionMode ? "TicketConsumption" : "LegacyInvoiceDeduction"
                },
                transaction: transaction,
                cancellationToken: ct));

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
                        InvoiceId = inserted.Id,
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

        await transaction.CommitAsync(ct);

        await Send.ResponseAsync(new Response
        {
            Id = inserted.Id,
            TicketId = req.TicketId,
            ServiceCenterId = ticket.ServiceCenterId,
            InvoiceNumber = draftNumber,
            InvoiceStatus = "Draft",
            SubTotal = subTotal,
            DiscountAmount = discountTotal,
            TaxableAmount = taxableTotal,
            TotalTaxAmount = taxTotal,
            GrandTotal = grandTotal,
            DueAmount = grandTotal,
            CreatedAt = inserted.CreatedAt
        }, StatusCodes.Status201Created, ct);
    }

    public class Request
    {
        public Guid TicketId { get; set; }
        public string? TaxMode { get; set; }
        public string? Notes { get; set; }
        public List<ItemRequest> Items { get; set; } = new();
    }

    public class ItemRequest
    {
        public string ItemType { get; set; } = "Service";
        public string Description { get; set; } = string.Empty;
        public string? HsnSacCode { get; set; }
        public int Quantity { get; set; } = 1;
        public decimal UnitPrice { get; set; }
        public decimal DiscountAmount { get; set; }
        public decimal GstRate { get; set; }
        public Guid? ProductId { get; set; }
        public Guid? ServiceId { get; set; }
        public Guid? TicketPartId { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.TicketId).NotEmpty().WithMessage("Ticket ID is required.");
            RuleForEach(x => x.Items).ChildRules(item =>
            {
                item.RuleFor(i => i.ItemType)
                    .Must(t => t is "Service" or "Part" or "Fee" or "Other")
                    .WithMessage("ItemType must be Service, Part, Fee, or Other.");
                item.RuleFor(i => i.Description)
                    .NotEmpty().MaximumLength(255);
                item.RuleFor(i => i.Quantity)
                    .GreaterThan(0).LessThanOrEqualTo(1_000_000);
                item.RuleFor(i => i.UnitPrice)
                    .GreaterThanOrEqualTo(0m).LessThanOrEqualTo(CatalogueValidation.MaxMonetaryAmount);
                item.RuleFor(i => i.DiscountAmount)
                    .GreaterThanOrEqualTo(0m).LessThanOrEqualTo(CatalogueValidation.MaxMonetaryAmount);
                item.RuleFor(i => i.GstRate)
                    .InclusiveBetween(0m, 100m);
            });
        }
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public Guid TicketId { get; set; }
        public Guid ServiceCenterId { get; set; }
        public Guid? AssigneeId { get; set; }
        public string InvoiceNumber { get; set; } = string.Empty;
        public string InvoiceStatus { get; set; } = string.Empty;
        public decimal SubTotal { get; set; }
        public decimal DiscountAmount { get; set; }
        public decimal TaxableAmount { get; set; }
        public decimal TotalTaxAmount { get; set; }
        public decimal GrandTotal { get; set; }
        public decimal DueAmount { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
    }

    private sealed class TicketSnapshotRow
    {
        public Guid Id { get; set; }
        public string? TicketNumber { get; set; }
        public Guid ServiceCenterId { get; set; }
        public Guid? AssigneeId { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public string ServiceCenterAddress { get; set; } = string.Empty;
        public string ServiceCenterPhone { get; set; } = string.Empty;
        public string CustomerName { get; set; } = string.Empty;
        public string CustomerPhone { get; set; } = string.Empty;
        public string? CustomerEmail { get; set; }
        public string? BicycleSnapshot { get; set; }
        public string StatusName { get; set; } = string.Empty;
        public bool IsLocked { get; set; }
        public bool IsTerminal { get; set; }
    }

    private sealed class TicketPartBillingRow
    {
        public Guid Id { get; set; }
        public Guid ProductId { get; set; }
        public string ProductName { get; set; } = string.Empty;
        public decimal UnitPrice { get; set; }
        public decimal GstRate { get; set; }
        public int ReservedQuantity { get; set; }
        public int ConsumedQuantity { get; set; }
    }
}
