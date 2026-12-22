using Cycle_App.Data;
using Cycle_App.Common.Errors;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;
using Npgsql;

namespace CycleMaintenance.Features.Services.UpdateService;

public class UpdateServiceEndpoint : Endpoint<UpdateServiceEndpoint.Request, UpdateServiceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public UpdateServiceEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Put("/api/services/{Id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        var routeId = Route<Guid>("Id");
        if (routeId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Valid service ID is required.", "id", ErrorCodes.ValidationError, "Invalid service ID.", ct);
            return;
        }

        if (req.Id.HasValue && req.Id.Value != Guid.Empty && req.Id.Value != routeId)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Body ID does not match route ID.", "id", ErrorCodes.ValidationError, "Mismatched ID.", ct);
            return;
        }

        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            UPDATE Services
            SET
                Name = @Name,
                BasePrice = @Cost,
                IsActive = COALESCE(@IsActive, IsActive),
                UpdatedAt = NOW(),
                UpdatedBy = @ActorId
            WHERE Id = @Id
            RETURNING
                Id,
                Name,
                BasePrice AS Cost,
                IsActive,
                CreatedAt,
                UpdatedAt,
                CreatedBy,
                UpdatedBy;
            """;

        try
        {
            var updated = await connection.QuerySingleOrDefaultAsync<Response>(
                new CommandDefinition(
                    sql,
                    new
                    {
                        Id = routeId,
                        Name = req.Name.Trim(),
                        Cost = req.Cost!.Value,
                        req.IsActive,
                        ActorId = _currentUser.UserId
                    },
                    cancellationToken: ct));

            if (updated is null)
            {
                await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service not found.", "id", ErrorCodes.NotFound, "Service not found.", ct);
                return;
            }

            await Send.OkAsync(updated, ct);
        }
        catch (PostgresException ex) when (ex.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            await this.SendErrorAsync(
                StatusCodes.Status409Conflict,
                ErrorCodes.Conflict,
                "A service with this name already exists.",
                "name",
                ErrorCodes.Conflict,
                "Duplicate service name.",
                ct);
        }
    }

    public class Request
    {
        public Guid? Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public decimal? Cost { get; set; }
        public bool? IsActive { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.Name)
                .NotEmpty().WithMessage("Service name is required.")
                .Must(n => !string.IsNullOrWhiteSpace(n) && n.Trim().Length <= 150)
                .WithMessage("Service name must be between 1 and 150 characters.");

            RuleFor(x => x.Cost).MonetaryAmountRules("Service cost");
        }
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
