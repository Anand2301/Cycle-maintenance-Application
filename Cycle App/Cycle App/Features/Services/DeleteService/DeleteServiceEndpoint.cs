using Cycle_App.Data;
using Cycle_App.Common.Errors;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Services.DeleteService;

public class DeleteServiceEndpoint : Endpoint<DeleteServiceEndpoint.Request, DeleteServiceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public DeleteServiceEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Delete("/api/services/{Id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (req.Id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Valid service ID is required.", "id", ErrorCodes.ValidationError, "Invalid service ID.", ct);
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
                IsActive = FALSE,
                UpdatedAt = CASE WHEN IsActive THEN NOW() ELSE UpdatedAt END,
                UpdatedBy = CASE WHEN IsActive THEN @ActorId ELSE UpdatedBy END
            WHERE Id = @Id
            RETURNING Id, IsActive;
            """;

        var result = await connection.QuerySingleOrDefaultAsync<Response>(
            new CommandDefinition(sql, new { req.Id, ActorId = _currentUser.UserId }, cancellationToken: ct));

        if (result is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service not found.", "id", ErrorCodes.NotFound, "Service not found.", ct);
            return;
        }

        await Send.OkAsync(result, ct);
    }

    public class Request
    {
        public Guid Id { get; set; }
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public bool IsActive { get; set; }
    }
}
