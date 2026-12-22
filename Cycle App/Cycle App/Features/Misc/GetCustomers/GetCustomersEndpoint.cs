using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Misc.GetCustomers;

public class GetCustomersEndpoint
    : Endpoint<GetCustomersEndpoint.Request, List<GetCustomersEndpoint.Response>>
{
    private const int DefaultTypeaheadLimit = 50;
    private const int MaxTypeaheadLimit = 100;

    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetCustomersEndpoint(
        IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/misc/customers");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        Request req,
        CancellationToken ct)
    {
        var hasSearchParam = HttpContext.Request.Query.ContainsKey("search");
        var isBoundedMode = hasSearchParam || req.Limit.HasValue;

        if (isBoundedMode && req.Limit.HasValue && (req.Limit.Value < 1 || req.Limit.Value > MaxTypeaheadLimit))
        {
            AddError(r => r.Limit, $"Limit must be between 1 and {MaxTypeaheadLimit}.");
            ThrowIfAnyErrors();
        }

        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{req.Search.Trim()}%";

        var limit = isBoundedMode ? (req.Limit ?? DefaultTypeaheadLimit) : (int?)null;

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                Id,
                Name,
                PhoneNumber,
                Email,
                Address
            FROM CustomerProfiles
            WHERE IsActive = TRUE
              AND DeletedAt IS NULL
              AND (
                  @Search IS NULL
                  OR Name ILIKE @Search
                  OR PhoneNumber ILIKE @Search
                  OR COALESCE(Email, '') ILIKE @Search
                  OR COALESCE(CustomerCode, '') ILIKE @Search
              )
            ORDER BY Name ASC, Id ASC
            LIMIT @Limit;
            """;

        var customers = await connection.QueryAsync<Response>(
            new CommandDefinition(
                sql,
                new { Search = searchPattern, Limit = limit },
                cancellationToken: ct));

        await Send.OkAsync(
            customers.ToList(),
            ct);
    }

    public class Request
    {
        public string? Search { get; set; }
        public int? Limit { get; set; }
    }

    public new class Response
    {
        public Guid Id { get; set; }

        public string Name { get; set; } = string.Empty;

        public string PhoneNumber { get; set; } = string.Empty;

        public string? Email { get; set; }

        public string? Address { get; set; }
    }
}
