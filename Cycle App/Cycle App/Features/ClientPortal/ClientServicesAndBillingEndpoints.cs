using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.ClientPortal;

public class GetClientServicesEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientServicesEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/services"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var items = (await conn.QueryAsync<dynamic>(new CommandDefinition("""
            SELECT t.Id, t.TicketNumber, s.Name AS Status, c.Brand, c.Model, c.SerialNumber,
                   sc.Name AS ServiceCenterName, t.Description, t.EstimatedCompletionDate, t.CreatedAt, t.UpdatedAt
            FROM public.Tickets t
            INNER JOIN public.Statuses s ON s.Id = t.StatusId
            INNER JOIN public.Cycles c ON c.Id = t.CycleId
            INNER JOIN public.ServiceCenters sc ON sc.Id = t.ServiceCenterId
            WHERE t.CustomerId = @CustomerId AND t.DeletedAt IS NULL
            ORDER BY t.CreatedAt DESC
            LIMIT 50;
            """, new { CustomerId = customerId }, cancellationToken: ct))).ToList();
        await Send.OkAsync(new { items }, ct);
    }
}

public class GetClientServiceDetailEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientServiceDetailEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/services/{id}"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        var id = Route<Guid>("id");
        await using var conn = await _db.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT t.Id, t.TicketNumber, s.Name AS Status, c.Brand, c.Model, c.SerialNumber,
                   sc.Name AS ServiceCenterName, t.Description, t.EstimatedCompletionDate, t.CompletedAt, t.CreatedAt
            FROM public.Tickets t
            INNER JOIN public.Statuses s ON s.Id = t.StatusId
            INNER JOIN public.Cycles c ON c.Id = t.CycleId
            INNER JOIN public.ServiceCenters sc ON sc.Id = t.ServiceCenterId
            WHERE t.Id = @Id AND t.CustomerId = @CustomerId AND t.DeletedAt IS NULL;

            SELECT Note, CreatedAt
            FROM public.TicketNotes
            WHERE TicketId = @Id AND IsInternal = FALSE
            ORDER BY CreatedAt ASC;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { Id = id, CustomerId = customerId }, cancellationToken: ct));
        var ticket = await multi.ReadSingleOrDefaultAsync<dynamic>();
        if (ticket is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service record not found.", ct: ct);
            return;
        }
        var publicNotes = (await multi.ReadAsync<dynamic>()).ToList();
        await Send.OkAsync(new { service = ticket, publicNotes }, ct);
    }
}

public class GetClientServiceHistoryEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientServiceHistoryEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/service-history"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var items = (await conn.QueryAsync<dynamic>(new CommandDefinition("""
            SELECT sh.Id, sh.TicketId, t.TicketNumber, sh.CycleBrand, sh.CycleModel, sh.CycleSerialNumber,
                   sh.Diagnosis, sh.WorkPerformed, sh.CompletionNotes, sh.FinalAmount, sh.ServiceDate AS CompletedAt,
                   (tf.Id IS NOT NULL) AS HasFeedback, tf.OverallRating
            FROM public.ServiceHistory sh
            INNER JOIN public.Tickets t ON t.Id = sh.TicketId
            LEFT JOIN public.TicketFeedback tf ON tf.TicketId = sh.TicketId
            WHERE sh.CustomerId = @CustomerId
            ORDER BY sh.ServiceDate DESC
            LIMIT 50;
            """, new { CustomerId = customerId }, cancellationToken: ct))).ToList();
        await Send.OkAsync(new { items }, ct);
    }
}

public class GetClientInvoicesEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientInvoicesEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/invoices"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var items = (await conn.QueryAsync<dynamic>(new CommandDefinition("""
            SELECT i.Id, i.InvoiceNumber, i.ServiceCenterName, i.BicycleSnapshot,
                   i.SubTotal, i.DiscountAmount, i.TotalTaxAmount, i.GrandTotal,
                   i.AdvanceAppliedAmount, i.PaidAmount, i.DueAmount,
                   i.InvoiceStatus, i.PaymentStatus, i.IssuedAt
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE t.CustomerId = @CustomerId AND i.InvoiceStatus NOT IN ('Draft', 'Cancelled')
            ORDER BY COALESCE(i.IssuedAt, i.CreatedAt) DESC
            LIMIT 50;
            """, new { CustomerId = customerId }, cancellationToken: ct))).ToList();
        await Send.OkAsync(new { items }, ct);
    }
}

public class GetClientInvoiceDetailEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientInvoiceDetailEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/invoices/{id}"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        var id = Route<Guid>("id");
        await using var conn = await _db.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT i.Id, i.InvoiceNumber, i.ServiceCenterName, i.ServiceCenterAddress, i.ServiceCenterPhone,
                   i.CustomerName, i.CustomerPhone, i.BicycleSnapshot,
                   i.SubTotal, i.DiscountAmount, i.TotalTaxAmount, i.GrandTotal,
                   i.AdvanceAppliedAmount, i.PaidAmount, i.DueAmount,
                   i.InvoiceStatus, i.PaymentStatus, i.IssuedAt, i.Notes
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE i.Id = @Id AND t.CustomerId = @CustomerId AND i.InvoiceStatus NOT IN ('Draft', 'Cancelled');

            SELECT ItemType, Description, Quantity, UnitPrice, DiscountAmount, TaxableValue,
                   GstRate, (CgstAmount + SgstAmount + IgstAmount) AS TaxAmount, TotalAmount
            FROM public.InvoiceItems
            WHERE InvoiceId = @Id
            ORDER BY Id ASC;

            SELECT PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, Notes
            FROM public.Payments
            WHERE InvoiceId = @Id
            ORDER BY PaidAt ASC;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { Id = id, CustomerId = customerId }, cancellationToken: ct));
        var invoice = await multi.ReadSingleOrDefaultAsync<dynamic>();
        if (invoice is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }
        var items = (await multi.ReadAsync<dynamic>()).ToList();
        var payments = (await multi.ReadAsync<dynamic>()).ToList();
        await Send.OkAsync(new { invoice, items, payments }, ct);
    }
}

public class GetClientInvoicePdfEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientInvoicePdfEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/invoices/{id}/pdf"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        var id = Route<Guid>("id");
        await using var conn = await _db.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT i.InvoiceNumber, i.InvoiceStatus, COALESCE(i.IssuedAt, i.CreatedAt) AS Date,
                   i.ServiceCenterName, i.ServiceCenterAddress, i.ServiceCenterPhone,
                   i.CustomerName, i.CustomerPhone, i.BicycleSnapshot,
                   i.SubTotal, i.DiscountAmount, i.TotalTaxAmount, i.GrandTotal,
                   i.AdvanceAppliedAmount, i.PaidAmount, i.DueAmount, i.Notes
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE i.Id = @Id AND t.CustomerId = @CustomerId AND i.InvoiceStatus NOT IN ('Draft', 'Cancelled');

            SELECT ItemType, Description, Quantity, UnitPrice, DiscountAmount, TaxableValue,
                   (CgstAmount + SgstAmount + IgstAmount) AS TaxAmount, TotalAmount
            FROM public.InvoiceItems
            WHERE InvoiceId = @Id
            ORDER BY Id ASC;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { Id = id, CustomerId = customerId }, cancellationToken: ct));
        var header = await multi.ReadSingleOrDefaultAsync<PdfHeaderRow>();
        if (header is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }
        var items = (await multi.ReadAsync<WorkshopInvoicePdfBuilder.PdfInvoiceLine>()).ToList();

        var pdfBytes = WorkshopInvoicePdfBuilder.BuildA4Pdf(new WorkshopInvoicePdfBuilder.PdfInvoiceData(
            header.InvoiceNumber, header.InvoiceStatus, header.Date,
            header.ServiceCenterName, header.ServiceCenterAddress, header.ServiceCenterPhone,
            header.CustomerName, header.CustomerPhone, header.BicycleSnapshot,
            header.SubTotal, header.DiscountAmount, header.TotalTaxAmount, header.GrandTotal,
            header.AdvanceAppliedAmount, header.PaidAmount, header.DueAmount, header.Notes, items));

        var safe = string.Concat(header.InvoiceNumber.Where(c => char.IsLetterOrDigit(c) || c == '-' || c == '_'));
        await Send.BytesAsync(pdfBytes, $"invoice-{safe}.pdf", "application/pdf", cancellation: ct);
    }

    private sealed class PdfHeaderRow
    {
        public string InvoiceNumber { get; set; } = string.Empty;
        public string InvoiceStatus { get; set; } = string.Empty;
        public DateTimeOffset Date { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public string ServiceCenterAddress { get; set; } = string.Empty;
        public string ServiceCenterPhone { get; set; } = string.Empty;
        public string CustomerName { get; set; } = string.Empty;
        public string CustomerPhone { get; set; } = string.Empty;
        public string? BicycleSnapshot { get; set; }
        public decimal SubTotal { get; set; }
        public decimal DiscountAmount { get; set; }
        public decimal TotalTaxAmount { get; set; }
        public decimal GrandTotal { get; set; }
        public decimal AdvanceAppliedAmount { get; set; }
        public decimal PaidAmount { get; set; }
        public decimal DueAmount { get; set; }
        public string? Notes { get; set; }
    }
}

public class GetClientPaymentsEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientPaymentsEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/payments"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        await using var conn = await _db.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT p.Id, i.InvoiceNumber, p.PaymentMethod, p.TransactionReference, p.Amount, p.PaymentStatus, p.PaidAt, p.Notes
            FROM public.Payments p
            INNER JOIN public.Invoices i ON i.Id = p.InvoiceId
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE t.CustomerId = @CustomerId AND i.InvoiceStatus NOT IN ('Draft', 'Cancelled')
            ORDER BY p.PaidAt DESC
            LIMIT 50;

            SELECT ta.Id, t.TicketNumber, ta.PaymentMethod, ta.Amount, ta.AppliedAmount, (ta.Amount - ta.AppliedAmount) AS UnappliedAmount, ta.ReceivedAt
            FROM public.TicketAdvances ta
            INNER JOIN public.Tickets t ON t.Id = ta.TicketId
            WHERE ta.CustomerId = @CustomerId
            ORDER BY ta.ReceivedAt DESC
            LIMIT 50;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { CustomerId = customerId }, cancellationToken: ct));
        var payments = (await multi.ReadAsync<dynamic>()).ToList();
        var advances = (await multi.ReadAsync<dynamic>()).ToList();
        await Send.OkAsync(new { payments, advances }, ct);
    }
}
