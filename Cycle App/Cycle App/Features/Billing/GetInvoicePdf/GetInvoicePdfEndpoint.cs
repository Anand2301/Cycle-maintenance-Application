using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Billing.GetInvoicePdf;

public class GetInvoicePdfEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetInvoicePdfEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/invoices/{id}/pdf");
        Roles("Admin", "Manager", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid invoice ID.", "id", ErrorCodes.InvalidInputFormat, "Invalid ID.", ct);
            return;
        }

        await using var conn = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        var scope = await conn.QuerySingleOrDefaultAsync<(Guid ServiceCenterId, Guid? AssigneeId)?>(
            new CommandDefinition("SELECT i.ServiceCenterId, t.AssigneeId FROM public.Invoices i INNER JOIN public.Tickets t ON t.Id = i.TicketId WHERE i.Id = @Id;", new { Id = id }, cancellationToken: ct));
        if (!scope.HasValue)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }
        if (!await WorkshopScopeHelper.CanAccessTicketForBillingAsync(conn, null, _currentUser, scope.Value.ServiceCenterId, scope.Value.AssigneeId, ct))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "You do not have permission to download this invoice.", ct: ct);
            return;
        }

        var data = await InvoiceDocumentLoader.LoadAsync(_dbConnectionFactory, id, ct);
        if (data is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }

        var pdfBytes = WorkshopInvoicePdfBuilder.BuildA4Pdf(data);
        var safeNumber = string.Concat(data.InvoiceNumber.Where(c => char.IsLetterOrDigit(c) || c == '-' || c == '_'));
        if (string.IsNullOrEmpty(safeNumber)) safeNumber = "invoice";

        await Send.BytesAsync(pdfBytes, $"FreeWheel-Factory-Invoice-{safeNumber}.pdf", "application/pdf", cancellation: ct);
    }
}

internal static class InvoiceDocumentLoader
{
    public static async Task<WorkshopInvoicePdfBuilder.PdfInvoiceData?> LoadAsync(
        IDbConnectionFactory dbConnectionFactory,
        Guid invoiceId,
        CancellationToken ct)
    {
        await using var connection = await dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                i.InvoiceNumber,
                i.InvoiceStatus,
                i.PaymentStatus,
                COALESCE(i.IssuedAt, i.CreatedAt) AS Date,
                i.ServiceCenterName,
                i.ServiceCenterAddress,
                i.ServiceCenterPhone,
                i.ServiceCenterGstin,
                i.ServiceCenterStateCode,
                i.CustomerName,
                i.CustomerPhone,
                i.CustomerEmail,
                i.CustomerAddress,
                i.CustomerGstin,
                i.BicycleSnapshot,
                t.TicketNumber,
                i.TaxMode,
                i.SubTotal,
                i.DiscountAmount,
                i.TaxableAmount,
                i.CgstAmount,
                i.SgstAmount,
                i.IgstAmount,
                i.TotalTaxAmount,
                i.GrandTotal,
                i.AdvanceAppliedAmount,
                i.PaidAmount,
                i.DueAmount,
                i.Notes
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE i.Id = @Id;

            SELECT
                ItemType,
                Description,
                HsnSacCode,
                Quantity,
                UnitPrice,
                DiscountAmount,
                TaxableValue,
                GstRate,
                CgstAmount,
                SgstAmount,
                IgstAmount,
                (CgstAmount + SgstAmount + IgstAmount) AS TaxAmount,
                TotalAmount
            FROM public.InvoiceItems
            WHERE InvoiceId = @Id
            ORDER BY Id ASC;

            SELECT
                PaymentMethod,
                Amount,
                PaymentStatus,
                PaidAt,
                TransactionReference,
                Notes
            FROM public.Payments
            WHERE InvoiceId = @Id
            ORDER BY PaidAt ASC, Id ASC;
            """;

        using var multi = await connection.QueryMultipleAsync(new CommandDefinition(sql, new { Id = invoiceId }, cancellationToken: ct));
        var header = await multi.ReadSingleOrDefaultAsync<HeaderRow>();
        if (header is null) return null;

        var items = (await multi.ReadAsync<ItemRow>())
            .Select(i => new WorkshopInvoicePdfBuilder.PdfInvoiceLine(
                i.ItemType,
                i.Description,
                i.Quantity,
                i.UnitPrice,
                i.DiscountAmount,
                i.TaxableValue,
                i.TaxAmount,
                i.TotalAmount,
                i.HsnSacCode,
                i.GstRate,
                i.CgstAmount,
                i.SgstAmount,
                i.IgstAmount))
            .ToList();

        var payments = (await multi.ReadAsync<PaymentRow>())
            .Select(p => new WorkshopInvoicePdfBuilder.PdfPaymentEntry(
                p.PaymentMethod,
                p.Amount,
                p.PaymentStatus,
                p.PaidAt,
                p.TransactionReference,
                p.Notes))
            .ToList();

        return new WorkshopInvoicePdfBuilder.PdfInvoiceData(
            header.InvoiceNumber,
            header.InvoiceStatus,
            header.Date,
            header.ServiceCenterName,
            header.ServiceCenterAddress,
            header.ServiceCenterPhone,
            header.CustomerName,
            header.CustomerPhone,
            header.BicycleSnapshot,
            header.SubTotal,
            header.DiscountAmount,
            header.TotalTaxAmount,
            header.GrandTotal,
            header.AdvanceAppliedAmount,
            header.PaidAmount,
            header.DueAmount,
            header.Notes,
            items,
            CustomerEmail: header.CustomerEmail,
            CustomerAddress: header.CustomerAddress,
            CustomerGstin: header.CustomerGstin,
            ServiceCenterGstin: header.ServiceCenterGstin,
            ServiceCenterStateCode: header.ServiceCenterStateCode,
            TicketNumber: header.TicketNumber,
            PaymentStatus: header.PaymentStatus,
            TaxMode: header.TaxMode,
            TaxableAmount: header.TaxableAmount,
            CgstAmount: header.CgstAmount,
            SgstAmount: header.SgstAmount,
            IgstAmount: header.IgstAmount,
            Payments: payments);
    }

    private sealed class HeaderRow
    {
        public string InvoiceNumber { get; set; } = string.Empty;
        public string InvoiceStatus { get; set; } = string.Empty;
        public string? PaymentStatus { get; set; }
        public DateTimeOffset Date { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public string ServiceCenterAddress { get; set; } = string.Empty;
        public string ServiceCenterPhone { get; set; } = string.Empty;
        public string? ServiceCenterGstin { get; set; }
        public string? ServiceCenterStateCode { get; set; }
        public string CustomerName { get; set; } = string.Empty;
        public string CustomerPhone { get; set; } = string.Empty;
        public string? CustomerEmail { get; set; }
        public string? CustomerAddress { get; set; }
        public string? CustomerGstin { get; set; }
        public string? BicycleSnapshot { get; set; }
        public string? TicketNumber { get; set; }
        public string? TaxMode { get; set; }
        public decimal SubTotal { get; set; }
        public decimal DiscountAmount { get; set; }
        public decimal TaxableAmount { get; set; }
        public decimal CgstAmount { get; set; }
        public decimal SgstAmount { get; set; }
        public decimal IgstAmount { get; set; }
        public decimal TotalTaxAmount { get; set; }
        public decimal GrandTotal { get; set; }
        public decimal AdvanceAppliedAmount { get; set; }
        public decimal PaidAmount { get; set; }
        public decimal DueAmount { get; set; }
        public string? Notes { get; set; }
    }

    private sealed class ItemRow
    {
        public string ItemType { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public string? HsnSacCode { get; set; }
        public int Quantity { get; set; }
        public decimal UnitPrice { get; set; }
        public decimal DiscountAmount { get; set; }
        public decimal TaxableValue { get; set; }
        public decimal GstRate { get; set; }
        public decimal CgstAmount { get; set; }
        public decimal SgstAmount { get; set; }
        public decimal IgstAmount { get; set; }
        public decimal TaxAmount { get; set; }
        public decimal TotalAmount { get; set; }
    }

    private sealed class PaymentRow
    {
        public string PaymentMethod { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public string PaymentStatus { get; set; } = string.Empty;
        public DateTimeOffset PaidAt { get; set; }
        public string? TransactionReference { get; set; }
        public string? Notes { get; set; }
    }
}
