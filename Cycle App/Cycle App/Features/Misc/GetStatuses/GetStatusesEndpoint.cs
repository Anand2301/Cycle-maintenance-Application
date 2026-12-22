using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Misc.GetStatuses;

public class GetStatusesEndpoint
    : EndpointWithoutRequest<List<GetStatusesEndpoint.Response>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetStatusesEndpoint(
        IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/misc/statuses");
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
            FROM Statuses
            WHERE IsActive = TRUE
            ORDER BY Name;
            """;

        var statuses = await connection.QueryAsync<Response>(
            new CommandDefinition(sql, cancellationToken: ct));

        await Send.OkAsync(
            statuses.ToList(),
            ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }

        public string Name { get; set; } = string.Empty;
    }
}