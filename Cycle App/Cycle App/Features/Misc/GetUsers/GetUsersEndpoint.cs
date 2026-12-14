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
        Roles("Admin", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        CancellationToken ct)
    {
        using var connection = _dbConnectionFactory.CreateConnection();

        const string sql = """
            SELECT
                Id,
                FirstName,
                LastName,
                CASE WHEN @IsAdmin THEN Email ELSE NULL END AS Email
            FROM Users
            WHERE IsActive = TRUE
            ORDER BY FirstName, LastName;
            """;

        var users = await connection.QueryAsync<Response>(
            sql,
            new { IsAdmin = _currentUser.IsAdmin });

        await Send.OkAsync(
            users.ToList(),
            ct);
    }

    public class Response
    {
        public Guid Id { get; set; }

        public string FirstName { get; set; } = string.Empty;

        public string? LastName { get; set; }

        public string? Email { get; set; }
    }
}