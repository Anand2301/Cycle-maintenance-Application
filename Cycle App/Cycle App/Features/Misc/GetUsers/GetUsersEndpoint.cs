using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Misc.GetUsers;

public class GetUsersEndpoint
    : EndpointWithoutRequest<List<GetUsersEndpoint.Response>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetUsersEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/misc/users");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        // Canonical technician eligibility: active, non-deleted staff with Employee or Technician
        // active role and at least one active service centre membership.
        const string sql = """
            SELECT DISTINCT
                u.Id,
                u.FirstName,
                u.LastName,
                CASE WHEN @IsAdmin THEN u.Email ELSE NULL END AS Email
            FROM Users u
            INNER JOIN UserRoles ur ON ur.UserId = u.Id
            INNER JOIN Roles r ON r.Id = ur.RoleId
            INNER JOIN UserServiceCenters usc ON usc.UserId = u.Id
            INNER JOIN ServiceCenters sc ON sc.Id = usc.ServiceCenterId
            WHERE u.IsActive = TRUE
              AND u.DeletedAt IS NULL
              AND r.IsActive = TRUE
              AND r.Name IN ('Employee', 'Technician')
              AND sc.IsActive = TRUE
            ORDER BY u.FirstName, u.LastName;
            """;

        var users = await connection.QueryAsync<Response>(
            new CommandDefinition(
                sql,
                new { IsAdmin = _currentUser.IsAdmin || _currentUser.IsManager },
                cancellationToken: ct));

        await Send.OkAsync(
            users.ToList(),
            ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }

        public string FirstName { get; set; } = string.Empty;

        public string? LastName { get; set; }

        public string? Email { get; set; }
    }
}
