using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Users.UpdateUser;

public class UpdateUserEndpoint
    : Endpoint<UpdateUserRequest, UpdateUserResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public UpdateUserEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Put("/api/users/{id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(
        UpdateUserRequest req,
        CancellationToken ct)
    {
        var userId = Route<Guid>("id");
        if (userId == Guid.Empty)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "Invalid user ID.",
                "id",
                ErrorCodes.InvalidInputFormat,
                "User ID must be a valid non-empty GUID.",
                ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionWithActorAsync(
            _currentUser.UserId,
            ct);

        try
        {
            const string lockUserSql = """
                SELECT Id, IsActive, TokenVersion
                FROM Users
                WHERE Id = @Id
                  AND DeletedAt IS NULL
                FOR UPDATE;
                """;

            var existingUser = await connection.QuerySingleOrDefaultAsync<LockedUserRow>(
                new CommandDefinition(lockUserSql, new { Id = userId }, transaction: transaction, cancellationToken: ct));

            if (existingUser is null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.UserNotFound,
                    "User not found.",
                    "id",
                    ErrorCodes.UserNotFound,
                    "User not found.",
                    ct);
                return;
            }

            if (UserLifecycleHelper.IsPendingActivation(existingUser.IsActive, null, existingUser.TokenVersion) && req.IsActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "Pending activation accounts cannot be activated directly. Complete onboarding via the activation link or resend activation.",
                    "isActive",
                    ErrorCodes.Conflict,
                    "Pending activation accounts cannot be activated directly.",
                    ct);
                return;
            }

            const string currentRolesSql = """
                SELECT r.Name
                FROM UserRoles ur
                INNER JOIN Roles r ON r.Id = ur.RoleId
                WHERE ur.UserId = @UserId
                  AND r.IsActive = TRUE;
                """;

            var currentRoleNames = (await connection.QueryAsync<string>(
                new CommandDefinition(currentRolesSql, new { UserId = userId }, transaction: transaction, cancellationToken: ct)))
                .ToList();

            const string currentScSql = """
                SELECT ServiceCenterId
                FROM UserServiceCenters
                WHERE UserId = @UserId;
                """;

            var currentServiceCenterIds = (await connection.QueryAsync<Guid>(
                new CommandDefinition(currentScSql, new { UserId = userId }, transaction: transaction, cancellationToken: ct)))
                .ToList();

            IReadOnlyList<ResolvedRole>? resolvedRoles = null;
            if (req.RoleIds is not null)
            {
                var (roles, roleFailure) = await UserLifecycleHelper.ValidateRolesAsync(
                    connection,
                    transaction,
                    req.RoleIds,
                    ct);
                if (roleFailure is not null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        roleFailure.StatusCode,
                        roleFailure.ErrorCode,
                        roleFailure.Message,
                        roleFailure.Field,
                        roleFailure.ErrorCode,
                        roleFailure.Message,
                        ct);
                    return;
                }

                resolvedRoles = roles;
            }

            IReadOnlyList<Guid>? resolvedGroupIds = null;
            if (req.GroupIds is not null)
            {
                var (groupIds, groupFailure) = await UserLifecycleHelper.ValidateGroupsAsync(
                    connection,
                    transaction,
                    req.GroupIds,
                    ct);
                if (groupFailure is not null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        groupFailure.StatusCode,
                        groupFailure.ErrorCode,
                        groupFailure.Message,
                        groupFailure.Field,
                        groupFailure.ErrorCode,
                        groupFailure.Message,
                        ct);
                    return;
                }

                resolvedGroupIds = groupIds;
            }

            IReadOnlyList<ResolvedServiceCenter>? resolvedServiceCenters = null;
            if (req.ServiceCenterIds is not null)
            {
                var (scs, scFailure) = await UserLifecycleHelper.ResolveServiceCentersAsync(
                    connection,
                    transaction,
                    req.ServiceCenterIds,
                    req.PrimaryServiceCenterId,
                    defaultToMainIfNull: false,
                    ct);
                if (scFailure is not null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        scFailure.StatusCode,
                        scFailure.ErrorCode,
                        scFailure.Message,
                        scFailure.Field,
                        scFailure.ErrorCode,
                        scFailure.Message,
                        ct);
                    return;
                }

                resolvedServiceCenters = scs;
            }

            var newRoleNames = resolvedRoles is not null
                ? resolvedRoles.Select(r => r.Name).ToList()
                : currentRoleNames;

            var removedServiceCenterIds = resolvedServiceCenters is not null
                ? currentServiceCenterIds
                    .Except(resolvedServiceCenters.Select(sc => sc.Id))
                    .ToList()
                : new List<Guid>();

            var guardFailure = await UserLifecycleHelper.EnsureEligibilityMutationAllowedAsync(
                connection,
                transaction,
                _currentUser.UserId,
                userId,
                existingUser.IsActive,
                currentRoleNames,
                newRoleNames,
                req.IsActive,
                isSoftDelete: false,
                removedServiceCenterIds,
                ct);

            if (guardFailure is not null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    guardFailure.StatusCode,
                    guardFailure.ErrorCode,
                    guardFailure.Message,
                    guardFailure.Field,
                    guardFailure.ErrorCode,
                    guardFailure.Message,
                    ct);
                return;
            }

            var rolesChanged = resolvedRoles is not null &&
                !new HashSet<string>(currentRoleNames, StringComparer.OrdinalIgnoreCase)
                    .SetEquals(newRoleNames);
            var activeStatusChanged = existingUser.IsActive != req.IsActive;

            // Only increment TokenVersion on active-status transitions or role changes for active users;
            // pending/inactive users cannot hold valid JWTs, so permitted edits keep their lifecycle state intact.
            var incrementTokenVersion = activeStatusChanged || (existingUser.IsActive && rolesChanged);

            const string updateUserSql = """
                UPDATE Users
                SET
                    FirstName = @FirstName,
                    LastName = @LastName,
                    Email = @Email,
                    PhoneNumber = @PhoneNumber,
                    IsActive = @IsActive,
                    TokenVersion = TokenVersion + CASE WHEN @IncrementTokenVersion THEN 1 ELSE 0 END,
                    UpdatedAt = NOW()
                WHERE Id = @Id
                  AND DeletedAt IS NULL
                RETURNING
                    Id,
                    FirstName,
                    COALESCE(LastName, '') AS LastName,
                    COALESCE(Email, '') AS Email,
                    PhoneNumber,
                    IsActive,
                    CreatedAt;
                """;

            var user = await connection.QuerySingleAsync<UpdateUserResponse>(
                new CommandDefinition(
                    updateUserSql,
                    new
                    {
                        Id = userId,
                        req.FirstName,
                        req.LastName,
                        req.Email,
                        req.PhoneNumber,
                        req.IsActive,
                        IncrementTokenVersion = incrementTokenVersion
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            if (activeStatusChanged && !req.IsActive)
            {
                // Reversible deactivation from Active: revoke unused tokens; preserve relationships unless explicitly edited.
                await connection.ExecuteAsync(
                    new CommandDefinition(
                        "UPDATE UserTokens SET UsedAt = NOW() WHERE UserId = @UserId AND UsedAt IS NULL;",
                        new { UserId = userId },
                        transaction: transaction,
                        cancellationToken: ct));
            }

            if (resolvedRoles is not null)
            {
                await connection.ExecuteAsync(
                    new CommandDefinition(
                        "DELETE FROM UserRoles WHERE UserId = @UserId;",
                        new { UserId = userId },
                        transaction: transaction,
                        cancellationToken: ct));

                const string insertRoleSql = """
                    INSERT INTO UserRoles (Id, UserId, RoleId, CreatedAt)
                    VALUES (gen_random_uuid(), @UserId, @RoleId, NOW());
                    """;

                foreach (var role in resolvedRoles)
                {
                    await connection.ExecuteAsync(
                        new CommandDefinition(
                            insertRoleSql,
                            new { UserId = userId, RoleId = role.Id },
                            transaction: transaction,
                            cancellationToken: ct));
                }
            }

            if (resolvedGroupIds is not null)
            {
                await connection.ExecuteAsync(
                    new CommandDefinition(
                        "DELETE FROM UserGroups WHERE UserId = @UserId;",
                        new { UserId = userId },
                        transaction: transaction,
                        cancellationToken: ct));

                const string insertGroupSql = """
                    INSERT INTO UserGroups (Id, UserId, GroupId, CreatedAt)
                    VALUES (gen_random_uuid(), @UserId, @GroupId, NOW());
                    """;

                foreach (var groupId in resolvedGroupIds)
                {
                    await connection.ExecuteAsync(
                        new CommandDefinition(
                            insertGroupSql,
                            new { UserId = userId, GroupId = groupId },
                            transaction: transaction,
                            cancellationToken: ct));
                }
            }

            if (resolvedServiceCenters is not null)
            {
                await connection.ExecuteAsync(
                    new CommandDefinition(
                        "DELETE FROM UserServiceCenters WHERE UserId = @UserId;",
                        new { UserId = userId },
                        transaction: transaction,
                        cancellationToken: ct));

                const string insertScSql = """
                    INSERT INTO UserServiceCenters (Id, UserId, ServiceCenterId, IsPrimary, AssignedAt)
                    VALUES (gen_random_uuid(), @UserId, @ServiceCenterId, @IsPrimary, NOW());
                    """;

                foreach (var sc in resolvedServiceCenters)
                {
                    await connection.ExecuteAsync(
                        new CommandDefinition(
                            insertScSql,
                            new { UserId = userId, ServiceCenterId = sc.Id, sc.IsPrimary },
                            transaction: transaction,
                            cancellationToken: ct));
                }
            }

            await transaction.CommitAsync(ct);

            await Send.OkAsync(user, ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }

    private sealed class LockedUserRow
    {
        public Guid Id { get; set; }
        public bool IsActive { get; set; }
        public int TokenVersion { get; set; }
    }
}
