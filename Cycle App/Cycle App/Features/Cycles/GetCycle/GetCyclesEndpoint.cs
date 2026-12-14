using Cycle_App.Data;
using CycleMaintenance.Features.Cycles.GetCycle;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Cycles.GetCycle;

public class GetCyclesEndpoint
    : Endpoint<GetCyclesRequest, List<GetCyclesResponse>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetCyclesEndpoint(
        IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/cycles");
        Roles("Admin", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        GetCyclesRequest req,
        CancellationToken ct)
    {
        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{req.Search.Trim()}%";

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                c.Id,
                c.CustomerId,
                cu.Name AS CustomerName,
                c.Brand,
                c.Model,
                c.BicycleType,
                c.SerialNumber,
                c.Colour,
                c.PurchaseDate,
                c.Notes,
                c.QrToken,
                c.IsActive,
                c.CreatedAt,
                c.UpdatedAt
            FROM Cycles c
            INNER JOIN CustomerProfiles cu ON cu.Id = c.CustomerId
            WHERE c.DeletedAt IS NULL
              AND cu.DeletedAt IS NULL
              AND (@CustomerId IS NULL OR c.CustomerId = @CustomerId)
              AND (@IsActive IS NULL OR c.IsActive = @IsActive)
              AND (
                  @Search IS NULL
                  OR COALESCE(c.Brand, '') ILIKE @Search
                  OR c.Model ILIKE @Search
                  OR COALESCE(c.SerialNumber, '') ILIKE @Search
                  OR cu.Name ILIKE @Search
              )
            ORDER BY cu.Name ASC, c.Brand ASC NULLS LAST, c.Model ASC, c.Id ASC;
            """;

        var cycles = (await connection.QueryAsync<GetCyclesResponse>(
            new CommandDefinition(
                sql,
                new { req.CustomerId, req.IsActive, Search = searchPattern },
                cancellationToken: ct)))
            .ToList();

        await Send.OkAsync(cycles, ct);
    }
}
