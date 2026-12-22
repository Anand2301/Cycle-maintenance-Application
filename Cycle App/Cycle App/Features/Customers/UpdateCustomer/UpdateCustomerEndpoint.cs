using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Customers.UpdateCustomer;

public class UpdateCustomerRequest
{
    public string Name { get; set; } = string.Empty;
    public string PhoneNumber { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? Address { get; set; }
    public string? PreferredContactChannel { get; set; }
    public string? Notes { get; set; }
}

public class UpdateCustomerValidator : Validator<UpdateCustomerRequest>
{
    public UpdateCustomerValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty()
            .WithMessage("Name is required.")
            .MaximumLength(200)
            .WithMessage("Name cannot exceed 200 characters.");

        RuleFor(x => x.PhoneNumber)
            .NotEmpty()
            .WithMessage("Phone number is required.")
            .MaximumLength(20)
            .WithMessage("Phone number cannot exceed 20 characters.");

        RuleFor(x => x.Email)
            .EmailAddress()
            .MaximumLength(255)
            .When(x => !string.IsNullOrWhiteSpace(x.Email))
            .WithMessage("Please provide a valid email address.");

        RuleFor(x => x.Address)
            .MaximumLength(1000)
            .When(x => !string.IsNullOrWhiteSpace(x.Address))
            .WithMessage("Address cannot exceed 1000 characters.");

        RuleFor(x => x.PreferredContactChannel)
            .Must(ch => CustomerValidationRules.AllowedContactChannels.Contains(ch!))
            .When(x => !string.IsNullOrWhiteSpace(x.PreferredContactChannel))
            .WithMessage("Preferred contact channel must be WhatsApp, SMS, Email, or Phone.");

        RuleFor(x => x.Notes)
            .MaximumLength(2000)
            .When(x => !string.IsNullOrWhiteSpace(x.Notes))
            .WithMessage("Notes cannot exceed 2000 characters.");
    }
}

public class UpdateCustomerEndpoint : Endpoint<UpdateCustomerRequest, CustomerDetailResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public UpdateCustomerEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Put("/api/customers/{id}");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(UpdateCustomerRequest req, CancellationToken ct)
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
        await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

        try
        {
            const string lockSql = """
                SELECT Id, PreferredContactChannel
                FROM CustomerProfiles
                WHERE Id = @Id
                  AND DeletedAt IS NULL
                FOR UPDATE;
                """;

            var existing = await connection.QuerySingleOrDefaultAsync<(Guid Id, string PreferredContactChannel)>(
                new CommandDefinition(lockSql, new { Id = customerId }, transaction: transaction, cancellationToken: ct));

            if (existing.Id == Guid.Empty)
            {
                await transaction.RollbackAsync(ct);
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

            var channel = string.IsNullOrWhiteSpace(req.PreferredContactChannel)
                ? existing.PreferredContactChannel
                : req.PreferredContactChannel.Trim();

            const string updateSql = """
                UPDATE CustomerProfiles
                SET
                    Name = @Name,
                    PhoneNumber = @PhoneNumber,
                    Email = @Email,
                    Address = @Address,
                    PreferredContactChannel = @PreferredContactChannel,
                    Notes = @Notes,
                    UpdatedAt = NOW()
                WHERE Id = @Id
                  AND DeletedAt IS NULL
                RETURNING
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
                    UpdatedAt;
                """;

            var updated = await connection.QuerySingleAsync<CustomerDetailResponse>(
                new CommandDefinition(
                    updateSql,
                    new
                    {
                        Id = customerId,
                        Name = req.Name.Trim(),
                        PhoneNumber = req.PhoneNumber.Trim(),
                        Email = string.IsNullOrWhiteSpace(req.Email) ? null : req.Email.Trim(),
                        Address = string.IsNullOrWhiteSpace(req.Address) ? null : req.Address.Trim(),
                        PreferredContactChannel = channel,
                        Notes = string.IsNullOrWhiteSpace(req.Notes) ? null : req.Notes.Trim()
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            await transaction.CommitAsync(ct);
            await Send.OkAsync(updated, ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }
}
