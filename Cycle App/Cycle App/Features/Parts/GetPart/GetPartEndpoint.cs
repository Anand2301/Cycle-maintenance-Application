using Cycle_App.Data;
using Cycle_App.Common.Errors;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Parts.GetPart;

public class GetPartEndpoint : Endpoint<GetPartEndpoint.Request, GetPartEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetPartEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/parts/{Id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (req.Id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Valid part ID is required.", "id", ErrorCodes.ValidationError, "Invalid part ID.", ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                Id,
                Sku,
                HsnSacCode,
                Name,
                CostPrice AS PurchaseCost,
                UnitPrice AS SellingPrice,
                GstRate,
                PurchaseTaxRate,
                (Sku IS NULL OR BTRIM(Sku) = '' OR HsnSacCode IS NULL OR BTRIM(HsnSacCode) = '') AS HasIncompleteIdentifiers,
                IsActive,
                CreatedAt,
                UpdatedAt,
                CreatedBy,
                UpdatedBy
            FROM Products
            WHERE Id = @Id;
            """;

        var part = await connection.QuerySingleOrDefaultAsync<Response>(
            new CommandDefinition(sql, new { req.Id }, cancellationToken: ct));

        if (part is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Part not found.", "id", ErrorCodes.NotFound, "Part not found.", ct);
            return;
        }

        await Send.OkAsync(part, ct);
    }

    public class Request
    {
        public Guid Id { get; set; }
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public string? Sku { get; set; }
        public string? HsnSacCode { get; set; }
        public string Name { get; set; } = string.Empty;
        public decimal PurchaseCost { get; set; }
        public decimal SellingPrice { get; set; }
        public decimal GstRate { get; set; }
        public decimal? PurchaseTaxRate { get; set; }
        public bool HasIncompleteIdentifiers { get; set; }
        public bool IsActive { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
        public DateTimeOffset? UpdatedAt { get; set; }
        public Guid? CreatedBy { get; set; }
        public Guid? UpdatedBy { get; set; }
    }
}
