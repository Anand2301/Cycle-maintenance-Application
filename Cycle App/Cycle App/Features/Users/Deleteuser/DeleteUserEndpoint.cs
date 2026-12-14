using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Users.DeleteUser;

public class DeleteUserEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public DeleteUserEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Delete("/api/users/{id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(CancellationToken ct)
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
                SELECT Id, IsActive
                FROM Users
                WHERE Id = @UserId
                  AND DeletedAt IS NULL
                FOR UPDATE;
                """;

            var existingUser = await connection.QuerySingleOrDefaultAsync<LockedUserRow>(
                new CommandDefinition(lockUserSql, new { UserId = userId }, transaction: transaction, cancellationToken: ct));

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

            var guardFailure = await UserLifecycleHelper.EnsureEligibilityMutationAllowedAsync(
                connection,
                transaction,
                _currentUser.UserId,
                userId,
                existingUser.IsActive,
                currentRoleNames,
                currentRoleNames,
                newIsActive: false,
                isSoftDelete: true,
                removedServiceCenterIds: Array.Empty<Guid>(),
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

            await UserLifecycleHelper.SoftDeactivateUserAsync(connection, transaction, userId, ct);

            await transaction.CommitAsync(ct);
            await Send.NoContentAsync(ct);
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
    }
}
