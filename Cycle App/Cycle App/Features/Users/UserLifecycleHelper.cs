using Cycle_App.Common.Errors;
using Dapper;
using Npgsql;

namespace CycleMaintenance.Features.Users;

internal sealed record ResolvedRole(Guid Id, string Name);

internal sealed record ResolvedServiceCenter(Guid Id, bool IsPrimary);

internal sealed record UserLifecycleFailure(
    int StatusCode,
    string ErrorCode,
    string Message,
    string Field);

internal static class UserLifecycleHelper
{
    // Fixed advisory lock key to serialize competing Admin role/deactivation checks.
    private const long AdminGuardAdvisoryLockKey = 7303201;

    /// <summary>
    /// Centralized lifecycle predicate distinguishing pending onboarding accounts
    /// (inactive, non-deleted, never activated/deactivated: TokenVersion == 1)
    /// from administratively deactivated accounts (TokenVersion &gt;= 2).
    /// </summary>
    public static bool IsPendingActivation(bool isActive, DateTime? deletedAt, int tokenVersion) =>
        !isActive && !deletedAt.HasValue && tokenVersion == 1;

    public static async Task AcquireAdminMutationLockAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        CancellationToken ct)
    {
        await connection.ExecuteAsync(
            new CommandDefinition(
                "SELECT pg_advisory_xact_lock(@LockKey);",
                new { LockKey = AdminGuardAdvisoryLockKey },
                transaction: transaction,
                cancellationToken: ct));
    }

    public static async Task<(IReadOnlyList<ResolvedRole>? Roles, UserLifecycleFailure? Failure)> ValidateRolesAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        IReadOnlyCollection<Guid> roleIds,
        CancellationToken ct)
    {
        var distinctIds = roleIds.Where(id => id != Guid.Empty).Distinct().ToArray();
        if (distinctIds.Length == 0)
        {
            return (null, new UserLifecycleFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                "At least one active role must be assigned.",
                "roleIds"));
        }

        const string sql = """
            SELECT Id, Name
            FROM Roles
            WHERE Id = ANY(@Ids)
              AND IsActive = TRUE;
            """;

        var resolved = (await connection.QueryAsync<ResolvedRole>(
            new CommandDefinition(sql, new { Ids = distinctIds }, transaction: transaction, cancellationToken: ct)))
            .ToList();

        if (resolved.Count != distinctIds.Length)
        {
            return (null, new UserLifecycleFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidReference,
                "One or more selected roles do not exist or are inactive.",
                "roleIds"));
        }

        if (resolved.Any(r => string.Equals(r.Name, "Customer", StringComparison.OrdinalIgnoreCase)))
        {
            return (null, new UserLifecycleFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                "Customer role cannot be assigned through staff user management.",
                "roleIds"));
        }

        return (resolved, null);
    }

    public static async Task<(IReadOnlyList<Guid>? GroupIds, UserLifecycleFailure? Failure)> ValidateGroupsAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        IReadOnlyCollection<Guid> groupIds,
        CancellationToken ct)
    {
        var distinctIds = groupIds.Where(id => id != Guid.Empty).Distinct().ToArray();
        if (distinctIds.Length == 0)
        {
            return (Array.Empty<Guid>(), null);
        }

        const string sql = """
            SELECT Id
            FROM Groups
            WHERE Id = ANY(@Ids)
              AND IsActive = TRUE;
            """;

        var resolved = (await connection.QueryAsync<Guid>(
            new CommandDefinition(sql, new { Ids = distinctIds }, transaction: transaction, cancellationToken: ct)))
            .ToList();

        if (resolved.Count != distinctIds.Length)
        {
            return (null, new UserLifecycleFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidReference,
                "One or more selected groups do not exist or are inactive.",
                "groupIds"));
        }

        return (distinctIds, null);
    }

    public static async Task<(IReadOnlyList<ResolvedServiceCenter>? ServiceCenters, UserLifecycleFailure? Failure)> ResolveServiceCentersAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        IReadOnlyCollection<Guid>? serviceCenterIds,
        Guid? primaryServiceCenterId,
        bool defaultToMainIfNull,
        CancellationToken ct)
    {
        if (serviceCenterIds is null)
        {
            if (!defaultToMainIfNull)
            {
                return (null, null);
            }

            const string mainSql = """
                SELECT Id
                FROM ServiceCenters
                WHERE Code = 'MAIN'
                  AND IsActive = TRUE;
                """;

            var mainId = await connection.QuerySingleOrDefaultAsync<Guid?>(
                new CommandDefinition(mainSql, transaction: transaction, cancellationToken: ct));

            if (!mainId.HasValue || mainId.Value == Guid.Empty)
            {
                return (null, new UserLifecycleFailure(
                    StatusCodes.Status500InternalServerError,
                    ErrorCodes.ConfigurationError,
                    "Default service centre 'MAIN' is missing or inactive.",
                    "serviceCenterIds"));
            }

            return (new[] { new ResolvedServiceCenter(mainId.Value, true) }, null);
        }

        var distinctIds = serviceCenterIds.Where(id => id != Guid.Empty).Distinct().ToArray();
        if (distinctIds.Length == 0)
        {
            return (null, new UserLifecycleFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                "At least one active service centre must be assigned.",
                "serviceCenterIds"));
        }

        const string validateSql = """
            SELECT Id
            FROM ServiceCenters
            WHERE Id = ANY(@Ids)
              AND IsActive = TRUE;
            """;

        var resolved = (await connection.QueryAsync<Guid>(
            new CommandDefinition(validateSql, new { Ids = distinctIds }, transaction: transaction, cancellationToken: ct)))
            .ToList();

        if (resolved.Count != distinctIds.Length)
        {
            return (null, new UserLifecycleFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidReference,
                "One or more selected service centres do not exist or are inactive.",
                "serviceCenterIds"));
        }

        var effectivePrimary = primaryServiceCenterId ?? distinctIds[0];
        if (!distinctIds.Contains(effectivePrimary))
        {
            return (null, new UserLifecycleFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                "Primary service centre must be included in assigned service centres.",
                "primaryServiceCenterId"));
        }

        var list = distinctIds
            .Select(id => new ResolvedServiceCenter(id, id == effectivePrimary))
            .ToList();

        return (list, null);
    }

    public static async Task<UserLifecycleFailure?> EnsureEligibilityMutationAllowedAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        Guid actorUserId,
        Guid targetUserId,
        bool targetCurrentlyActive,
        IReadOnlyCollection<string> currentRoleNames,
        IReadOnlyCollection<string> newRoleNames,
        bool newIsActive,
        bool isSoftDelete,
        IReadOnlyCollection<Guid> removedServiceCenterIds,
        CancellationToken ct)
    {
        var wasAdmin = currentRoleNames.Any(r => string.Equals(r, "Admin", StringComparison.OrdinalIgnoreCase));
        var willBeAdmin = newIsActive && !isSoftDelete &&
                          newRoleNames.Any(r => string.Equals(r, "Admin", StringComparison.OrdinalIgnoreCase));

        var wasTech = currentRoleNames.Any(r =>
            string.Equals(r, "Employee", StringComparison.OrdinalIgnoreCase) ||
            string.Equals(r, "Technician", StringComparison.OrdinalIgnoreCase));
        var willBeTech = newIsActive && !isSoftDelete &&
                         newRoleNames.Any(r =>
                             string.Equals(r, "Employee", StringComparison.OrdinalIgnoreCase) ||
                             string.Equals(r, "Technician", StringComparison.OrdinalIgnoreCase));

        if (targetUserId == actorUserId && ((!newIsActive || isSoftDelete) || (wasAdmin && !willBeAdmin)))
        {
            return new UserLifecycleFailure(
                StatusCodes.Status409Conflict,
                ErrorCodes.Conflict,
                "You cannot deactivate your own account or remove your own Admin role.",
                "id");
        }

        if (targetCurrentlyActive && wasAdmin && !willBeAdmin)
        {
            await AcquireAdminMutationLockAsync(connection, transaction, ct);

            const string remainingAdminsSql = """
                SELECT COUNT(*)
                FROM Users u
                INNER JOIN UserRoles ur ON ur.UserId = u.Id
                INNER JOIN Roles r ON r.Id = ur.RoleId
                WHERE u.Id <> @TargetUserId
                  AND u.IsActive = TRUE
                  AND u.DeletedAt IS NULL
                  AND r.IsActive = TRUE
                  AND r.Name = 'Admin';
                """;

            var remainingAdmins = await connection.QuerySingleAsync<int>(
                new CommandDefinition(
                    remainingAdminsSql,
                    new { TargetUserId = targetUserId },
                    transaction: transaction,
                    cancellationToken: ct));

            if (remainingAdmins <= 0)
            {
                return new UserLifecycleFailure(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "The application must retain at least one active Admin user.",
                    "roleIds");
            }
        }

        if ((!newIsActive || isSoftDelete) || (wasTech && !willBeTech))
        {
            const string openTicketsSql = """
                SELECT t.Id
                FROM Tickets t
                INNER JOIN Statuses s ON s.Id = t.StatusId
                WHERE t.DeletedAt IS NULL
                  AND s.Name NOT IN ('Completed', 'Delivered', 'Cancelled')
                  AND (
                      t.AssigneeId = @TargetUserId
                      OR EXISTS (
                          SELECT 1
                          FROM TicketAssignments ta
                          WHERE ta.TicketId = t.Id
                            AND ta.UserId = @TargetUserId
                            AND ta.Status = 'Active'
                      )
                  )
                FOR UPDATE OF t;
                """;

            var openTickets = (await connection.QueryAsync<Guid>(
                new CommandDefinition(
                    openTicketsSql,
                    new { TargetUserId = targetUserId },
                    transaction: transaction,
                    cancellationToken: ct)))
                .ToList();

            if (openTickets.Count > 0)
            {
                return new UserLifecycleFailure(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "User is assigned to open service tickets. Reassign open tickets before deactivating or removing technician eligibility.",
                    "id");
            }
        }
        else if (removedServiceCenterIds.Count > 0)
        {
            var removedArray = removedServiceCenterIds.ToArray();
            const string centerOpenTicketsSql = """
                SELECT t.Id
                FROM Tickets t
                INNER JOIN Statuses s ON s.Id = t.StatusId
                WHERE t.DeletedAt IS NULL
                  AND s.Name NOT IN ('Completed', 'Delivered', 'Cancelled')
                  AND t.ServiceCenterId = ANY(@RemovedServiceCenterIds)
                  AND (
                      t.AssigneeId = @TargetUserId
                      OR EXISTS (
                          SELECT 1
                          FROM TicketAssignments ta
                          WHERE ta.TicketId = t.Id
                            AND ta.UserId = @TargetUserId
                            AND ta.Status = 'Active'
                      )
                  )
                FOR UPDATE OF t;
                """;

            var openCenterTickets = (await connection.QueryAsync<Guid>(
                new CommandDefinition(
                    centerOpenTicketsSql,
                    new { TargetUserId = targetUserId, RemovedServiceCenterIds = removedArray },
                    transaction: transaction,
                    cancellationToken: ct)))
                .ToList();

            if (openCenterTickets.Count > 0)
            {
                return new UserLifecycleFailure(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "User is assigned to open service tickets at a service centre being removed. Reassign open tickets first.",
                    "serviceCenterIds");
            }
        }

        return null;
    }

    public static async Task SoftDeactivateUserAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        Guid userId,
        CancellationToken ct)
    {
        const string deactivateSql = """
            UPDATE Users
            SET
                IsActive = FALSE,
                DeletedAt = NOW(),
                TokenVersion = TokenVersion + 1,
                UpdatedAt = NOW()
            WHERE Id = @UserId
              AND DeletedAt IS NULL;
            """;

        await connection.ExecuteAsync(
            new CommandDefinition(
                deactivateSql,
                new { UserId = userId },
                transaction: transaction,
                cancellationToken: ct));

        const string revokeTokensSql = """
            UPDATE UserTokens
            SET UsedAt = NOW()
            WHERE UserId = @UserId
              AND UsedAt IS NULL;
            """;

        await connection.ExecuteAsync(
            new CommandDefinition(
                revokeTokensSql,
                new { UserId = userId },
                transaction: transaction,
                cancellationToken: ct));
    }
}
