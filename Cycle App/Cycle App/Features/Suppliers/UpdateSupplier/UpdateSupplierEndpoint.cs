using System.Text.RegularExpressions;
using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;
using Npgsql;

namespace CycleMaintenance.Features.Suppliers.UpdateSupplier;

public class UpdateSupplierEndpoint : Endpoint<UpdateSupplierEndpoint.Request, UpdateSupplierEndpoint.Response>
{
    private static readonly Regex PhonePattern = new(@"^[0-9+\-\s()]{7,20}$", RegexOptions.Compiled);

    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public UpdateSupplierEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Put("/api/suppliers/{id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid supplier ID.", "id", ErrorCodes.InvalidInputFormat, "Supplier ID must be a valid GUID.", ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            UPDATE public.Suppliers
            SET Name = @Name,
                Phone = @Phone,
                Address = @Address,
                IsActive = COALESCE(@IsActive, IsActive),
                UpdatedAt = NOW(),
                UpdatedBy = @ActorId
            WHERE Id = @Id
            RETURNING Id, Name, Phone, Address, IsActive, CreatedAt, UpdatedAt, CreatedBy, UpdatedBy;
            """;

        try
        {
            var updated = await connection.QuerySingleOrDefaultAsync<Response>(
                new CommandDefinition(
                    sql,
                    new
                    {
                        Id = id,
                        Name = req.Name.Trim(),
                        Phone = req.Phone.Trim(),
                        Address = string.IsNullOrWhiteSpace(req.Address) ? null : req.Address.Trim(),
                        req.IsActive,
                        ActorId = _currentUser.UserId
                    },
                    cancellationToken: ct));

            if (updated is null)
            {
                await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Supplier not found.", ct: ct);
                return;
            }

            await Send.OkAsync(updated, ct);
        }
        catch (PostgresException ex) when (ex.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            await this.SendErrorAsync(
                StatusCodes.Status409Conflict,
                ErrorCodes.Conflict,
                "A supplier with this name already exists.",
                "name",
                ErrorCodes.Conflict,
                "Duplicate supplier name.",
                ct);
        }
    }

    public class Request
    {
        public string Name { get; set; } = string.Empty;
        public string Phone { get; set; } = string.Empty;
        public string? Address { get; set; }
        public bool? IsActive { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.Name)
                .NotEmpty().WithMessage("Supplier name is required.")
                .Must(n => !string.IsNullOrWhiteSpace(n) && n.Trim().Length <= 150)
                .WithMessage("Supplier name must be between 1 and 150 characters.");

            RuleFor(x => x.Phone)
                .NotEmpty().WithMessage("Supplier phone is required.")
                .Must(p => !string.IsNullOrWhiteSpace(p) && PhonePattern.IsMatch(p.Trim()))
                .WithMessage("Supplier phone must be 7-20 valid phone characters.");

            RuleFor(x => x.Address)
                .MaximumLength(1000).WithMessage("Supplier address cannot exceed 1000 characters.")
                .When(x => !string.IsNullOrWhiteSpace(x.Address));
        }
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
