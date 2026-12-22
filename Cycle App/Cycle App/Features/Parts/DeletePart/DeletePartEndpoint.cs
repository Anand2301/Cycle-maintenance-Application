using Cycle_App.Data;
using Cycle_App.Common.Errors;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Parts.DeletePart;

public class DeletePartEndpoint : Endpoint<DeletePartEndpoint.Request, DeletePartEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public DeletePartEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Delete("/api/parts/{Id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (req.Id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Valid part ID is required.", "id", ErrorCodes.ValidationError, "Invalid part ID.", ct);
            return;
        }

        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            UPDATE Products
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
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Part not found.", "id", ErrorCodes.NotFound, "Part not found.", ct);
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
