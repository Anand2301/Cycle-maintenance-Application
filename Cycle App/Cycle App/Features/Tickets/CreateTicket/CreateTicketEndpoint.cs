using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Tickets.CreateTicket;

public class CreateTicketEndpoint
    : Endpoint<CreateTicketRequest, CreateTicketResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly ITicketPartStockService _ticketPartStock;

    public CreateTicketEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser,
        ITicketPartStockService ticketPartStock)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
        _ticketPartStock = ticketPartStock;
    }

    public override void Configure()
    {
        Post("/api/tickets");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        CreateTicketRequest req,
        CancellationToken ct)
    {
        if (!_currentUser.IsAdmin &&
            !_currentUser.IsManager &&
            req.AssigneeId.HasValue &&
            req.AssigneeId.Value != Guid.Empty &&
            req.AssigneeId.Value != _currentUser.UserId)
        {
            await this.SendErrorAsync(
                StatusCodes.Status403Forbidden,
                ErrorCodes.Forbidden,
                "Technicians cannot assign new tickets to another technician.",
                "assigneeId",
                ErrorCodes.Forbidden,
                "Non-Admin users can only assign tickets to themselves.",
                ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

        try
        {
            // Global lock order: 1. CustomerProfiles -> 2. Cycles -> 3. Users
            const string customerSql = """
                SELECT Id, IsActive, DeletedAt
                FROM CustomerProfiles
                WHERE Id = @CustomerId
                FOR SHARE;
                """;

            var customer = await connection.QuerySingleOrDefaultAsync<(Guid Id, bool IsActive, DateTime? DeletedAt)?>(
                new CommandDefinition(customerSql, new { req.CustomerId }, transaction: transaction, cancellationToken: ct));

            if (!customer.HasValue || customer.Value.DeletedAt.HasValue)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.NotFound,
                    "Customer not found.",
                    "customerId",
                    ErrorCodes.NotFound,
                    "Customer does not exist or has been deactivated.",
                    ct);
                return;
            }

            if (!customer.Value.IsActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidReference,
                    "Cannot create a ticket for an inactive customer.",
                    "customerId",
                    ErrorCodes.InvalidReference,
                    "Customer account is inactive.",
                    ct);
                return;
            }

            const string cycleSql = """
                SELECT Id, CustomerId, IsActive, DeletedAt
                FROM Cycles
                WHERE Id = @CycleId
                FOR SHARE;
                """;

            var cycle = await connection.QuerySingleOrDefaultAsync<(Guid Id, Guid CustomerId, bool IsActive, DateTime? DeletedAt)?>(
                new CommandDefinition(cycleSql, new { req.CycleId }, transaction: transaction, cancellationToken: ct));

            if (!cycle.HasValue || cycle.Value.DeletedAt.HasValue)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.CycleNotFound,
                    "Cycle not found.",
                    "cycleId",
                    ErrorCodes.CycleNotFound,
                    "Cycle does not exist or has been deactivated.",
                    ct);
                return;
            }

            if (!cycle.Value.IsActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidReference,
                    "Cannot create a ticket for an inactive bicycle.",
                    "cycleId",
                    ErrorCodes.InvalidReference,
                    "Bicycle is inactive.",
                    ct);
                return;
            }

            if (cycle.Value.CustomerId != req.CustomerId)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidReference,
                    "The selected cycle does not belong to the selected customer.",
                    "cycleId",
                    ErrorCodes.InvalidReference,
                    "The selected cycle does not belong to the selected customer.",
                    ct);
                return;
            }

            var (serviceCenterId, scFailure) = await TicketLifecycleHelper.ResolveServiceCenterAsync(
                connection,
                transaction,
                req.ServiceCenterId,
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

            var priorityFailure = await TicketLifecycleHelper.ValidatePriorityAsync(
                connection,
                transaction,
                req.PriorityId,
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

            Guid? normalizedAssigneeId = req.AssigneeId.HasValue && req.AssigneeId.Value != Guid.Empty
                ? req.AssigneeId.Value
                : null;

            if (normalizedAssigneeId.HasValue)
            {
                await TicketLifecycleHelper.LockUsersForShareAsync(
                    connection,
                    transaction,
                    new[] { normalizedAssigneeId.Value },
                    ct);

                var assigneeFailure = await TicketLifecycleHelper.ValidateAssigneeEligibilityAsync(
                    connection,
                    transaction,
                    normalizedAssigneeId.Value,
                    serviceCenterId,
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

            StatusRow? resolvedStatus;
            TicketFailure? statusFailure;
            if (!req.StatusId.HasValue || req.StatusId.Value == Guid.Empty)
            {
                (resolvedStatus, statusFailure) = await TicketLifecycleHelper.ResolveStatusByNameAsync(
                    connection,
                    transaction,
                    "New",
                    ct);
            }
            else
            {
                (resolvedStatus, statusFailure) = await TicketLifecycleHelper.ResolveStatusByIdAsync(
                    connection,
                    transaction,
                    req.StatusId.Value,
                    ct);
            }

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

            var statusName = resolvedStatus!.Name;
            if (!string.Equals(statusName, "New", StringComparison.OrdinalIgnoreCase) &&
                !string.Equals(statusName, "Assigned", StringComparison.OrdinalIgnoreCase))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidStatusTransition,
                    "New tickets may only be created with 'New' or 'Assigned' status.",
                    "statusId",
                    ErrorCodes.InvalidStatusTransition,
                    "Invalid initial ticket status.",
                    ct);
                return;
            }

            if (string.Equals(statusName, "Assigned", StringComparison.OrdinalIgnoreCase) && !normalizedAssigneeId.HasValue)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.ValidationError,
                    "Creating a ticket with 'Assigned' status requires an eligible assignee.",
                    "assigneeId",
                    ErrorCodes.ValidationError,
                    "AssigneeId is required when initial status is Assigned.",
                    ct);
                return;
            }

            const string insertSql = """
                INSERT INTO Tickets
                (
                    ServiceCenterId,
                    CustomerId,
                    CycleId,
                    CompanyName,
                    StatusId,
                    PriorityId,
                    AssigneeId,
                    ContactPhone,
                    ContactEmail,
                    Description,
                    CreatedBy,
                    UDF1,
                    UDF2,
                    UDF3,
                    UDF4,
                    UDF5,
                    UDF6,
                    UDF7,
                    UDF8,
                    UDF9,
                    UDF10
                )
                VALUES
                (
                    @ServiceCenterId,
                    @CustomerId,
                    @CycleId,
                    @CompanyName,
                    @StatusId,
                    @PriorityId,
                    @AssigneeId,
                    @ContactPhone,
                    @ContactEmail,
                    @Description,
                    @CreatedBy,
                    @UDF1,
                    @UDF2,
                    @UDF3,
                    @UDF4,
                    @UDF5,
                    @UDF6,
                    @UDF7,
                    @UDF8,
                    @UDF9,
                    @UDF10
                )
                RETURNING
                    Id,
                    ServiceCenterId,
                    CustomerId,
                    CycleId,
                    CompanyName,
                    StatusId,
                    PriorityId,
                    AssigneeId,
                    ContactPhone,
                    ContactEmail,
                    Description,
                    IsLocked,
                    CreatedAt,
                    CreatedBy;
                """;

            var ticket = await connection.QuerySingleAsync<CreateTicketResponse>(
                new CommandDefinition(
                    insertSql,
                    new
                    {
                        ServiceCenterId = serviceCenterId,
                        req.CustomerId,
                        req.CycleId,
                        CompanyName = string.IsNullOrWhiteSpace(req.CompanyName) ? null : req.CompanyName.Trim(),
                        StatusId = resolvedStatus.Id,
                        req.PriorityId,
                        AssigneeId = normalizedAssigneeId,
                        ContactPhone = req.ContactPhone.Trim(),
                        ContactEmail = string.IsNullOrWhiteSpace(req.ContactEmail) ? null : req.ContactEmail.Trim(),
                        Description = string.IsNullOrWhiteSpace(req.Description) ? null : req.Description.Trim(),
                        CreatedBy = _currentUser.UserId,
                        req.UDF1,
                        req.UDF2,
                        req.UDF3,
                        req.UDF4,
                        req.UDF5,
                        req.UDF6,
                        req.UDF7,
                        req.UDF8,
                        req.UDF9,
                        req.UDF10
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            if (req.Parts is { Count: > 0 })
            {
                var planned = req.Parts
                    .Select(p => new PlannedTicketPartInput(p.TicketPartId, p.ProductId, p.Quantity, p.Notes))
                    .ToList();
                ticket.Parts = (await _ticketPartStock.SyncPlannedPartsAsync(
                    connection, transaction, ticket.Id, ticket.ServiceCenterId, planned, _currentUser.UserId, ct)).ToList();
            }

            await transaction.CommitAsync(ct);
            await Send.OkAsync(ticket, ct);
        }
        catch (InsufficientStockException ex)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, ex.Message, "parts", ErrorCodes.Conflict, ex.Message, ct);
        }
        catch (ArgumentException ex)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, ex.Message, "parts", ErrorCodes.ValidationError, ex.Message, ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }
}
