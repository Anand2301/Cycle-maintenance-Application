using Cycle_App.Data;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Users.GetUser;

public class GetUserEndpoint
    : EndpointWithoutRequest<List<GetUserResponse>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;

    public GetUserEndpoint(
        IDbConnectionFactory dbConnectionFactory)
    {
        _dbConnectionFactory = dbConnectionFactory;
    }

    public override void Configure()
    {
        Get("/api/users");
        Roles("Admin");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string userSql = """
            SELECT
                Id,
                FirstName,
                COALESCE(LastName, '') AS LastName,
                COALESCE(Email, '') AS Email,
                PhoneNumber,
                IsActive,
                (NOT IsActive AND DeletedAt IS NULL AND TokenVersion = 1) AS IsPendingActivation,
                CreatedAt
            FROM Users
            WHERE DeletedAt IS NULL
            ORDER BY CreatedAt DESC;
            """;

        var users = (await connection.QueryAsync<GetUserResponse>(
            new CommandDefinition(userSql, cancellationToken: ct))).ToList();

        const string roleSql = """
            SELECT
                ur.UserId,
                r.Id,
                r.Name
            FROM UserRoles ur
            INNER JOIN Roles r ON ur.RoleId = r.Id
            INNER JOIN Users u ON u.Id = ur.UserId
            WHERE r.IsActive = TRUE
              AND u.DeletedAt IS NULL
            ORDER BY r.Name;
            """;

        var roleLookup = (await connection.QueryAsync<UserRoleMappingResponse>(
            new CommandDefinition(roleSql, cancellationToken: ct)))
            .GroupBy(x => x.UserId)
            .ToDictionary(
                g => g.Key,
                g => g.Select(x => new RoleResponse { Id = x.Id, Name = x.Name }).ToList());

        const string groupSql = """
            SELECT
                ug.UserId,
                g.Id,
                g.Name
            FROM UserGroups ug
            INNER JOIN Groups g ON ug.GroupId = g.Id
            INNER JOIN Users u ON u.Id = ug.UserId
            WHERE g.IsActive = TRUE
              AND u.DeletedAt IS NULL
            ORDER BY g.Name;
            """;

        var groupLookup = (await connection.QueryAsync<UserGroupMappingResponse>(
            new CommandDefinition(groupSql, cancellationToken: ct)))
            .GroupBy(x => x.UserId)
            .ToDictionary(
                g => g.Key,
                g => g.Select(x => new GroupResponse { Id = x.Id, Name = x.Name }).ToList());

        const string serviceCenterSql = """
            SELECT
                usc.UserId,
                sc.Id,
                sc.Code,
                sc.Name,
                usc.IsPrimary
            FROM UserServiceCenters usc
            INNER JOIN ServiceCenters sc ON usc.ServiceCenterId = sc.Id
            INNER JOIN Users u ON u.Id = usc.UserId
            WHERE sc.IsActive = TRUE
              AND u.DeletedAt IS NULL
            ORDER BY usc.IsPrimary DESC, sc.Code;
            """;

        var scLookup = (await connection.QueryAsync<UserServiceCenterMappingResponse>(
            new CommandDefinition(serviceCenterSql, cancellationToken: ct)))
            .GroupBy(x => x.UserId)
            .ToDictionary(
                g => g.Key,
                g => g.Select(x => new ServiceCenterResponse
                {
                    Id = x.Id,
                    Code = x.Code,
                    Name = x.Name,
                    IsPrimary = x.IsPrimary
                }).ToList());

        foreach (var user in users)
        {
            user.Roles = roleLookup.TryGetValue(user.Id, out var userRoles)
                ? userRoles
                : new List<RoleResponse>();

            user.Groups = groupLookup.TryGetValue(user.Id, out var userGroups)
                ? userGroups
                : new List<GroupResponse>();

            user.ServiceCenters = scLookup.TryGetValue(user.Id, out var userCenters)
                ? userCenters
                : new List<ServiceCenterResponse>();
        }

        await Send.OkAsync(users, ct);
    }
}
