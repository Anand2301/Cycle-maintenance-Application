using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Misc.GetParts;

public class GetPartsEndpoint : EndpointWithoutRequest<List<GetPartsEndpoint.Response>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetPartsEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/misc/parts");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT Id, Sku, HsnSacCode, Name, UnitPrice AS SellingPrice, GstRate, PurchaseTaxRate
            FROM Products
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
        public string? Sku { get; set; }
        public string? HsnSacCode { get; set; }
        public string Name { get; set; } = string.Empty;
        public decimal SellingPrice { get; set; }
        public decimal GstRate { get; set; }
        public decimal? PurchaseTaxRate { get; set; }
    }
}
