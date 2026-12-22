using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Misc.GetCustomerCycles;

public class GetCustomerCyclesEndpoint
    : Endpoint<GetCustomerCyclesEndpoint.Request,
        List<GetCustomerCyclesEndpoint.Response>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetCustomerCyclesEndpoint(
        IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/misc/customers/{CustomerId}/cycles");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        Request req,
        CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                cy.Id,
                cy.Brand,
                cy.Model,
                cy.SerialNumber
            FROM Cycles cy
            INNER JOIN CustomerProfiles c
                ON cy.CustomerId = c.Id
            WHERE cy.CustomerId = @CustomerId
              AND cy.IsActive = TRUE
              AND cy.DeletedAt IS NULL
              AND c.IsActive = TRUE
              AND c.DeletedAt IS NULL
            ORDER BY cy.Brand NULLS LAST, cy.Model, cy.SerialNumber NULLS LAST;
            """;

        var cycles = await connection.QueryAsync<Response>(
            new CommandDefinition(
                sql,
                new
                {
                    req.CustomerId
                },
                cancellationToken: ct));

        await Send.OkAsync(cycles.ToList(), ct);
    }

    public class Request
    {
        public Guid CustomerId { get; set; }
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public string? Brand { get; set; }
        public string? Model { get; set; }
        public string? SerialNumber { get; set; }
    }
}