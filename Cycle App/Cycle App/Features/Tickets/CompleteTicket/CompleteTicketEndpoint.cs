using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.ClientPortal;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace Cycle_App.Features.Tickets.CompleteTicket;

/// <summary>
/// Hook invoked inside the completion transaction after updating Tickets and before inserting ServiceHistory.
/// Production registers a no-op implementation; tests may inject faults to verify atomic rollback.
/// </summary>
public interface ICompletionTransactionHook
{
    void BeforeServiceHistoryInsert(Guid ticketId);
}

public sealed class NoOpCompletionTransactionHook : ICompletionTransactionHook
{
    public void BeforeServiceHistoryInsert(Guid ticketId)
    {
    }
}

public class CompleteTicketRequest
{
    public decimal? FinalAmount { get; set; }
    public string? Diagnosis { get; set; }
    public string? WorkPerformed { get; set; }
    public string? CompletionNotes { get; set; }
}

public class CompleteTicketValidator : Validator<CompleteTicketRequest>
{
    public CompleteTicketValidator()
    {
        RuleFor(x => x.FinalAmount)
            .NotNull()
            .WithMessage("Final amount is required.");

        RuleFor(x => x.FinalAmount!.Value)
            .GreaterThanOrEqualTo(0m)
            .WithMessage("Final amount must be zero or greater.")
            .LessThanOrEqualTo(9999999999.99m)
            .WithMessage("Final amount cannot exceed 9999999999.99.")
            .Must(a => decimal.Round(a, 2) == a)
            .WithMessage("Final amount cannot have more than 2 decimal places.")
            .When(x => x.FinalAmount.HasValue);

        RuleFor(x => x.Diagnosis)
            .MaximumLength(4000)
            .When(x => !string.IsNullOrWhiteSpace(x.Diagnosis))
            .WithMessage("Diagnosis cannot exceed 4000 characters.");

        RuleFor(x => x.WorkPerformed)
            .MaximumLength(4000)
            .When(x => !string.IsNullOrWhiteSpace(x.WorkPerformed))
            .WithMessage("Work performed cannot exceed 4000 characters.");

        RuleFor(x => x.CompletionNotes)
            .MaximumLength(2000)
            .When(x => !string.IsNullOrWhiteSpace(x.CompletionNotes))
            .WithMessage("Completion notes cannot exceed 2000 characters.");
    }
}

public class CompleteTicketResponse
{
    public Guid TicketId { get; set; }
    public Guid StatusId { get; set; }
    public string Status { get; set; } = string.Empty;
    public decimal FinalAmount { get; set; }
    public DateTime CompletedAt { get; set; }
    public Guid CompletedBy { get; set; }
    public bool IsLocked { get; set; }
    public Guid ServiceHistoryId { get; set; }
}

public class CompleteTicketEndpoint : Endpoint<CompleteTicketRequest, CompleteTicketResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly ICompletionTransactionHook _hook;
    private readonly ITicketPartStockService _ticketPartStock;
    private readonly CustomerNotificationService? _notifications;

    public CompleteTicketEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser,
        ICompletionTransactionHook hook,
        ITicketPartStockService ticketPartStock,
        CustomerNotificationService? notifications = null)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
        _hook = hook;
        _ticketPartStock = ticketPartStock;
        _notifications = notifications;
    }

    public override void Configure()
    {
        Post("/api/tickets/{id}/complete");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(CompleteTicketRequest req, CancellationToken ct)
    {
        var ticketId = Route<Guid>("id");
        if (ticketId == Guid.Empty)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "Invalid ticket ID.",
                "id",
                ErrorCodes.InvalidInputFormat,
                "Ticket ID must be a valid non-empty GUID.",
                ct);
            return;
        }

        const int maxAttempts = 3;
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        for (var attempt = 1; attempt <= maxAttempts; attempt++)
        {
            const string snapshotSql = """
                SELECT CustomerId, CycleId, AssigneeId
                FROM Tickets
                WHERE Id = @TicketId
                  AND DeletedAt IS NULL;
                """;

            var snapshot = await connection.QuerySingleOrDefaultAsync<TicketPreRead>(
                new CommandDefinition(snapshotSql, new { TicketId = ticketId }, cancellationToken: ct));

            if (snapshot is null)
            {
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.TicketNotFound,
                    "Ticket not found.",
                    "id",
                    ErrorCodes.TicketNotFound,
                    "Ticket not found.",
                    ct);
                return;
            }

            await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

            try
            {
                // Global lock order: CustomerProfiles -> Cycles -> Users -> Tickets -> ServiceHistory
                await connection.ExecuteAsync(
                    new CommandDefinition(
                        "SELECT Id FROM CustomerProfiles WHERE Id = @CustomerId FOR SHARE;",
                        new { snapshot.CustomerId },
                        transaction: transaction,
                        cancellationToken: ct));

                await connection.ExecuteAsync(
                    new CommandDefinition(
                        "SELECT Id FROM Cycles WHERE Id = @CycleId FOR SHARE;",
                        new { snapshot.CycleId },
                        transaction: transaction,
                        cancellationToken: ct));

                var usersToLock = new List<Guid> { _currentUser.UserId };
                if (snapshot.AssigneeId.HasValue && snapshot.AssigneeId.Value != Guid.Empty)
                {
                    usersToLock.Add(snapshot.AssigneeId.Value);
                }

                await TicketLifecycleHelper.LockUsersForShareAsync(
                    connection,
                    transaction,
                    usersToLock,
                    ct);

                const string lockTicketSql = """
                    SELECT Id, ServiceCenterId, CustomerId, CycleId, StatusId, AssigneeId, IsLocked
                    FROM Tickets
                    WHERE Id = @TicketId
                      AND DeletedAt IS NULL
                    FOR UPDATE;
                    """;

                var lockedTicket = await connection.QuerySingleOrDefaultAsync<LockedTicketRow>(
                    new CommandDefinition(lockTicketSql, new { TicketId = ticketId }, transaction: transaction, cancellationToken: ct));

                if (lockedTicket is null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status404NotFound,
                        ErrorCodes.TicketNotFound,
                        "Ticket not found.",
                        "id",
                        ErrorCodes.TicketNotFound,
                        "Ticket not found.",
                        ct);
                    return;
                }

                if (lockedTicket.CustomerId != snapshot.CustomerId ||
                    lockedTicket.CycleId != snapshot.CycleId ||
                    (lockedTicket.AssigneeId.HasValue && !usersToLock.Contains(lockedTicket.AssigneeId.Value)))
                {
                    await transaction.RollbackAsync(ct);
                    if (attempt < maxAttempts)
                    {
                        continue;
                    }

                    await this.SendErrorAsync(
                        StatusCodes.Status409Conflict,
                        ErrorCodes.Conflict,
                        "Ticket state changed concurrently. Please retry.",
                        "id",
                        ErrorCodes.Conflict,
                        "Concurrent ticket state conflict.",
                        ct);
                    return;
                }

                if (!_currentUser.IsAdmin)
                {
                    var allowed = _currentUser.IsManager
                        ? await WorkshopScopeHelper.UserHasServiceCenterAsync(connection, transaction, _currentUser.UserId, lockedTicket.ServiceCenterId, ct)
                        : lockedTicket.AssigneeId == _currentUser.UserId;
                    if (!allowed)
                    {
                        await transaction.RollbackAsync(ct);
                        await this.SendErrorAsync(
                            StatusCodes.Status403Forbidden,
                            ErrorCodes.Forbidden,
                            "You do not have permission to complete this ticket.",
                            ct: ct);
                        return;
                    }
                }

                var (currentStatus, statusFailure) = await TicketLifecycleHelper.ResolveStatusByIdAsync(
                    connection,
                    transaction,
                    lockedTicket.StatusId,
                    ct);
                if (statusFailure is not null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        statusFailure.StatusCode,
                        statusFailure.ErrorCode,
                        statusFailure.Message,
                        statusFailure.Field,
                        statusFailure.ErrorCode,
                        statusFailure.Message,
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
                        $"Ticket in '{currentStatus!.Name}' state cannot be completed.",
                        "statusId",
                        code,
                        "Locked or terminal tickets cannot be completed.",
                        ct);
                    return;
                }

                if (!string.Equals(currentStatus!.Name, "Ready for Collection", StringComparison.OrdinalIgnoreCase))
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status409Conflict,
                        ErrorCodes.InvalidStatusTransition,
                        "Only tickets in 'Ready for Collection' status can be completed.",
                        "statusId",
                        ErrorCodes.InvalidStatusTransition,
                        $"Cannot complete ticket from '{currentStatus.Name}' status.",
                        ct);
                    return;
                }

                if (!lockedTicket.AssigneeId.HasValue || lockedTicket.AssigneeId.Value == Guid.Empty)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status400BadRequest,
                        ErrorCodes.InvalidTechnicianAssignment,
                        "Ticket must have an assigned technician before completion.",
                        "assigneeId",
                        ErrorCodes.InvalidTechnicianAssignment,
                        "Assigned technician is required.",
                        ct);
                    return;
                }

                var assigneeFailure = await TicketLifecycleHelper.ValidateAssigneeEligibilityAsync(
                    connection,
                    transaction,
                    lockedTicket.AssigneeId.Value,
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

                var historyExists = await connection.QuerySingleAsync<bool>(
                    new CommandDefinition(
                        "SELECT EXISTS (SELECT 1 FROM ServiceHistory WHERE TicketId = @TicketId);",
                        new { TicketId = ticketId },
                        transaction: transaction,
                        cancellationToken: ct));

                if (historyExists)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        StatusCodes.Status409Conflict,
                        ErrorCodes.Conflict,
                        "Service history already exists for this ticket.",
                        "id",
                        ErrorCodes.Conflict,
                        "Duplicate completion is not permitted.",
                        ct);
                    return;
                }

                var (completedStatus, completedStatusFailure) = await TicketLifecycleHelper.ResolveStatusByNameAsync(
                    connection,
                    transaction,
                    "Completed",
                    ct);
                if (completedStatusFailure is not null)
                {
                    await transaction.RollbackAsync(ct);
                    await this.SendErrorAsync(
                        completedStatusFailure.StatusCode,
                        completedStatusFailure.ErrorCode,
                        completedStatusFailure.Message,
                        completedStatusFailure.Field,
                        completedStatusFailure.ErrorCode,
                        completedStatusFailure.Message,
                        ct);
                    return;
                }

                var diagnosis = string.IsNullOrWhiteSpace(req.Diagnosis) ? null : req.Diagnosis.Trim();
                var workPerformed = string.IsNullOrWhiteSpace(req.WorkPerformed) ? null : req.WorkPerformed.Trim();
                var completionNotes = string.IsNullOrWhiteSpace(req.CompletionNotes) ? null : req.CompletionNotes.Trim();

                await _ticketPartStock.ReleaseAllUnusedOnTerminalAsync(
                    connection,
                    transaction,
                    ticketId,
                    "ReleasedOnComplete",
                    _currentUser.UserId,
                    "Automatically released unused reserved parts on ticket completion",
                    ct);

                const string completeTicketSql = """
                    UPDATE Tickets
                    SET
                        StatusId = @CompletedStatusId,
                        FinalAmount = @FinalAmount,
                        CompletedBy = @ActorId,
                        CompletedAt = NOW(),
                        Diagnosis = @Diagnosis,
                        WorkPerformed = @WorkPerformed,
                        CompletionNotes = @CompletionNotes,
                        IsLocked = TRUE,
                        UpdatedBy = @ActorId,
                        UpdatedAt = NOW()
                    WHERE Id = @TicketId
                      AND DeletedAt IS NULL
                    RETURNING
                        Id,
                        StatusId,
                        FinalAmount,
                        CompletedAt,
                        CompletedBy,
                        AssigneeId,
                        Description,
                        Diagnosis,
                        WorkPerformed,
                        CompletionNotes,
                        IsLocked;
                    """;

                var completedTicket = await connection.QuerySingleAsync<CompletedTicketRow>(
                    new CommandDefinition(
                        completeTicketSql,
                        new
                        {
                            TicketId = ticketId,
                            CompletedStatusId = completedStatus!.Id,
                            FinalAmount = req.FinalAmount!.Value,
                            ActorId = _currentUser.UserId,
                            Diagnosis = diagnosis,
                            WorkPerformed = workPerformed,
                            CompletionNotes = completionNotes
                        },
                        transaction: transaction,
                        cancellationToken: ct));

                const string snapshotSourceSql = """
                    SELECT
                        c.Name AS CustomerName,
                        c.PhoneNumber AS CustomerPhone,
                        cy.Brand AS CycleBrand,
                        cy.Model AS CycleModel,
                        cy.SerialNumber AS CycleSerialNumber,
                        NULLIF(TRIM(CONCAT(tech.FirstName, ' ', COALESCE(tech.LastName, ''))), '') AS TechnicianName,
                        TRIM(CONCAT(actor.FirstName, ' ', COALESCE(actor.LastName, ''))) AS CompletedByName
                    FROM CustomerProfiles c
                    CROSS JOIN Cycles cy
                    CROSS JOIN Users tech
                    CROSS JOIN Users actor
                    WHERE c.Id = @CustomerId
                      AND cy.Id = @CycleId
                      AND tech.Id = @TechnicianId
                      AND actor.Id = @ActorId;
                    """;

                var source = await connection.QuerySingleAsync<SnapshotSourceRow>(
                    new CommandDefinition(
                        snapshotSourceSql,
                        new
                        {
                            lockedTicket.CustomerId,
                            lockedTicket.CycleId,
                            TechnicianId = completedTicket.AssigneeId!.Value,
                            ActorId = _currentUser.UserId
                        },
                        transaction: transaction,
                        cancellationToken: ct));

                _hook.BeforeServiceHistoryInsert(ticketId);

                const string insertHistorySql = """
                    INSERT INTO ServiceHistory
                    (
                        TicketId,
                        CycleId,
                        CustomerId,
                        TechnicianId,
                        CompletedBy,
                        StatusId,
                        FinalAmount,
                        ServiceDescription,
                        Diagnosis,
                        WorkPerformed,
                        CompletionNotes,
                        ServiceDate,
                        CustomerName,
                        CustomerPhone,
                        CycleBrand,
                        CycleModel,
                        CycleSerialNumber,
                        TechnicianName,
                        CompletedByName
                    )
                    VALUES
                    (
                        @TicketId,
                        @CycleId,
                        @CustomerId,
                        @TechnicianId,
                        @CompletedBy,
                        @StatusId,
                        @FinalAmount,
                        @ServiceDescription,
                        @Diagnosis,
                        @WorkPerformed,
                        @CompletionNotes,
                        @ServiceDate,
                        @CustomerName,
                        @CustomerPhone,
                        @CycleBrand,
                        @CycleModel,
                        @CycleSerialNumber,
                        @TechnicianName,
                        @CompletedByName
                    )
                    RETURNING Id;
                    """;

                var serviceHistoryId = await connection.QuerySingleAsync<Guid>(
                    new CommandDefinition(
                        insertHistorySql,
                        new
                        {
                            TicketId = completedTicket.Id,
                            lockedTicket.CycleId,
                            lockedTicket.CustomerId,
                            TechnicianId = completedTicket.AssigneeId,
                            completedTicket.CompletedBy,
                            completedTicket.StatusId,
                            completedTicket.FinalAmount,
                            ServiceDescription = completedTicket.Description,
                            completedTicket.Diagnosis,
                            completedTicket.WorkPerformed,
                            completedTicket.CompletionNotes,
                            ServiceDate = completedTicket.CompletedAt,
                            source.CustomerName,
                            source.CustomerPhone,
                            source.CycleBrand,
                            source.CycleModel,
                            source.CycleSerialNumber,
                            source.TechnicianName,
                            source.CompletedByName
                        },
                        transaction: transaction,
                        cancellationToken: ct));

                if (_notifications is not null)
                {
                    await _notifications.EnqueueTicketStatusNotificationAsync(connection, transaction, completedTicket.Id, completedStatus.Name, ct);
                }

                await transaction.CommitAsync(ct);

                await Send.OkAsync(
                    new CompleteTicketResponse
                    {
                        TicketId = completedTicket.Id,
                        StatusId = completedTicket.StatusId,
                        Status = completedStatus.Name,
                        FinalAmount = completedTicket.FinalAmount,
                        CompletedAt = completedTicket.CompletedAt,
                        CompletedBy = completedTicket.CompletedBy,
                        IsLocked = completedTicket.IsLocked,
                        ServiceHistoryId = serviceHistoryId
                    },
                    ct);
                return;
            }
            catch
            {
                await transaction.RollbackAsync(ct);
                throw;
            }
        }
    }

    private sealed class TicketPreRead
    {
        public Guid CustomerId { get; set; }
        public Guid CycleId { get; set; }
        public Guid? AssigneeId { get; set; }
    }

    private sealed class LockedTicketRow
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public Guid CustomerId { get; set; }
        public Guid CycleId { get; set; }
        public Guid StatusId { get; set; }
        public Guid? AssigneeId { get; set; }
        public bool IsLocked { get; set; }
    }

    private sealed class CompletedTicketRow
    {
        public Guid Id { get; set; }
        public Guid StatusId { get; set; }
        public decimal FinalAmount { get; set; }
        public DateTime CompletedAt { get; set; }
        public Guid CompletedBy { get; set; }
        public Guid? AssigneeId { get; set; }
        public string? Description { get; set; }
        public string? Diagnosis { get; set; }
        public string? WorkPerformed { get; set; }
        public string? CompletionNotes { get; set; }
        public bool IsLocked { get; set; }
    }

    private sealed class SnapshotSourceRow
    {
        public string CustomerName { get; set; } = string.Empty;
        public string CustomerPhone { get; set; } = string.Empty;
        public string? CycleBrand { get; set; }
        public string CycleModel { get; set; } = string.Empty;
        public string? CycleSerialNumber { get; set; }
        public string? TechnicianName { get; set; }
        public string CompletedByName { get; set; } = string.Empty;
    }
}
