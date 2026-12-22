using Cycle_App.Data;
using Cycle_App.Common.Errors;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Services.GetService;

public class GetServiceEndpoint : Endpoint<GetServiceEndpoint.Request, GetServiceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetServiceEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/services/{Id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (req.Id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Valid service ID is required.", "id", ErrorCodes.ValidationError, "Invalid service ID.", ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                Id,
                Name,
                BasePrice AS Cost,
                IsActive,
                CreatedAt,
                UpdatedAt,
                CreatedBy,
                UpdatedBy
            FROM Services
            WHERE Id = @Id;
            """;

        var service = await connection.QuerySingleOrDefaultAsync<Response>(
            new CommandDefinition(sql, new { req.Id }, cancellationToken: ct));

        if (service is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service not found.", "id", ErrorCodes.NotFound, "Service not found.", ct);
            return;
        }

        await Send.OkAsync(service, ct);
    }

    public class Request
    {
        public Guid Id { get; set; }
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public decimal Cost { get; set; }
        public bool IsActive { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
        public DateTimeOffset? UpdatedAt { get; set; }
        public Guid? CreatedBy { get; set; }
        public Guid? UpdatedBy { get; set; }
    }
}
