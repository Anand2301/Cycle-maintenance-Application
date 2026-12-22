using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Misc.GetPriorities;

public class GetPrioritiesEndpoint
    : EndpointWithoutRequest<List<GetPrioritiesEndpoint.Response>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetPrioritiesEndpoint(
        IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/misc/priorities");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                Id,
                Name
            FROM Priorities
            WHERE IsActive = TRUE
            ORDER BY Name;
            """;

        var priorities = await connection.QueryAsync<Response>(
            new CommandDefinition(sql, cancellationToken: ct));

        await Send.OkAsync(
            priorities.ToList(),
            ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }

        public string Name { get; set; } = string.Empty;
    }
}