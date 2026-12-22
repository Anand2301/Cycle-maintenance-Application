using Cycle_App.Data;
using Cycle_App.Features.Customers.CreateCustomer;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Customers.CreateCustomer;

public class CreateCustomerEndpoint
    : Endpoint<CreateCustomerRequest, CreateCustomerResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public CreateCustomerEndpoint(
        IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Post("/api/customers");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        CreateCustomerRequest req,
        CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        var channel = string.IsNullOrWhiteSpace(req.PreferredContactChannel)
            ? "WhatsApp"
            : req.PreferredContactChannel.Trim();

        const string sql = """
            INSERT INTO CustomerProfiles
            (
                Name,
                PhoneNumber,
                Email,
                Address,
                PreferredContactChannel,
                Notes
            )
            VALUES
            (
                @Name,
                @PhoneNumber,
                @Email,
                @Address,
                @PreferredContactChannel,
                @Notes
            )
            RETURNING
                Id,
                Name,
                PhoneNumber,
                Email,
                Address,
                PreferredContactChannel,
                Notes,
                IsActive,
                CreatedAt;
            """;

        var customer = await connection.QuerySingleAsync<CreateCustomerResponse>(
            new CommandDefinition(
                sql,
                new
                {
                    Name = req.Name.Trim(),
                    PhoneNumber = req.PhoneNumber.Trim(),
                    Email = string.IsNullOrWhiteSpace(req.Email) ? null : req.Email.Trim(),
                    Address = string.IsNullOrWhiteSpace(req.Address) ? null : req.Address.Trim(),
                    PreferredContactChannel = channel,
                    Notes = string.IsNullOrWhiteSpace(req.Notes) ? null : req.Notes.Trim()
                },
                cancellationToken: ct));

        await Send.OkAsync(customer, ct);
    }
}
