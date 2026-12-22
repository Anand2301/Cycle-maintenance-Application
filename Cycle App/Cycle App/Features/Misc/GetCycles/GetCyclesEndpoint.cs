using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Misc.GetCycles;

public class GetCyclesEndpoint
    : EndpointWithoutRequest<List<GetCyclesEndpoint.Response>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetCyclesEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/misc/cycles");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                cy.Id,
                cy.Model,
                cy.SerialNumber,
                c.Name AS CustomerName
            FROM Cycles cy
            INNER JOIN CustomerProfiles c
                ON cy.CustomerId = c.Id
            WHERE cy.IsActive = TRUE
              AND cy.DeletedAt IS NULL
              AND c.IsActive = TRUE
              AND c.DeletedAt IS NULL
            ORDER BY cy.SerialNumber NULLS LAST, cy.Model;
            """;

        var cycles = await connection.QueryAsync<Response>(
            new CommandDefinition(sql, cancellationToken: ct));

        await Send.OkAsync(cycles.ToList(), ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public string? Model { get; set; }
        public string? SerialNumber { get; set; }
        public string? CustomerName { get; set; }
    }
}