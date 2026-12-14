using Cycle_App.Common.Errors;
using Dapper;
using Npgsql;

namespace Cycle_App.Features.Tickets;

internal sealed record TicketFailure(
    int StatusCode,
    string ErrorCode,
    string Message,
    string Field = "ticket");

internal sealed record StatusRow(Guid Id, string Name, bool IsActive);

internal static class TicketLifecycleHelper
{
    public static readonly HashSet<string> TerminalStatuses = new(StringComparer.OrdinalIgnoreCase)
    {
        "Completed",
        "Delivered",
        "Cancelled"
    };

    private static readonly Dictionary<string, HashSet<string>> AllowedTransitions =
        new(StringComparer.OrdinalIgnoreCase)
        {
            ["New"] = new(StringComparer.OrdinalIgnoreCase) { "Assigned" },
            ["Assigned"] = new(StringComparer.OrdinalIgnoreCase) { "In Progress" },
            ["In Progress"] = new(StringComparer.OrdinalIgnoreCase) { "On Hold", "Quality Check" },
            ["On Hold"] = new(StringComparer.OrdinalIgnoreCase) { "In Progress" },
            ["Quality Check"] = new(StringComparer.OrdinalIgnoreCase) { "In Progress", "Ready for Collection" },
            ["Ready for Collection"] = new(StringComparer.OrdinalIgnoreCase) { "Quality Check" }
        };

    public static async Task<(Guid ServiceCenterId, TicketFailure? Failure)> ResolveServiceCenterAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        Guid? requestedServiceCenterId,
        CancellationToken ct)
    {
        if (!requestedServiceCenterId.HasValue || requestedServiceCenterId.Value == Guid.Empty)
        {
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
                return (Guid.Empty, new TicketFailure(
                    StatusCodes.Status500InternalServerError,
                    ErrorCodes.ConfigurationError,
                    "Default service centre 'MAIN' is missing or inactive.",
                    "serviceCenterId"));
            }

            return (mainId.Value, null);
        }

        const string scSql = """
            SELECT Id, IsActive
            FROM ServiceCenters
            WHERE Id = @Id;
            """;

        var row = await connection.QuerySingleOrDefaultAsync<(Guid Id, bool IsActive)?>(
            new CommandDefinition(
                scSql,
                new { Id = requestedServiceCenterId.Value },
                transaction: transaction,
                cancellationToken: ct));

        if (!row.HasValue)
        {
            return (Guid.Empty, new TicketFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidReference,
                "Selected service centre does not exist.",
                "serviceCenterId"));
        }

        if (!row.Value.IsActive)
        {
            return (Guid.Empty, new TicketFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidReference,
                "Selected service centre is inactive.",
                "serviceCenterId"));
        }

        return (row.Value.Id, null);
    }

    public static async Task<TicketFailure?> ValidatePriorityAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        Guid priorityId,
        CancellationToken ct)
    {
        const string sql = """
            SELECT EXISTS (
                SELECT 1
                FROM Priorities
                WHERE Id = @Id
                  AND IsActive = TRUE
            );
            """;

        var exists = await connection.QuerySingleAsync<bool>(
            new CommandDefinition(sql, new { Id = priorityId }, transaction: transaction, cancellationToken: ct));

        return exists
            ? null
            : new TicketFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidReference,
                "Selected priority is invalid or inactive.",
                "priorityId");
    }

    public static async Task<(StatusRow? Status, TicketFailure? Failure)> ResolveStatusByIdAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        Guid statusId,
        CancellationToken ct)
    {
        const string sql = """
            SELECT Id, Name, IsActive
            FROM Statuses
            WHERE Id = @Id;
            """;

        var row = await connection.QuerySingleOrDefaultAsync<StatusRow>(
            new CommandDefinition(sql, new { Id = statusId }, transaction: transaction, cancellationToken: ct));

        if (row is null || !row.IsActive)
        {
            return (null, new TicketFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidReference,
                "Selected status is invalid or inactive.",
                "statusId"));
        }

        return (row, null);
    }

    public static async Task<(StatusRow? Status, TicketFailure? Failure)> ResolveStatusByNameAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        string name,
        CancellationToken ct)
    {
        const string sql = """
            SELECT Id, Name, IsActive
            FROM Statuses
            WHERE Name = @Name
              AND IsActive = TRUE;
            """;

        var row = await connection.QuerySingleOrDefaultAsync<StatusRow>(
            new CommandDefinition(sql, new { Name = name }, transaction: transaction, cancellationToken: ct));

        if (row is null)
        {
            return (null, new TicketFailure(
                StatusCodes.Status500InternalServerError,
                ErrorCodes.ConfigurationError,
                $"Canonical status '{name}' is missing or inactive.",
                "statusId"));
        }

        return (row, null);
    }

    /// <summary>
    /// Acquires FOR SHARE locks on the given user IDs in deterministic ascending Guid order
    /// to prevent deadlocks and coordinate with Phase 03.2 user deactivation / role / centre mutations.
    /// </summary>
    public static async Task LockUsersForShareAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        IEnumerable<Guid> userIds,
        CancellationToken ct)
    {
        var ordered = userIds
            .Where(id => id != Guid.Empty)
            .Distinct()
            .OrderBy(id => id)
            .ToArray();

        if (ordered.Length == 0)
        {
            return;
        }

        const string sql = """
            SELECT Id
            FROM Users
            WHERE Id = ANY(@Ids)
            ORDER BY Id
            FOR SHARE;
            """;

        await connection.ExecuteAsync(
            new CommandDefinition(sql, new { Ids = ordered }, transaction: transaction, cancellationToken: ct));
    }

    public static async Task<TicketFailure?> ValidateAssigneeEligibilityAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        Guid assigneeId,
        Guid serviceCenterId,
        CancellationToken ct)
    {
        const string userSql = """
            SELECT IsActive, DeletedAt, UserType
            FROM Users
            WHERE Id = @UserId;
            """;

        var user = await connection.QuerySingleOrDefaultAsync<(bool IsActive, DateTime? DeletedAt, string UserType)?>(
            new CommandDefinition(userSql, new { UserId = assigneeId }, transaction: transaction, cancellationToken: ct));

        if (!user.HasValue || !user.Value.IsActive || user.Value.DeletedAt.HasValue ||
            (user.Value.UserType != "Staff" && user.Value.UserType != "SystemAdmin"))
        {
            return new TicketFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidTechnicianAssignment,
                "Selected assignee is not an active staff member.",
                "assigneeId");
        }

        const string roleSql = """
            SELECT EXISTS (
                SELECT 1
                FROM UserRoles ur
                INNER JOIN Roles r ON r.Id = ur.RoleId
                WHERE ur.UserId = @UserId
                  AND r.IsActive = TRUE
                  AND r.Name IN ('Employee', 'Technician')
            );
            """;

        var hasEligibleRole = await connection.QuerySingleAsync<bool>(
            new CommandDefinition(roleSql, new { UserId = assigneeId }, transaction: transaction, cancellationToken: ct));

        if (!hasEligibleRole)
        {
            return new TicketFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidTechnicianAssignment,
                "Selected user does not hold an active technician-eligible role.",
                "assigneeId");
        }

        const string scSql = """
            SELECT EXISTS (
                SELECT 1
                FROM UserServiceCenters usc
                INNER JOIN ServiceCenters sc ON sc.Id = usc.ServiceCenterId
                WHERE usc.UserId = @UserId
                  AND usc.ServiceCenterId = @ServiceCenterId
                  AND sc.IsActive = TRUE
            );
            """;

        var hasMembership = await connection.QuerySingleAsync<bool>(
            new CommandDefinition(
                scSql,
                new { UserId = assigneeId, ServiceCenterId = serviceCenterId },
                transaction: transaction,
                cancellationToken: ct));

        if (!hasMembership)
        {
            return new TicketFailure(
                StatusCodes.Status403Forbidden,
                ErrorCodes.CrossServiceCenterAssignment,
                "Selected technician is not assigned to the ticket's service centre.",
                "assigneeId");
        }

        return null;
    }

    public static TicketFailure? ValidateGenericTransition(
        string fromStatus,
        string toStatus,
        bool hasAssignee)
    {
        if (string.Equals(fromStatus, toStatus, StringComparison.OrdinalIgnoreCase))
        {
            return null;
        }

        if (TerminalStatuses.Contains(toStatus))
        {
            return new TicketFailure(
                StatusCodes.Status409Conflict,
                ErrorCodes.InvalidStatusTransition,
                $"Transition to '{toStatus}' is not allowed through generic ticket update.",
                "statusId");
        }

        if (!AllowedTransitions.TryGetValue(fromStatus, out var targets) || !targets.Contains(toStatus))
        {
            return new TicketFailure(
                StatusCodes.Status409Conflict,
                ErrorCodes.InvalidStatusTransition,
                $"Status transition from '{fromStatus}' to '{toStatus}' is not allowed.",
                "statusId");
        }

        if (string.Equals(toStatus, "Assigned", StringComparison.OrdinalIgnoreCase) && !hasAssignee)
        {
            return new TicketFailure(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                "Transitioning a ticket to 'Assigned' requires an eligible assigned technician.",
                "assigneeId");
        }

        return null;
    }
}
