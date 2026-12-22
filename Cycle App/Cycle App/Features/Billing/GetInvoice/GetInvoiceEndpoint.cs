using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Billing.GetInvoice;

public class GetInvoiceEndpoint : EndpointWithoutRequest<GetInvoiceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetInvoiceEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/invoices/{id}");
        Roles("Admin", "Manager", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid invoice ID.", "id", ErrorCodes.InvalidInputFormat, "Invoice ID must be a valid GUID.", ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        var scopeRow = await connection.QuerySingleOrDefaultAsync<(Guid ServiceCenterId, Guid? AssigneeId)?>(
            new CommandDefinition("""
                SELECT i.ServiceCenterId, t.AssigneeId
                FROM public.Invoices i
                INNER JOIN public.Tickets t ON t.Id = i.TicketId
                WHERE i.Id = @Id;
                """, new { Id = id }, cancellationToken: ct));

        if (!scopeRow.HasValue)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }

        if (!await WorkshopScopeHelper.CanAccessTicketForBillingAsync(connection, null, _currentUser, scopeRow.Value.ServiceCenterId, scopeRow.Value.AssigneeId, ct))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "You do not have permission to view this invoice.", ct: ct);
            return;
        }

        const string sql = """
            SELECT
                i.Id,
                i.TicketId,
                t.TicketNumber,
                i.ServiceCenterId,
                i.ServiceCenterName,
                i.ServiceCenterAddress,
                i.ServiceCenterPhone,
                i.InvoiceNumber,
                i.CustomerName,
                i.CustomerPhone,
                i.CustomerEmail,
                i.CustomerAddress,
                i.BicycleSnapshot,
                i.TaxMode,
                i.SubTotal,
                i.DiscountAmount,
                i.TaxableAmount,
                i.TotalTaxAmount,
                i.GrandTotal,
                i.AdvanceAppliedAmount,
                i.PaidAmount,
                i.DueAmount,
                i.InvoiceStatus,
                i.PaymentStatus,
                i.IsLocked,
                i.HasUnknownCost,
                i.IssuedAt,
                i.JournalEntryId,
                i.CogsJournalEntryId,
                i.Notes,
                i.CreatedAt
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE i.Id = @Id;

            SELECT
                Id,
                ItemType,
                Description,
                HsnSacCode,
                Quantity,
                UnitPrice,
                DiscountAmount,
                TaxableValue,
                GstRate,
                (CgstAmount + SgstAmount + IgstAmount) AS TaxAmount,
                TotalAmount,
                ProductId,
                ServiceId,
                UnitCostSnapshot,
                TotalCostSnapshot,
                CostValuationStatus
            FROM public.InvoiceItems
            WHERE InvoiceId = @Id
            ORDER BY Id ASC;

            SELECT
                Id,
                PaymentMethod,
                TransactionReference,
                Amount,
                PaymentStatus,
                PaidAt,
                Notes
            FROM public.Payments
            WHERE InvoiceId = @Id
            ORDER BY PaidAt ASC, Id ASC;
            """;

        using var multi = await connection.QueryMultipleAsync(
            new CommandDefinition(sql, new { Id = id }, cancellationToken: ct));

        var invoice = await multi.ReadSingleOrDefaultAsync<Response>();
        if (invoice is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }

        invoice.Items = (await multi.ReadAsync<ItemResponse>()).ToList();
        if (!_currentUser.IsAdmin)
        {
            foreach (var item in invoice.Items)
            {
                item.UnitCostSnapshot = null;
                item.TotalCostSnapshot = null;
                item.CostValuationStatus = "Redacted";
            }
        }
        invoice.Payments = (await multi.ReadAsync<PaymentResponse>()).ToList();

        await Send.OkAsync(invoice, ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public Guid TicketId { get; set; }
        public string? TicketNumber { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public string ServiceCenterAddress { get; set; } = string.Empty;
        public string ServiceCenterPhone { get; set; } = string.Empty;
        public string InvoiceNumber { get; set; } = string.Empty;
        public string CustomerName { get; set; } = string.Empty;
        public string CustomerPhone { get; set; } = string.Empty;
        public string? CustomerEmail { get; set; }
        public string? CustomerAddress { get; set; }
        public string? BicycleSnapshot { get; set; }
        public string TaxMode { get; set; } = string.Empty;
        public decimal SubTotal { get; set; }
        public decimal DiscountAmount { get; set; }
        public decimal TaxableAmount { get; set; }
        public decimal TotalTaxAmount { get; set; }
        public decimal GrandTotal { get; set; }
        public decimal AdvanceAppliedAmount { get; set; }
        public decimal PaidAmount { get; set; }
        public decimal DueAmount { get; set; }
        public string InvoiceStatus { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
        public bool IsLocked { get; set; }
        public bool HasUnknownCost { get; set; }
        public DateTimeOffset? IssuedAt { get; set; }
        public Guid? JournalEntryId { get; set; }
        public Guid? CogsJournalEntryId { get; set; }
        public string? Notes { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
        public List<ItemResponse> Items { get; set; } = new();
        public List<PaymentResponse> Payments { get; set; } = new();
    }

    public class ItemResponse
    {
        public Guid Id { get; set; }
        public string ItemType { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public string? HsnSacCode { get; set; }
        public int Quantity { get; set; }
        public decimal UnitPrice { get; set; }
        public decimal DiscountAmount { get; set; }
        public decimal TaxableValue { get; set; }
        public decimal GstRate { get; set; }
        public decimal TaxAmount { get; set; }
        public decimal TotalAmount { get; set; }
        public Guid? ProductId { get; set; }
        public Guid? ServiceId { get; set; }
        public decimal? UnitCostSnapshot { get; set; }
        public decimal? TotalCostSnapshot { get; set; }
        public string? CostValuationStatus { get; set; }
    }

    public class PaymentResponse
    {
        public Guid Id { get; set; }
        public string PaymentMethod { get; set; } = string.Empty;
        public string? TransactionReference { get; set; }
        public decimal Amount { get; set; }
        public string PaymentStatus { get; set; } = string.Empty;
        public DateTimeOffset PaidAt { get; set; }
        public string? Notes { get; set; }
    }
}
