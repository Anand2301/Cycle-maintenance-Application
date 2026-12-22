using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.ClientPortal;
using Dapper;
using FastEndpoints;
using FluentValidation;
using Npgsql;

namespace CycleMaintenance.Features.ClientPortal;

public class GetClientAppointmentsEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientAppointmentsEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/appointments"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        await using var conn = await _db.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT a.Id, a.AppointmentNumber, a.AppointmentDate, a.AppointmentTime, a.ScheduledAt,
                   a.Status, a.ServiceDetails, a.Notes, sc.Name AS ServiceCenterName,
                   c.Brand, c.Model, a.CreatedAt
            FROM public.Appointments a
            INNER JOIN public.ServiceCenters sc ON sc.Id = a.ServiceCenterId
            LEFT JOIN public.Cycles c ON c.Id = a.CycleId
            WHERE a.CustomerId = @CustomerId AND a.DeletedAt IS NULL
            ORDER BY a.ScheduledAt DESC
            LIMIT 50;

            SELECT Id, Name, Address FROM public.ServiceCenters WHERE IsActive = TRUE ORDER BY Name ASC;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { CustomerId = customerId }, cancellationToken: ct));
        var items = (await multi.ReadAsync<dynamic>()).ToList();
        var serviceCenters = (await multi.ReadAsync<dynamic>()).ToList();
        await Send.OkAsync(new { items, serviceCenters }, ct);
    }
}

public class CreateClientAppointmentEndpoint : Endpoint<CreateClientAppointmentEndpoint.Request>
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public CreateClientAppointmentEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Post("/api/client/appointments"); Roles("Customer"); }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }

        var istZone = TimeZoneInfo.FindSystemTimeZoneById("Asia/Kolkata");
        var nowIst = TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, istZone);
        var requestedLocal = req.AppointmentDate.ToDateTime(req.AppointmentTime);
        if (requestedLocal <= nowIst.AddMinutes(15))
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Appointment slot must be in the future (IST).", ct: ct);
            return;
        }

        var scheduledUtc = TimeZoneInfo.ConvertTimeToUtc(requestedLocal, istZone);
        var idempKey = string.IsNullOrWhiteSpace(req.IdempotencyKey) ? null : req.IdempotencyKey.Trim();

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        await using var tx = await conn.BeginTransactionAsync(ct);

        if (idempKey is not null)
        {
            var existing = await conn.QuerySingleOrDefaultAsync<dynamic>(new CommandDefinition("""
                SELECT Id, AppointmentNumber, AppointmentDate, AppointmentTime, Status
                FROM public.Appointments
                WHERE CustomerId = @CustomerId AND IdempotencyKey = @Key AND DeletedAt IS NULL;
                """, new { CustomerId = customerId, Key = idempKey }, transaction: tx, cancellationToken: ct));

            if (existing is not null)
            {
                await tx.CommitAsync(ct);
                await Send.OkAsync(new { appointment = existing, idempotentReplay = true }, ct);
                return;
            }
        }

        // Validate active service center
        var centerId = req.ServiceCenterId ?? await conn.QuerySingleOrDefaultAsync<Guid>(new CommandDefinition(
            "SELECT Id FROM public.ServiceCenters WHERE IsActive = TRUE ORDER BY CASE WHEN Code = 'MAIN' THEN 0 ELSE 1 END LIMIT 1;",
            transaction: tx, cancellationToken: ct));

        var centerActive = await conn.QuerySingleOrDefaultAsync<bool?>(new CommandDefinition(
            "SELECT IsActive FROM public.ServiceCenters WHERE Id = @Id;", new { Id = centerId }, transaction: tx, cancellationToken: ct));
        if (centerActive != true)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service centre not found or inactive.", ct: ct);
            return;
        }

        // Validate bicycle ownership (404 if foreign or inactive)
        var cycleOwned = await conn.QuerySingleOrDefaultAsync<bool>(new CommandDefinition(
            "SELECT EXISTS (SELECT 1 FROM public.Cycles WHERE Id = @CycleId AND CustomerId = @CustomerId AND IsActive = TRUE);",
            new { req.CycleId, CustomerId = customerId }, transaction: tx, cancellationToken: ct));
        if (!cycleOwned)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Bicycle not found.", ct: ct);
            return;
        }

        // Lock slot per center/date/time to prevent concurrent double-booking
        await conn.ExecuteAsync(new CommandDefinition(
            "SELECT pg_advisory_xact_lock(hashtext(@LockKey));",
            new { LockKey = $"appt:{centerId}:{req.AppointmentDate:yyyyMMdd}:{req.AppointmentTime:HHmm}" },
            transaction: tx, cancellationToken: ct));

        var slotTaken = await conn.QuerySingleAsync<bool>(new CommandDefinition("""
            SELECT EXISTS (
                SELECT 1 FROM public.Appointments
                WHERE ServiceCenterId = @CenterId
                  AND AppointmentDate = @Date
                  AND AppointmentTime = @Time
                  AND Status IN ('Booked', 'Confirmed', 'TicketCreated')
                  AND DeletedAt IS NULL
            );
            """, new { CenterId = centerId, Date = req.AppointmentDate, Time = req.AppointmentTime.ToTimeSpan() }, transaction: tx, cancellationToken: ct));

        if (slotTaken)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, "Selected appointment slot is no longer available.", ct: ct);
            return;
        }

        var apptNumber = $"APT-{req.AppointmentDate:yyyyMMdd}-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
        var created = await conn.QuerySingleAsync<dynamic>(new CommandDefinition("""
            INSERT INTO public.Appointments (
                AppointmentNumber, ServiceCenterId, CustomerId, CycleId,
                AppointmentDate, AppointmentTime, ScheduledAt, ServiceDetails, Notes, Status, IdempotencyKey
            )
            VALUES (
                @Num, @CenterId, @CustomerId, @CycleId,
                @Date, @Time, @ScheduledAt, @Details, @Notes, 'Booked', @IdempKey
            )
            RETURNING Id, AppointmentNumber, AppointmentDate, AppointmentTime, Status;
            """,
            new
            {
                Num = apptNumber,
                CenterId = centerId,
                CustomerId = customerId,
                req.CycleId,
                Date = req.AppointmentDate,
                Time = req.AppointmentTime.ToTimeSpan(),
                ScheduledAt = scheduledUtc,
                Details = req.ServiceDetails.Trim(),
                Notes = string.IsNullOrWhiteSpace(req.Notes) ? null : req.Notes.Trim(),
                IdempKey = idempKey
            }, transaction: tx, cancellationToken: ct));

        await tx.CommitAsync(ct);
        await Send.ResponseAsync(new { appointment = created, idempotentReplay = false }, StatusCodes.Status201Created, ct);
    }

    public class Request
    {
        public Guid? ServiceCenterId { get; set; }
        public Guid CycleId { get; set; }
        public DateOnly AppointmentDate { get; set; }
        public TimeOnly AppointmentTime { get; set; }
        public string ServiceDetails { get; set; } = string.Empty;
        public string? Notes { get; set; }
        public string? IdempotencyKey { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.CycleId).NotEmpty();
            RuleFor(x => x.ServiceDetails).NotEmpty().MaximumLength(1000);
        }
    }
}

public class CreateClientFeedbackEndpoint : Endpoint<CreateClientFeedbackEndpoint.Request>
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public CreateClientFeedbackEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Post("/api/client/feedback"); Roles("Customer"); }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }

        await using var conn = await _db.CreateOpenConnectionAsync(ct);

        const string ticketSql = """
            SELECT t.Id, s.Name AS StatusName
            FROM public.Tickets t
            INNER JOIN public.Statuses s ON s.Id = t.StatusId
            WHERE t.Id = @TicketId AND t.CustomerId = @CustomerId AND t.DeletedAt IS NULL;
            """;
        var ticket = await conn.QuerySingleOrDefaultAsync<(Guid Id, string StatusName)>(
            new CommandDefinition(ticketSql, new { req.TicketId, CustomerId = customerId }, cancellationToken: ct));

        if (ticket.Id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service ticket not found.", ct: ct);
            return;
        }

        if (!string.Equals(ticket.StatusName, "Completed", StringComparison.OrdinalIgnoreCase) &&
            !string.Equals(ticket.StatusName, "Delivered", StringComparison.OrdinalIgnoreCase))
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Feedback can only be submitted for completed services.", ct: ct);
            return;
        }

        try
        {
            var created = await conn.QuerySingleAsync<dynamic>(new CommandDefinition("""
                INSERT INTO public.TicketFeedback (TicketId, CustomerId, OverallRating, TechnicianRating, Comments)
                VALUES (@TicketId, @CustomerId, @OverallRating, @TechnicianRating, @Comments)
                RETURNING Id, TicketId, OverallRating, TechnicianRating, Comments, CreatedAt;
                """,
                new
                {
                    req.TicketId,
                    CustomerId = customerId,
                    req.OverallRating,
                    req.TechnicianRating,
                    Comments = string.IsNullOrWhiteSpace(req.Comments) ? null : req.Comments.Trim()
                }, cancellationToken: ct));

            await Send.ResponseAsync(created, StatusCodes.Status201Created, ct);
        }
        catch (PostgresException ex) when (ex.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, "Feedback has already been submitted for this service.", ct: ct);
        }
    }

    public class Request
    {
        public Guid TicketId { get; set; }
        public int OverallRating { get; set; }
        public int? TechnicianRating { get; set; }
        public string? Comments { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.TicketId).NotEmpty();
            RuleFor(x => x.OverallRating).InclusiveBetween(1, 5);
            RuleFor(x => x.TechnicianRating).InclusiveBetween(1, 5).When(x => x.TechnicianRating.HasValue);
            RuleFor(x => x.Comments).MaximumLength(2000).When(x => !string.IsNullOrWhiteSpace(x.Comments));
        }
    }
}

public class GetClientNotificationsEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    private readonly CustomerNotificationService? _notifications;
    public GetClientNotificationsEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser, CustomerNotificationService? notifications = null) { _db = db; _currentUser = currentUser; _notifications = notifications; }
    public override void Configure() { Get("/api/client/notifications"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        if (_notifications is not null)
        {
            await _notifications.EnsureDueDateRemindersAsync(conn, customerId, ct);
        }

        const string sql = """
            SELECT Id, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt, SentAt, DeliveredAt
            FROM public.NotificationLogs
            WHERE CustomerId = @CustomerId
            ORDER BY CreatedAt DESC
            LIMIT 50;

            SELECT Id AS CycleId, Brand, Model, SerialNumber, NextServiceDueDate
            FROM public.Cycles
            WHERE CustomerId = @CustomerId AND IsActive = TRUE AND NextServiceDueDate IS NOT NULL
            ORDER BY NextServiceDueDate ASC;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { CustomerId = customerId }, cancellationToken: ct));
        var notifications = (await multi.ReadAsync<dynamic>()).ToList();
        var reminders = (await multi.ReadAsync<dynamic>()).ToList();
        await Send.OkAsync(new { notifications, reminders }, ct);
    }
}
