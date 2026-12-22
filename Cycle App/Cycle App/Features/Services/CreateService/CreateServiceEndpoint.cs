using Cycle_App.Data;
using Cycle_App.Common.Errors;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;
using Npgsql;

namespace CycleMaintenance.Features.Services.CreateService;

public class CreateServiceEndpoint : Endpoint<CreateServiceEndpoint.Request, CreateServiceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public CreateServiceEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Post("/api/services");
        Roles("Admin", "Manager");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            INSERT INTO Services (Name, BasePrice, IsActive, CreatedBy)
            VALUES (@Name, @Cost, TRUE, @ActorId)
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
            var created = await connection.QuerySingleAsync<Response>(
                new CommandDefinition(
                    sql,
                    new
                    {
                        Name = req.Name.Trim(),
                        Cost = req.Cost!.Value,
                        ActorId = _currentUser.UserId
                    },
                    cancellationToken: ct));

            if (_currentUser.IsManager && !_currentUser.IsAdmin)
            {
                await connection.ExecuteAsync(new CommandDefinition("""
                    INSERT INTO public.NotificationLogs (UserId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status)
                    VALUES (@UserId, 'admin-audit', 'Email', 'ManagerAction', @Subject, @BodyPreview, 'Queued');
                    """, new
                {
                    UserId = _currentUser.UserId,
                    Subject = $"Manager added service: {created.Name}",
                    BodyPreview = $"Manager {_currentUser.Email ?? _currentUser.UserId.ToString()} created service {created.Name} (rate {created.Cost:0.00})."
                }, cancellationToken: ct));
            }

            await Send.ResponseAsync(created, StatusCodes.Status201Created, ct);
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
        public string Name { get; set; } = string.Empty;
        public decimal? Cost { get; set; }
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
