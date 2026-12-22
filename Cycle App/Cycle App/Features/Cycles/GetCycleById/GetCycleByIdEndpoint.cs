using Cycle_App.Common.Errors;
using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Cycles.GetCycleById;

public class GetCycleByIdEndpoint : EndpointWithoutRequest<GetCyclesResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetCycleByIdEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/cycles/{id}");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var cycleId = Route<Guid>("id");
        if (cycleId == Guid.Empty)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "Invalid cycle ID.",
                "id",
                ErrorCodes.InvalidInputFormat,
                "Cycle ID must be a valid non-empty GUID.",
                ct);
            return;
        }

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
            WHERE c.Id = @Id
              AND c.DeletedAt IS NULL
              AND cu.DeletedAt IS NULL;
            """;

        var cycle = await connection.QuerySingleOrDefaultAsync<GetCyclesResponse>(
            new CommandDefinition(sql, new { Id = cycleId }, cancellationToken: ct));

        if (cycle is null)
        {
            await this.SendErrorAsync(
                StatusCodes.Status404NotFound,
                ErrorCodes.CycleNotFound,
                "Cycle not found.",
                "id",
                ErrorCodes.CycleNotFound,
                "Cycle not found.",
                ct);
            return;
        }

        await Send.OkAsync(cycle, ct);
    }
}
