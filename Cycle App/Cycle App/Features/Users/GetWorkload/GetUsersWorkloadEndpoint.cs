using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Users.GetWorkload;

public class GetUsersWorkloadEndpoint
    : EndpointWithoutRequest<List<UserWorkloadResponse>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetUsersWorkloadEndpoint(IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/users/workload");
        Roles("Admin", "Manager");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        // Matches GET /api/users staff population (Users WHERE DeletedAt IS NULL),
        // preserving zero-job, pending-activation, and inactive staff while excluding soft-deleted tickets.
        const string sql = """
            SELECT
                u.Id AS UserId,
                COALESCE(COUNT(t.Id) FILTER (WHERE s.IsTerminal = FALSE), 0)::int AS ActiveJobs,
                COALESCE(COUNT(t.Id) FILTER (WHERE s.Name = 'Completed'), 0)::int AS CompletedJobs
            FROM Users u
            LEFT JOIN Tickets t
                ON t.AssigneeId = u.Id
               AND t.DeletedAt IS NULL
            LEFT JOIN Statuses s
                ON s.Id = t.StatusId
            WHERE u.DeletedAt IS NULL
            GROUP BY u.Id
            ORDER BY u.Id ASC;
            """;

        var workload = (await connection.QueryAsync<UserWorkloadResponse>(
            new CommandDefinition(sql, cancellationToken: ct)))
            .ToList();

        await Send.OkAsync(workload, ct);
    }
}

public class UserWorkloadResponse
{
    public Guid UserId { get; set; }
    public int ActiveJobs { get; set; }
    public int CompletedJobs { get; set; }
}
