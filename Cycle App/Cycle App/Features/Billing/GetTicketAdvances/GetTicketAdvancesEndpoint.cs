using Cycle_App.Common.Errors;
using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Billing.GetTicketAdvances;

public class GetTicketAdvancesEndpoint : EndpointWithoutRequest<List<GetTicketAdvancesEndpoint.Response>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetTicketAdvancesEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/tickets/{id}/advances");
        Roles("Admin");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var ticketId = Route<Guid>("id");
        if (ticketId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid ticket ID.", "id", ErrorCodes.InvalidInputFormat, "Invalid ID.", ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT Id, TicketId, PaymentMethod, Amount, AppliedAmount, PaymentReference, Notes, ReceivedAt, JournalEntryId
            FROM public.TicketAdvances
            WHERE TicketId = @TicketId
            ORDER BY ReceivedAt ASC, Id ASC;
            """;

        var rows = (await connection.QueryAsync<Response>(
            new CommandDefinition(sql, new { TicketId = ticketId }, cancellationToken: ct))).ToList();

        await Send.OkAsync(rows, ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public Guid TicketId { get; set; }
        public string PaymentMethod { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public decimal AppliedAmount { get; set; }
        public string? PaymentReference { get; set; }
        public string? Notes { get; set; }
        public DateTimeOffset ReceivedAt { get; set; }
        public Guid? JournalEntryId { get; set; }
    }
}
