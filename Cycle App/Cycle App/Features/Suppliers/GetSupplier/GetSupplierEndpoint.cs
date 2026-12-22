using Cycle_App.Common.Errors;
using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Suppliers.GetSupplier;

public class GetSupplierEndpoint : EndpointWithoutRequest<GetSupplierEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetSupplierEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/suppliers/{id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid supplier ID.", "id", ErrorCodes.InvalidInputFormat, "Supplier ID must be a valid GUID.", ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT Id, Name, Phone, Address, IsActive, CreatedAt, UpdatedAt, CreatedBy, UpdatedBy
            FROM public.Suppliers
            WHERE Id = @Id;
            """;

        var item = await connection.QuerySingleOrDefaultAsync<Response>(
            new CommandDefinition(sql, new { Id = id }, cancellationToken: ct));

        if (item is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Supplier not found.", ct: ct);
            return;
        }

        await Send.OkAsync(item, ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public string Phone { get; set; } = string.Empty;
        public string? Address { get; set; }
        public bool IsActive { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
        public DateTimeOffset? UpdatedAt { get; set; }
        public Guid? CreatedBy { get; set; }
        public Guid? UpdatedBy { get; set; }
    }
}
