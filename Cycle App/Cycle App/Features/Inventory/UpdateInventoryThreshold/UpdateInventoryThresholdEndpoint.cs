using Cycle_App.Common.Errors;
using Cycle_App.Data;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Inventory.UpdateInventoryThreshold;

public class UpdateInventoryThresholdEndpoint : Endpoint<UpdateInventoryThresholdEndpoint.Request, UpdateInventoryThresholdEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public UpdateInventoryThresholdEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Put("/api/inventory/{id}/threshold");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid inventory ID.", "id", ErrorCodes.InvalidInputFormat, "Inventory ID must be a valid GUID.", ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            UPDATE public.ServiceCenterInventory
            SET ReorderThreshold = @ReorderThreshold,
                UpdatedAt = NOW()
            WHERE Id = @Id
            RETURNING
                Id,
                QuantityOnHand,
                ReorderThreshold,
                CASE
                    WHEN QuantityOnHand = 0 THEN 'OutOfStock'
                    WHEN QuantityOnHand <= ReorderThreshold THEN 'LowStock'
                    ELSE 'InStock'
                END AS StockAlertStatus,
                UpdatedAt;
            """;

        var updated = await connection.QuerySingleOrDefaultAsync<Response>(
            new CommandDefinition(sql, new { Id = id, req.ReorderThreshold }, cancellationToken: ct));

        if (updated is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Inventory record not found.", ct: ct);
            return;
        }

        await Send.OkAsync(updated, ct);
    }

    public class Request
    {
        public int ReorderThreshold { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.ReorderThreshold)
                .GreaterThanOrEqualTo(0).WithMessage("Reorder threshold must be zero or greater.")
                .LessThanOrEqualTo(1_000_000).WithMessage("Reorder threshold exceeds maximum allowed.");
        }
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public int QuantityOnHand { get; set; }
        public int ReorderThreshold { get; set; }
        public string StockAlertStatus { get; set; } = string.Empty;
        public DateTimeOffset UpdatedAt { get; set; }
    }
}
