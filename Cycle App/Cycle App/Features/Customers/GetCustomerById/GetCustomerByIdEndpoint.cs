using Cycle_App.Common.Errors;
using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Customers.GetCustomerById;

public class GetCustomerByIdEndpoint : EndpointWithoutRequest<CustomerDetailResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetCustomerByIdEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/customers/{id}");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var customerId = Route<Guid>("id");
        if (customerId == Guid.Empty)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "Invalid customer ID.",
                "id",
                ErrorCodes.InvalidInputFormat,
                "Customer ID must be a valid non-empty GUID.",
                ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                Id,
                CustomerCode,
                Name,
                PhoneNumber,
                Email,
                Address,
                PreferredContactChannel,
                Notes,
                IsActive,
                CreatedAt,
                UpdatedAt
            FROM CustomerProfiles
            WHERE Id = @Id
              AND DeletedAt IS NULL;
            """;

        var customer = await connection.QuerySingleOrDefaultAsync<CustomerDetailResponse>(
            new CommandDefinition(sql, new { Id = customerId }, cancellationToken: ct));

        if (customer is null)
        {
            await this.SendErrorAsync(
                StatusCodes.Status404NotFound,
                ErrorCodes.NotFound,
                "Customer not found.",
                "id",
                ErrorCodes.NotFound,
                "Customer not found.",
                ct);
            return;
        }

        await Send.OkAsync(customer, ct);
    }
}
