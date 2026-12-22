namespace Cycle_App.Features.Tickets.UpdateTicket;

using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.ClientPortal;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;

public class UpdateTicketEndpoint
    : Endpoint<UpdateTicketRequest, UpdateTicketResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly ITicketPartStockService _ticketPartStock;
    private readonly CustomerNotificationService? _notifications;

    public UpdateTicketEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser,
        ITicketPartStockService ticketPartStock,
        CustomerNotificationService? notifications = null)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
        _ticketPartStock = ticketPartStock;
        _notifications = notifications;
    }

    public override void Configure()
    {
        Put("/api/tickets/{TicketId}");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        UpdateTicketRequest req,
        CancellationToken ct)
    {
        const int maxAttempts = 3;
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        for (var attempt = 1; attempt <= maxAttempts; attempt++)
        {
            // Pre-lock snapshot to determine which Users rows to lock before locking Tickets (global order: Users -> Tickets)
            const string snapshotSql = """
                SELECT AssigneeId
                FROM Tickets
                WHERE Id = @TicketId
                  AND DeletedAt IS NULL;
                """;

            var snapshot = await connection.QuerySingleOrDefaultAsync<TicketSnapshot>(
                new CommandDefinition(snapshotSql, new { req.TicketId }, cancellationToken: ct));

            if (snapshot is null)
            {
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.TicketNotFound,
                    "Ticket not found.",
                    "ticketId",
                    ErrorCodes.TicketNotFound,
                    "Ticket not found.",
                    ct);
                return;
            }

            await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

            try
            {
                var usersToLock = new List<Guid>();
                if (snapshot.AssigneeId.HasValue && snapshot.AssigneeId.Value != Guid.Empty)
                {
                    usersToLock.Add(snapshot.AssigneeId.Value);
                }

                Guid? requestedAssigneeId = req.AssigneeId.HasValue && req.AssigneeId.Value != Guid.Empty
                    ? req.AssigneeId.Value
                    : null;

                if (requestedAssigneeId.HasValue)
                {
                    usersToLock.Add(requestedAssigneeId.Value);
                }

                // 1. Lock Users rows in deterministic ID order BEFORE locking Tickets
                await TicketLifecycleHelper.LockUsersForShareAsync(
                    connection,
                    transaction,
                    usersToLock,
                    ct);

                // 2. Lock target Ticket row
                const string lockTicketSql = """
                    SELECT Id, ServiceCenterId, StatusId, PriorityId, AssigneeId, IsLocked
                    FROM Tickets
                    WHERE Id = @TicketId
                      AND DeletedAt IS NULL
                    FOR UPDATE;
                    """;

                var lockedTicket = await connection.QuerySingleOrDefaultAsync<LockedTicketRow>(
                    new CommandDefinition(lockTicketSql, new { req.TicketId }, transaction: transaction, cancellationToken: ct));

                if (lockedTicket is null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status404NotFound,
                        ErrorCodes.TicketNotFound,
                        "Ticket not found.",
                        "ticketId",
                        ErrorCodes.TicketNotFound,
                        "Ticket not found.",
                        ct);
                    return;
                }

                // If AssigneeId changed concurrently before we acquired Tickets FOR UPDATE and was not locked, retry cleanly
                if (lockedTicket.AssigneeId != snapshot.AssigneeId &&
                    lockedTicket.AssigneeId.HasValue &&
                    !usersToLock.Contains(lockedTicket.AssigneeId.Value))
                {
                    await transaction.RollbackAsync(ct);
                    if (attempt < maxAttempts)
                    {
                        continue;
                    }

                    await this.SendErrorAsync(
                        StatusCodes.Status409Conflict,
                        ErrorCodes.Conflict,
                        "Ticket assignment changed concurrently. Please retry.",
                        "assigneeId",
                        ErrorCodes.Conflict,
                        "Concurrent assignment conflict.",
                        ct);
                    return;
                }

                if (!_currentUser.IsAdmin)
                {
                    if (_currentUser.IsManager)
                    {
                        var inCenter = await WorkshopScopeHelper.UserHasServiceCenterAsync(
                            connection, transaction, _currentUser.UserId, lockedTicket.ServiceCenterId, ct);
                        if (!inCenter)
                        {
                            await transaction.RollbackAsync(ct);
                            await this.SendErrorAsync(
                                StatusCodes.Status403Forbidden,
                                ErrorCodes.Forbidden,
                                "You do not have permission to modify tickets outside your service center.",
                                ct: ct);
                            return;
                        }
                    }
                    else
                    {
                        if (lockedTicket.AssigneeId != _currentUser.UserId)
                        {
                            await transaction.RollbackAsync(ct);
                            await this.SendErrorAsync(
                                StatusCodes.Status403Forbidden,
                                ErrorCodes.Forbidden,
                                "You do not have permission to modify this ticket.",
                                ct: ct);
                            return;
                        }

                        if (requestedAssigneeId.HasValue && requestedAssigneeId.Value != _currentUser.UserId)
                        {
                            await transaction.RollbackAsync(ct);
                        await this.SendErrorAsync(
                            StatusCodes.Status403Forbidden,
                            ErrorCodes.Forbidden,
                            "Technicians cannot reassign tickets to another user.",
                            "assigneeId",
                            ErrorCodes.Forbidden,
                            "Admin role is required to reassign tickets.",
                            ct);
                        return;
                        }
                    }
                }

                var (currentStatus, currentStatusFailure) = await TicketLifecycleHelper.ResolveStatusByIdAsync(
                    connection,
                    transaction,
                    lockedTicket.StatusId,
                    ct);

                if (currentStatusFailure is not null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        currentStatusFailure.StatusCode,
                        currentStatusFailure.ErrorCode,
                        currentStatusFailure.Message,
                        currentStatusFailure.Field,
                        currentStatusFailure.ErrorCode,
                        currentStatusFailure.Message,
                        ct);
                    return;
                }

                if (lockedTicket.IsLocked || TicketLifecycleHelper.TerminalStatuses.Contains(currentStatus!.Name))
                {
                    await transaction.RollbackAsync(ct);
                    var code = lockedTicket.IsLocked || string.Equals(currentStatus!.Name, "Completed", StringComparison.OrdinalIgnoreCase)
                        ? ErrorCodes.TicketLocked
                        : ErrorCodes.InvalidStatusTransition;
                    await this.SendErrorAsync(
                        StatusCodes.Status409Conflict,
                        code,
                        $"Ticket in '{currentStatus!.Name}' state cannot be modified.",
                        "statusId",
                        code,
                        "Locked or terminal tickets cannot be updated.",
                        ct);
                    return;
                }

                if (req.PriorityId.HasValue && req.PriorityId.Value != Guid.Empty)
                {
                    var priorityFailure = await TicketLifecycleHelper.ValidatePriorityAsync(
                        connection,
                        transaction,
                        req.PriorityId.Value,
                        ct);
                    if (priorityFailure is not null)
                    {
                        await transaction.RollbackAsync(ct);
                        await this.SendErrorAsync(
                            priorityFailure.StatusCode,
                            priorityFailure.ErrorCode,
                            priorityFailure.Message,
                            priorityFailure.Field,
                            priorityFailure.ErrorCode,
                            priorityFailure.Message,
                            ct);
                        return;
                    }
                }

                var effectiveAssigneeId = requestedAssigneeId ?? lockedTicket.AssigneeId;

                if (requestedAssigneeId.HasValue)
                {
                    var assigneeFailure = await TicketLifecycleHelper.ValidateAssigneeEligibilityAsync(
                        connection,
                        transaction,
                        requestedAssigneeId.Value,
                        lockedTicket.ServiceCenterId,
                        ct);
                    if (assigneeFailure is not null)
                    {
                        await transaction.RollbackAsync(ct);
                        await this.SendErrorAsync(
                            assigneeFailure.StatusCode,
                            assigneeFailure.ErrorCode,
                            assigneeFailure.Message,
                            assigneeFailure.Field,
                            assigneeFailure.ErrorCode,
                            assigneeFailure.Message,
                            ct);
                        return;
                    }
                }

                Guid targetStatusId = lockedTicket.StatusId;
                if (req.StatusId.HasValue && req.StatusId.Value != Guid.Empty)
                {
                    var (targetStatus, targetStatusFailure) = await TicketLifecycleHelper.ResolveStatusByIdAsync(
                        connection,
                        transaction,
                        req.StatusId.Value,
                        ct);
                    if (targetStatusFailure is not null)
                    {
                        await transaction.RollbackAsync(ct);
                        await this.SendErrorAsync(
                            targetStatusFailure.StatusCode,
                            targetStatusFailure.ErrorCode,
                            targetStatusFailure.Message,
                            targetStatusFailure.Field,
                            targetStatusFailure.ErrorCode,
                            targetStatusFailure.Message,
                            ct);
                        return;
                    }

                    var transitionFailure = TicketLifecycleHelper.ValidateGenericTransition(
                        currentStatus!.Name,
                        targetStatus!.Name,
                        effectiveAssigneeId.HasValue);

                    if (transitionFailure is not null)
                    {
                        await transaction.RollbackAsync(ct);
                        await this.SendErrorAsync(
                            transitionFailure.StatusCode,
                            transitionFailure.ErrorCode,
                            transitionFailure.Message,
                            transitionFailure.Field,
                            transitionFailure.ErrorCode,
                            transitionFailure.Message,
                            ct);
                        return;
                    }

                    targetStatusId = targetStatus.Id;
                }

                const string updateSql = """
                    UPDATE Tickets
                    SET
                        StatusId = @StatusId,
                        PriorityId = COALESCE(@PriorityId, PriorityId),
                        AssigneeId = @AssigneeId,
                        Description = COALESCE(@Description, Description),
                        UpdatedAt = NOW(),
                        UDF1 = COALESCE(@UDF1, UDF1),
                        UDF2 = COALESCE(@UDF2, UDF2),
                        UDF3 = COALESCE(@UDF3, UDF3),
                        UDF4 = COALESCE(@UDF4, UDF4),
                        UDF5 = COALESCE(@UDF5, UDF5),
                        UDF6 = COALESCE(@UDF6, UDF6),
                        UDF7 = COALESCE(@UDF7, UDF7),
                        UDF8 = COALESCE(@UDF8, UDF8),
                        UDF9 = COALESCE(@UDF9, UDF9),
                        UDF10 = COALESCE(@UDF10, UDF10),
                        UpdatedBy = @UpdatedBy
                    WHERE Id = @TicketId
                      AND DeletedAt IS NULL
                    RETURNING
                        Id,
                        ServiceCenterId,
                        CustomerId,
                        CycleId,
                        CompanyName,
                        StatusId,
                        PriorityId,
                        AssigneeId,
                        Description,
                        IsLocked,
                        CreatedAt,
                        UpdatedAt,
                        UpdatedBy;
                    """;

                var updated = await connection.QuerySingleAsync<UpdateTicketResponse>(
                    new CommandDefinition(
                        updateSql,
                        new
                        {
                            req.TicketId,
                            StatusId = targetStatusId,
                            PriorityId = req.PriorityId.HasValue && req.PriorityId.Value != Guid.Empty ? req.PriorityId : null,
                            AssigneeId = effectiveAssigneeId,
                            req.Description,
                            req.UDF1,
                            req.UDF2,
                            req.UDF3,
                            req.UDF4,
                            req.UDF5,
                            req.UDF6,
                            req.UDF7,
                            req.UDF8,
                            req.UDF9,
                            req.UDF10,
                            UpdatedBy = _currentUser.UserId
                        },
                        transaction: transaction,
                        cancellationToken: ct));

                if (req.Parts is not null)
                {
                    var planned = req.Parts
                        .Select(p => new PlannedTicketPartInput(p.TicketPartId, p.ProductId, p.Quantity, p.Notes))
                        .ToList();
                    updated.Parts = (await _ticketPartStock.SyncPlannedPartsAsync(
                        connection, transaction, updated.Id, updated.ServiceCenterId, planned, _currentUser.UserId, ct)).ToList();
                }
                else
                {
                    updated.Parts = (await _ticketPartStock.GetTicketPartsAsync(connection, updated.Id, ct, transaction)).ToList();
                }

                if (_notifications is not null && targetStatusId != lockedTicket.StatusId)
                {
                    var statusName = await connection.QuerySingleOrDefaultAsync<string>(
                        new CommandDefinition("SELECT Name FROM public.Statuses WHERE Id = @Id;", new { Id = targetStatusId }, transaction: transaction, cancellationToken: ct));
                    if (!string.IsNullOrWhiteSpace(statusName))
                    {
                        await _notifications.EnqueueTicketStatusNotificationAsync(connection, transaction, updated.Id, statusName, ct);
                    }
                }

                await transaction.CommitAsync(ct);
                await Send.OkAsync(updated, ct);
                return;
            }
            catch (InsufficientStockException ex)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, ex.Message, "parts", ErrorCodes.Conflict, ex.Message, ct);
                return;
            }
            catch (TicketPartConflictException ex)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, ex.Message, "parts", ErrorCodes.Conflict, ex.Message, ct);
                return;
            }
            catch (ArgumentException ex)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, ex.Message, "parts", ErrorCodes.ValidationError, ex.Message, ct);
                return;
            }
            catch
            {
                await transaction.RollbackAsync(ct);
                throw;
            }
        }
    }

    private sealed class TicketSnapshot
    {
        public Guid? AssigneeId { get; set; }
    }

    private sealed class LockedTicketRow
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public Guid StatusId { get; set; }
        public Guid PriorityId { get; set; }
        public Guid? AssigneeId { get; set; }
        public bool IsLocked { get; set; }
    }
}
