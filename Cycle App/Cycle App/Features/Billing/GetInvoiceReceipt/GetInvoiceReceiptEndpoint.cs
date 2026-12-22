using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Billing.GetInvoicePdf;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Billing.GetInvoiceReceipt;

public class GetInvoiceReceiptEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetInvoiceReceiptEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/invoices/{id}/receipt");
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
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "You do not have permission to download this receipt.", ct: ct);
            return;
        }

        var data = await InvoiceDocumentLoader.LoadAsync(_dbConnectionFactory, id, ct);
        if (data is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }

        var pdfBytes = WorkshopInvoicePdfBuilder.BuildThermalPdf(data);
        var safeNumber = string.Concat(data.InvoiceNumber.Where(c => char.IsLetterOrDigit(c) || c == '-' || c == '_'));
        if (string.IsNullOrEmpty(safeNumber)) safeNumber = "receipt";

        await Send.BytesAsync(pdfBytes, $"receipt-{safeNumber}.pdf", "application/pdf", cancellation: ct);
    }
}
