using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Suppliers.DeleteSupplier;

public class DeleteSupplierEndpoint : EndpointWithoutRequest<DeleteSupplierEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public DeleteSupplierEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Delete("/api/suppliers/{id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(CancellationToken ct)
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
            SET IsActive = FALSE,
                UpdatedAt = NOW(),
                UpdatedBy = @ActorId
            WHERE Id = @Id
            RETURNING Id, IsActive, UpdatedAt;
            """;

        var updated = await connection.QuerySingleOrDefaultAsync<Response>(
            new CommandDefinition(sql, new { Id = id, ActorId = _currentUser.UserId }, cancellationToken: ct));

        if (updated is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Supplier not found.", ct: ct);
            return;
        }

        await Send.OkAsync(updated, ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public bool IsActive { get; set; }
        public DateTimeOffset? UpdatedAt { get; set; }
    }
}
