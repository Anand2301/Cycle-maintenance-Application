using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Billing.RecordTicketAdvance;

public class RecordTicketAdvanceEndpoint : Endpoint<RecordTicketAdvanceEndpoint.Request, RecordTicketAdvanceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly IBillingJournalService _billingJournal;

    public RecordTicketAdvanceEndpoint(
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
        Post("/api/tickets/{id}/advances");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        var ticketId = Route<Guid>("id");
        if (ticketId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid ticket ID.", "id", ErrorCodes.InvalidInputFormat, "Invalid ID.", ct);
            return;
        }

        var method = string.Equals(req.PaymentMethod.Trim(), "UPI", StringComparison.OrdinalIgnoreCase) ? "UPI" : "Cash";
        var idempotencyKey = string.IsNullOrWhiteSpace(req.IdempotencyKey) ? null : req.IdempotencyKey.Trim();

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        const string ticketSql = """
            SELECT t.Id, t.ServiceCenterId, t.CustomerId, s.Name AS StatusName
            FROM public.Tickets t
            INNER JOIN public.Statuses s ON s.Id = t.StatusId
            WHERE t.Id = @TicketId AND t.DeletedAt IS NULL
            FOR UPDATE OF t;
            """;
        var ticket = await connection.QuerySingleOrDefaultAsync<(Guid Id, Guid ServiceCenterId, Guid CustomerId, string StatusName)>(
            new CommandDefinition(ticketSql, new { TicketId = ticketId }, transaction: transaction, cancellationToken: ct));

        if (ticket.Id == Guid.Empty)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.TicketNotFound, "Ticket not found.", ct: ct);
            return;
        }

        if (string.Equals(ticket.StatusName, "Cancelled", StringComparison.OrdinalIgnoreCase))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Cannot record advance on a cancelled ticket.", ct: ct);
            return;
        }

        if (idempotencyKey is not null)
        {
            const string replaySql = """
                SELECT Id, TicketId, PaymentMethod, Amount, AppliedAmount, ReceivedAt, JournalEntryId
                FROM public.TicketAdvances
                WHERE TicketId = @TicketId AND IdempotencyKey = @Key;
                """;
            var existing = await connection.QuerySingleOrDefaultAsync<Response>(
                new CommandDefinition(replaySql, new { TicketId = ticketId, Key = idempotencyKey }, transaction: transaction, cancellationToken: ct));

            if (existing is not null)
            {
                existing.IdempotentReplay = true;
                await transaction.CommitAsync(ct);
                await Send.OkAsync(existing, ct);
                return;
            }
        }

        var advanceId = Guid.NewGuid();
        var receivedAt = DateTimeOffset.UtcNow;
        var todayIst = DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.UtcNow, "Asia/Kolkata"));

        var journalId = await _billingJournal.PostTicketAdvanceAsync(
            connection, transaction, ticket.ServiceCenterId, advanceId, ticketId,
            todayIst, method, req.Amount, _currentUser.UserId, ct);

        const string insertSql = """
            INSERT INTO public.TicketAdvances (
                Id, TicketId, ServiceCenterId, CustomerId, PaymentMethod, Amount, AppliedAmount,
                PaymentReference, Notes, ReceivedAt, RecordedByUserId, JournalEntryId, IdempotencyKey
            )
            VALUES (
                @Id, @TicketId, @ServiceCenterId, @CustomerId, @PaymentMethod, @Amount, 0.00,
                @Ref, @Notes, @ReceivedAt, @ActorId, @JournalId, @IdempotencyKey
            );
            """;

        await connection.ExecuteAsync(new CommandDefinition(
            insertSql,
            new
            {
                Id = advanceId,
                TicketId = ticketId,
                ticket.ServiceCenterId,
                ticket.CustomerId,
                PaymentMethod = method,
                req.Amount,
                Ref = string.IsNullOrWhiteSpace(req.PaymentReference) ? null : req.PaymentReference.Trim(),
                Notes = string.IsNullOrWhiteSpace(req.Notes) ? null : req.Notes.Trim(),
                ReceivedAt = receivedAt,
                ActorId = _currentUser.UserId,
                JournalId = journalId,
                IdempotencyKey = idempotencyKey
            },
            transaction: transaction, cancellationToken: ct));

        await transaction.CommitAsync(ct);

        await Send.ResponseAsync(new Response
        {
            Id = advanceId,
            TicketId = ticketId,
            PaymentMethod = method,
            Amount = req.Amount,
            AppliedAmount = 0.00m,
            ReceivedAt = receivedAt,
            JournalEntryId = journalId,
            IdempotentReplay = false
        }, StatusCodes.Status201Created, ct);
    }

    public class Request
    {
        public string PaymentMethod { get; set; } = "Cash";
        public decimal Amount { get; set; }
        public string? PaymentReference { get; set; }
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
            RuleFor(x => x.Amount)
                .GreaterThan(0m)
                .LessThanOrEqualTo(CatalogueValidation.MaxMonetaryAmount);
        }
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public Guid TicketId { get; set; }
        public string PaymentMethod { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public decimal AppliedAmount { get; set; }
        public DateTimeOffset ReceivedAt { get; set; }
        public Guid? JournalEntryId { get; set; }
        public bool IdempotentReplay { get; set; }
    }
}
