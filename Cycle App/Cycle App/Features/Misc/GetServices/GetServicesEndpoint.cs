using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Misc.GetServices;

public class GetServicesEndpoint : EndpointWithoutRequest<List<GetServicesEndpoint.Response>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetServicesEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/misc/services");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT Id, Name
            FROM Services
            WHERE IsActive = TRUE
            ORDER BY LOWER(Name) ASC, Id ASC;
            """;

        var items = (await connection.QueryAsync<Response>(
            new CommandDefinition(sql, cancellationToken: ct))).ToList();

        await Send.OkAsync(items, ct);
    }

    public new sealed class Response
    {
        public Guid Id { get; set; }
        public string Name { get; set; } = string.Empty;
    }
}
