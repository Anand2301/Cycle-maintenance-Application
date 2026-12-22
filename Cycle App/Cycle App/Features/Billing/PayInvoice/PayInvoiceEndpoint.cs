using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Billing.PayInvoice;

public class PayInvoiceEndpoint : Endpoint<PayInvoiceEndpoint.Request, PayInvoiceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly IBillingJournalService _billingJournal;

    public PayInvoiceEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser,
        IBillingJournalService billingJournal)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
        _billingJournal = billingJournal;
    }

    public override void Configure()
    {
        Post("/api/invoices/{id}/payments");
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
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid invoice ID.", "id", ErrorCodes.InvalidInputFormat, "Invalid ID.", ct);
            return;
        }

        var method = string.Equals(req.PaymentMethod.Trim(), "UPI", StringComparison.OrdinalIgnoreCase) ? "UPI" : "Cash";
        var idempotencyKey = string.IsNullOrWhiteSpace(req.IdempotencyKey) ? null : req.IdempotencyKey.Trim();

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        const string lockSql = """
            SELECT Id, ServiceCenterId, InvoiceNumber, InvoiceStatus, PaymentStatus, GrandTotal, PaidAmount, DueAmount
            FROM public.Invoices
            WHERE Id = @Id
            FOR UPDATE;
            """;
        var inv = await connection.QuerySingleOrDefaultAsync<InvoiceRow>(
            new CommandDefinition(lockSql, new { Id = id }, transaction: transaction, cancellationToken: ct));

        if (inv is null)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }

        if (idempotencyKey is not null)
        {
            const string replaySql = """
                SELECT Id, PaymentMethod, Amount, PaidAt, JournalEntryId
                FROM public.Payments
                WHERE InvoiceId = @InvoiceId AND IdempotencyKey = @Key;
                """;
            var existingPay = await connection.QuerySingleOrDefaultAsync<(Guid Id, string PaymentMethod, decimal Amount, DateTimeOffset PaidAt, Guid? JournalEntryId)>(
                new CommandDefinition(replaySql, new { InvoiceId = inv.Id, Key = idempotencyKey }, transaction: transaction, cancellationToken: ct));

            if (existingPay.Id != Guid.Empty)
            {
                await transaction.CommitAsync(ct);
                await Send.OkAsync(new Response
                {
                    PaymentId = existingPay.Id,
                    InvoiceId = inv.Id,
                    InvoiceNumber = inv.InvoiceNumber,
                    PaymentMethod = existingPay.PaymentMethod,
                    Amount = existingPay.Amount,
                    InvoiceStatus = inv.InvoiceStatus,
                    PaymentStatus = inv.PaymentStatus,
                    DueAmount = inv.DueAmount,
                    PaidAt = existingPay.PaidAt,
                    JournalEntryId = existingPay.JournalEntryId ?? Guid.Empty,
                    IdempotentReplay = true
                }, ct);
                return;
            }
        }

        if (string.Equals(inv.InvoiceStatus, "Draft", StringComparison.OrdinalIgnoreCase) ||
            string.Equals(inv.InvoiceStatus, "Cancelled", StringComparison.OrdinalIgnoreCase))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, $"Cannot record payment on a {inv.InvoiceStatus} invoice.", ct: ct);
            return;
        }

        if (inv.DueAmount <= 0m || string.Equals(inv.PaymentStatus, "Paid", StringComparison.OrdinalIgnoreCase))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, "Invoice is already fully paid.", ct: ct);
            return;
        }

        // Full settlement of remaining due balance required
        if (req.Amount != inv.DueAmount)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                $"Full remaining settlement is required. Expected {inv.DueAmount:F2}, got {req.Amount:F2}.",
                "amount",
                ErrorCodes.ValidationError,
                "Partial or over-payment is not permitted.",
                ct);
            return;
        }

        var paymentId = Guid.NewGuid();
        var paidAt = DateTimeOffset.UtcNow;
        var todayIst = DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.UtcNow, "Asia/Kolkata"));

        var journalId = await _billingJournal.PostInvoicePaymentAsync(
            connection, transaction, inv.ServiceCenterId, paymentId, inv.InvoiceNumber,
            todayIst, method, req.Amount, _currentUser.UserId, ct);

        const string insertPaySql = """
            INSERT INTO public.Payments (
                Id, InvoiceId, ServiceCenterId, PaymentMethod, TransactionReference,
                Amount, PaymentStatus, PaidAt, RecordedByUserId, Notes, JournalEntryId, IdempotencyKey
            )
            VALUES (
                @Id, @InvoiceId, @ServiceCenterId, @PaymentMethod, @Ref,
                @Amount, 'Completed', @PaidAt, @ActorId, @Notes, @JournalId, @IdempotencyKey
            );
            """;

        await connection.ExecuteAsync(new CommandDefinition(
            insertPaySql,
            new
            {
                Id = paymentId,
                InvoiceId = inv.Id,
                inv.ServiceCenterId,
                PaymentMethod = method,
                Ref = string.IsNullOrWhiteSpace(req.TransactionReference) ? null : req.TransactionReference.Trim(),
                req.Amount,
                PaidAt = paidAt,
                ActorId = _currentUser.UserId,
                Notes = string.IsNullOrWhiteSpace(req.Notes) ? "Final settlement" : req.Notes.Trim(),
                JournalId = journalId,
                IdempotencyKey = idempotencyKey
            },
            transaction: transaction, cancellationToken: ct));

        await connection.ExecuteAsync(new CommandDefinition(
            "SELECT public.recalculate_invoice_financials(@InvoiceId);",
            new { InvoiceId = inv.Id }, transaction: transaction, cancellationToken: ct));

        var updated = await connection.QuerySingleAsync<(string InvoiceStatus, string PaymentStatus, decimal DueAmount)>(
            new CommandDefinition("SELECT InvoiceStatus, PaymentStatus, DueAmount FROM public.Invoices WHERE Id = @Id;", new { inv.Id }, transaction: transaction, cancellationToken: ct));

        await transaction.CommitAsync(ct);

        await Send.OkAsync(new Response
        {
            PaymentId = paymentId,
            InvoiceId = inv.Id,
            InvoiceNumber = inv.InvoiceNumber,
            PaymentMethod = method,
            Amount = req.Amount,
            InvoiceStatus = updated.InvoiceStatus,
            PaymentStatus = updated.PaymentStatus,
            DueAmount = updated.DueAmount,
            PaidAt = paidAt,
            JournalEntryId = journalId,
            IdempotentReplay = false
        }, ct);
    }

    public class Request
    {
        public string PaymentMethod { get; set; } = "Cash";
        public decimal Amount { get; set; }
        public string? TransactionReference { get; set; }
        public string? Notes { get; set; }
        public string? IdempotencyKey { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.PaymentMethod)
                .NotEmpty()
                .Must(m => string.Equals(m?.Trim(), "Cash", StringComparison.OrdinalIgnoreCase) ||
                           string.Equals(m?.Trim(), "UPI", StringComparison.OrdinalIgnoreCase))
                .WithMessage("Payment method must be Cash or UPI.");
            RuleFor(x => x.Amount).GreaterThan(0m).WithMessage("Payment amount must be greater than zero.");
        }
    }

    public new class Response
    {
        public Guid PaymentId { get; set; }
        public Guid InvoiceId { get; set; }
        public string InvoiceNumber { get; set; } = string.Empty;
        public string PaymentMethod { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public string InvoiceStatus { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
        public decimal DueAmount { get; set; }
        public DateTimeOffset PaidAt { get; set; }
        public Guid JournalEntryId { get; set; }
        public bool IdempotentReplay { get; set; }
    }

    private sealed class InvoiceRow
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string InvoiceNumber { get; set; } = string.Empty;
        public string InvoiceStatus { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
        public decimal GrandTotal { get; set; }
        public decimal PaidAmount { get; set; }
        public decimal DueAmount { get; set; }
    }
}
