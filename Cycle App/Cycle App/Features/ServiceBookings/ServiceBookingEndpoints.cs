using System.Globalization;
using System.Net.Mail;
using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.ClientPortal;
using Dapper;
using FastEndpoints;
using Npgsql;

namespace CycleMaintenance.Features.ServiceBookings;

// =============================================================================
// 1. PUBLIC: POST /api/service-bookings (Anonymous, rate-limited, idempotent)
// =============================================================================
public sealed class CreateServiceBookingEndpoint : Endpoint<CreateServiceBookingRequest>
{
    private readonly IDbConnectionFactory _db;
    private readonly TimeProvider _timeProvider;
    private readonly IServiceBookingLiveNotifier _liveNotifier;
    private readonly ILogger<CreateServiceBookingEndpoint> _logger;

    public CreateServiceBookingEndpoint(
        IDbConnectionFactory db,
        TimeProvider timeProvider,
        IServiceBookingLiveNotifier liveNotifier,
        ILogger<CreateServiceBookingEndpoint> logger)
    {
        _db = db;
        _timeProvider = timeProvider;
        _liveNotifier = liveNotifier;
        _logger = logger;
    }

    public override void Configure()
    {
        Post("/api/service-bookings");
        AllowAnonymous();
        Options(x => x.RequireRateLimiting("InquiryPolicy"));
    }

    public override async Task HandleAsync(CreateServiceBookingRequest req, CancellationToken ct)
    {
        var idempotencyKey = HttpContext.Request.Headers["Idempotency-Key"].FirstOrDefault()?.Trim();
        if (!ServiceBookingCatalog.IsValidIdempotencyKey(idempotencyKey))
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                "A valid Idempotency-Key header (8-100 characters: letters, digits, . _ : -) is required.",
                ct: ct);
            return;
        }

        var name = req.Name?.Trim() ?? string.Empty;
        if (name.Length < 2 || name.Length > 200)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Name is required (2-200 characters).", "name", ErrorCodes.ValidationError, "Invalid name.", ct);
            return;
        }

        var phone = CustomerOtpService.NormalizePhone(req.PhoneNumber);
        if (phone is null)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidPhoneFormat, "Please provide a valid mobile number.", "phoneNumber", ErrorCodes.InvalidPhoneFormat, "Invalid mobile number.", ct);
            return;
        }

        if (!ServiceBookingCatalog.TryResolveBicycleType(req.BicycleType, out var bikeType))
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Unsupported bicycle type.", "bicycleType", ErrorCodes.ValidationError, "Unsupported bicycle type.", ct);
            return;
        }

        if (!ServiceBookingCatalog.TryResolvePackage(req.ServicePackageCode, out var packageCode, out var packageName))
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Unsupported service package code.", "servicePackageCode", ErrorCodes.ValidationError, "Unsupported service package code.", ct);
            return;
        }

        if (!ServiceBookingCatalog.TryParseLocalDate(req.PreferredDate, out var preferredDate))
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Preferred date must be YYYY-MM-DD.", "preferredDate", ErrorCodes.InvalidInputFormat, "Invalid date format.", ct);
            return;
        }

        if (!ServiceBookingCatalog.TryParseLocalTime(req.PreferredTime, out var preferredTime))
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Preferred time must be HH:mm or HH:mm:ss.", "preferredTime", ErrorCodes.InvalidInputFormat, "Invalid time format.", ct);
            return;
        }

        // D11: combined local date/time in Asia/Kolkata must be strictly in the future.
        var istNow = ServiceBookingCatalog.GetIstNow(_timeProvider);
        var requestedLocal = preferredDate.ToDateTime(preferredTime);
        if (requestedLocal <= istNow)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Preferred date and time must be in the future (Asia/Kolkata).", "preferredDate", ErrorCodes.ValidationError, "Must be in the future.", ct);
            return;
        }

        var email = ServiceBookingCatalog.NormalizeOptional(req.Email)?.ToLowerInvariant();
        if (email is not null && (email.Length > 254 || !MailAddress.TryCreate(email, out var parsed) || !string.Equals(parsed.Address, email, StringComparison.OrdinalIgnoreCase)))
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Invalid email address.", "email", ErrorCodes.ValidationError, "Invalid email.", ct);
            return;
        }

        var address = ServiceBookingCatalog.NormalizeOptional(req.Address);
        if (address is { Length: > 1000 })
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Address cannot exceed 1000 characters.", "address", ErrorCodes.ValidationError, "Too long.", ct);
            return;
        }

        var bikeModel = ServiceBookingCatalog.NormalizeOptional(req.BicycleModel);
        if (bikeModel is { Length: > 160 })
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Bicycle model cannot exceed 160 characters.", "bicycleModel", ErrorCodes.ValidationError, "Too long.", ct);
            return;
        }

        var issueNotes = ServiceBookingCatalog.NormalizeOptional(req.IssueNotes);
        if (issueNotes is { Length: > 1000 })
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Issue notes cannot exceed 1000 characters.", "issueNotes", ErrorCodes.ValidationError, "Too long.", ct);
            return;
        }

        var fingerprint = ServiceBookingCatalog.ComputeRequestFingerprint(
            name, phone, email, address, bikeType, bikeModel, packageCode, preferredDate, preferredTime, issueNotes);

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        await using var tx = await conn.BeginTransactionAsync(ct);

        // Resolve canonical active MAIN service center server-side (never guest-supplied).
        var centerId = await conn.QuerySingleOrDefaultAsync<Guid>(new CommandDefinition("""
            SELECT Id FROM public.ServiceCenters
            WHERE IsActive = TRUE
            ORDER BY CASE WHEN Code = 'MAIN' THEN 0 ELSE 1 END, CreatedAt ASC
            LIMIT 1;
            """, transaction: tx, cancellationToken: ct));

        if (centerId == Guid.Empty)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status503ServiceUnavailable, ErrorCodes.ConfigurationError, "No active service centre is configured.", ct: ct);
            return;
        }

        // Serialize concurrent same-key submissions safely within PostgreSQL.
        await conn.ExecuteAsync(new CommandDefinition(
            "SELECT pg_advisory_xact_lock(hashtext(@LockKey));",
            new { LockKey = $"sbr:{centerId}:{idempotencyKey}" },
            transaction: tx, cancellationToken: ct));

        var existing = await conn.QuerySingleOrDefaultAsync<(string BookingReference, string Status, string RequestFingerprint)>(new CommandDefinition("""
            SELECT BookingReference, Status, RequestFingerprint
            FROM public.ServiceBookingRequests
            WHERE ServiceCenterId = @CenterId AND IdempotencyKey = @Key;
            """, new { CenterId = centerId, Key = idempotencyKey }, transaction: tx, cancellationToken: ct));

        if (existing.BookingReference is not null)
        {
            if (!string.Equals(existing.RequestFingerprint.Trim(), fingerprint, StringComparison.OrdinalIgnoreCase))
            {
                await tx.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "Idempotency-Key was already used with a different booking payload.",
                    ct: ct);
                return;
            }

            await tx.CommitAsync(ct);
            await Send.OkAsync(new CreateServiceBookingResponse
            {
                BookingReference = existing.BookingReference,
                Status = existing.Status,
                Message = "Your service request has been received. Our workshop will contact you to confirm."
            }, ct);
            return;
        }

        // D15: atomic daily counter using Asia/Kolkata creation date (FWF-YYYYMMDD-0001..9999).
        var counterDate = DateOnly.FromDateTime(istNow);
        var nextNum = await conn.ExecuteScalarAsync<int?>(new CommandDefinition("""
            INSERT INTO public.ServiceBookingDailyCounters (CounterDate, LastNumber, UpdatedAt)
            VALUES (@CounterDate, 1, NOW())
            ON CONFLICT (CounterDate) DO UPDATE
                SET LastNumber = public.ServiceBookingDailyCounters.LastNumber + 1,
                    UpdatedAt = NOW()
                WHERE public.ServiceBookingDailyCounters.LastNumber < 9999
            RETURNING LastNumber;
            """, new { CounterDate = counterDate }, transaction: tx, cancellationToken: ct));

        if (nextNum is null)
        {
            await tx.RollbackAsync(ct);
            _logger.LogError("Daily ServiceBookingRequests reference counter exhausted for {CounterDate}.", counterDate);
            await this.SendErrorAsync(
                StatusCodes.Status503ServiceUnavailable,
                ErrorCodes.Conflict,
                "Booking reference capacity reached for today. Please try again tomorrow.",
                ct: ct);
            return;
        }

        var reference = $"FWF-{counterDate:yyyyMMdd}-{nextNum.Value:D4}";
        var bookingId = await conn.ExecuteScalarAsync<Guid>(new CommandDefinition("""
            INSERT INTO public.ServiceBookingRequests (
                BookingReference, ServiceCenterId, Source, Name, PhoneNumber, Email, Address,
                BicycleType, BicycleModel, ServicePackageCode, ServicePackageName,
                PreferredDate, PreferredTime, IssueNotes, Status,
                IdempotencyKey, RequestFingerprint
            )
            VALUES (
                @Ref, @CenterId, 'Website', @Name, @Phone, @Email, @Address,
                @BikeType, @BikeModel, @PackageCode, @PackageName,
                @PreferredDate, @PreferredTime, @IssueNotes, 'Pending',
                @IdempotencyKey, @Fingerprint
            )
            RETURNING Id;
            """,
            new
            {
                Ref = reference,
                CenterId = centerId,
                Name = name,
                Phone = phone,
                Email = email,
                Address = address,
                BikeType = bikeType,
                BikeModel = bikeModel,
                PackageCode = packageCode,
                PackageName = packageName,
                PreferredDate = preferredDate,
                PreferredTime = preferredTime.ToTimeSpan(),
                IssueNotes = issueNotes,
                IdempotencyKey = idempotencyKey,
                Fingerprint = fingerprint
            },
            transaction: tx, cancellationToken: ct));

        await conn.ExecuteAsync(new CommandDefinition("""
            INSERT INTO public.ServiceBookingRequestStatusHistory
                (BookingRequestId, EventType, OldStatus, NewStatus, Details, ActorRole)
            VALUES
                (@BookingId, 'Created', NULL, 'Pending', @Details, 'WebsiteGuest');
            """,
            new { BookingId = bookingId, Details = $"Package {packageCode} requested for {preferredDate:yyyy-MM-dd} {preferredTime:HH:mm} IST." },
            transaction: tx, cancellationToken: ct));

        // Gate B: atomically enqueue durable workshop email notification (no PII duplicated, no HTTP call in tx).
        await ServiceBookingNotificationOutboxRepository.EnqueueWorkshopEmailAsync(
            conn, tx, bookingId, _timeProvider.GetUtcNow(), ct);

        await tx.CommitAsync(ct);

        _logger.LogInformation(
            "Website service booking created | Ref={BookingReference} Package={PackageCode} Phone={MaskedPhone}",
            reference, packageCode, ServiceBookingCatalog.MaskPhone(phone));

        // D07 (Launch 06): best-effort live notification strictly AFTER durable commit,
        // and strictly on the newly created branch (never on replay 200 or conflict 409).
        await _liveNotifier.NotifyNewBookingCreatedAsync(
            centerId,
            bookingId,
            reference,
            _timeProvider.GetUtcNow(),
            CancellationToken.None);

        HttpContext.Response.StatusCode = StatusCodes.Status201Created;
        await HttpContext.Response.WriteAsJsonAsync(new CreateServiceBookingResponse
        {
            BookingReference = reference,
            Status = "Pending",
            Message = "Your service request has been received. Our workshop will contact you to confirm."
        }, ct);
    }
}

// =============================================================================
// 2. STAFF: GET /api/service-bookings (Admin, Manager — paged & center-scoped)
// =============================================================================
public sealed class GetServiceBookingsEndpoint : Endpoint<GetServiceBookingsRequest>
{
    private const int DefaultPageSize = 20;
    private const int MaxPageSize = 100;

    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;

    public GetServiceBookingsEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser)
    {
        _db = db;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/service-bookings");
        Roles("Admin", "Manager");
    }

    public override async Task HandleAsync(GetServiceBookingsRequest req, CancellationToken ct)
    {
        var page = req.Page is >= 1 ? req.Page.Value : 1;
        var pageSize = req.PageSize.HasValue ? Math.Clamp(req.PageSize.Value, 1, MaxPageSize) : DefaultPageSize;
        var offset = (page - 1) * pageSize;

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        Guid[]? allowedCenters = null;
        if (!_currentUser.IsAdmin)
        {
            var ids = await WorkshopScopeHelper.GetUserServiceCenterIdsAsync(conn, null, _currentUser.UserId, ct);
            if (ids.Count == 0)
            {
                await Send.OkAsync(new { items = Array.Empty<object>(), page, pageSize, totalCount = 0 }, ct);
                return;
            }
            allowedCenters = ids.ToArray();
        }

        if (req.ServiceCenterId.HasValue && allowedCenters is not null && !allowedCenters.Contains(req.ServiceCenterId.Value))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Not authorized for the requested service centre.", ct: ct);
            return;
        }

        var search = string.IsNullOrWhiteSpace(req.Search) ? null : req.Search.Trim();
        if (search is { Length: > 100 }) search = search[..100];
        var statusFilter = string.IsNullOrWhiteSpace(req.Status) ? null : req.Status.Trim();
        var effectiveStatusRaw = string.IsNullOrWhiteSpace(req.EffectiveStatus) ? null : req.EffectiveStatus.Trim();
        if (statusFilter is not null && effectiveStatusRaw is not null)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                "Provide either 'status' (stored) or 'effectiveStatus', not both.",
                ct: ct);
            return;
        }

        string? effectiveStatusFilter = null;
        if (effectiveStatusRaw is not null)
        {
            if (!ServiceBookingCatalog.TryResolveEffectiveStatus(effectiveStatusRaw, out var canonicalEff))
            {
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.ValidationError,
                    "Unsupported effectiveStatus filter. Allowed: Pending, Confirmed, In Progress, Completed, Cancelled.",
                    "effectiveStatus",
                    ErrorCodes.ValidationError,
                    "Invalid effectiveStatus.",
                    ct);
                return;
            }
            effectiveStatusFilter = canonicalEff;
        }

        DateOnly? fromDate = ServiceBookingCatalog.TryParseLocalDate(req.FromDate, out var fd) ? fd : null;
        DateOnly? toDate = ServiceBookingCatalog.TryParseLocalDate(req.ToDate, out var td) ? td : null;

        var whereSql = $"""
            WHERE (@CenterFilter::uuid IS NULL OR r.ServiceCenterId = @CenterFilter::uuid)
              AND (@AllowedCenters::uuid[] IS NULL OR r.ServiceCenterId = ANY(@AllowedCenters::uuid[]))
              AND (@StatusFilter::text IS NULL OR r.Status ILIKE @StatusFilter::text)
              AND (@EffectiveStatusFilter::text IS NULL OR ({ServiceBookingCatalog.EffectiveStatusSqlExpr}) = @EffectiveStatusFilter::text)
              AND (@FromDate::date IS NULL OR r.PreferredDate >= @FromDate::date)
              AND (@ToDate::date IS NULL OR r.PreferredDate <= @ToDate::date)
              AND (@Search::text IS NULL OR r.BookingReference ILIKE @SearchPattern OR r.Name ILIKE @SearchPattern OR r.PhoneNumber ILIKE @SearchPattern)
            """;

        var parameters = new
        {
            CenterFilter = req.ServiceCenterId,
            AllowedCenters = allowedCenters,
            StatusFilter = statusFilter,
            EffectiveStatusFilter = effectiveStatusFilter,
            FromDate = fromDate,
            ToDate = toDate,
            Search = search,
            SearchPattern = search is null ? null : $"%{search}%",
            Limit = pageSize,
            Offset = offset
        };

        var sql = $"""
            SELECT COUNT(*)
            FROM public.ServiceBookingRequests r
            LEFT JOIN public.Tickets t ON t.Id = r.LinkedTicketId
            LEFT JOIN public.Statuses ts ON ts.Id = t.StatusId
            {whereSql};

            SELECT r.Id, r.BookingReference, r.ServiceCenterId, sc.Name AS ServiceCenterName,
                   r.Source, r.Name, r.PhoneNumber, r.BicycleType, r.BicycleModel,
                   r.ServicePackageCode, r.ServicePackageName,
                   r.PreferredDate, r.PreferredTime,
                   r.Status AS StoredStatus, r.ConfirmedDate, r.ConfirmedTime,
                   r.LinkedCustomerId, r.LinkedCycleId, r.LinkedAppointmentId, r.LinkedTicketId,
                   ts.Name AS LinkedTicketStatusName, t.IsLocked AS LinkedTicketIsLocked,
                   r.RowVersion, r.CreatedAt, r.UpdatedAt
            FROM public.ServiceBookingRequests r
            INNER JOIN public.ServiceCenters sc ON sc.Id = r.ServiceCenterId
            LEFT JOIN public.Tickets t ON t.Id = r.LinkedTicketId
            LEFT JOIN public.Statuses ts ON ts.Id = t.StatusId
            {whereSql}
            ORDER BY r.CreatedAt DESC, r.Id DESC
            LIMIT @Limit OFFSET @Offset;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, parameters, cancellationToken: ct));
        var total = await multi.ReadSingleAsync<int>();
        var rows = (await multi.ReadAsync<BookingListRow>()).Select(r => new
        {
            r.Id,
            r.BookingReference,
            r.ServiceCenterId,
            r.ServiceCenterName,
            r.Source,
            r.Name,
            r.PhoneNumber,
            r.BicycleType,
            r.BicycleModel,
            r.ServicePackageCode,
            r.ServicePackageName,
            PreferredDate = r.PreferredDate.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            PreferredTime = r.PreferredTime.ToString("HH:mm:ss", CultureInfo.InvariantCulture),
            Status = r.StoredStatus,
            EffectiveStatus = ServiceBookingCatalog.DeriveEffectiveStatus(r.StoredStatus, r.LinkedTicketStatusName, r.LinkedTicketIsLocked),
            ConfirmedDate = r.ConfirmedDate?.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            ConfirmedTime = r.ConfirmedTime?.ToString("HH:mm:ss", CultureInfo.InvariantCulture),
            r.LinkedCustomerId,
            r.LinkedCycleId,
            r.LinkedAppointmentId,
            r.LinkedTicketId,
            r.RowVersion,
            r.CreatedAt,
            r.UpdatedAt
        }).ToList();

        await Send.OkAsync(new { items = rows, page, pageSize, totalCount = total }, ct);
    }

    private sealed class BookingListRow
    {
        public Guid Id { get; set; }
        public string BookingReference { get; set; } = string.Empty;
        public Guid ServiceCenterId { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public string Source { get; set; } = string.Empty;
        public string Name { get; set; } = string.Empty;
        public string PhoneNumber { get; set; } = string.Empty;
        public string BicycleType { get; set; } = string.Empty;
        public string? BicycleModel { get; set; }
        public string ServicePackageCode { get; set; } = string.Empty;
        public string ServicePackageName { get; set; } = string.Empty;
        public DateOnly PreferredDate { get; set; }
        public TimeOnly PreferredTime { get; set; }
        public string StoredStatus { get; set; } = string.Empty;
        public DateOnly? ConfirmedDate { get; set; }
        public TimeOnly? ConfirmedTime { get; set; }
        public Guid? LinkedCustomerId { get; set; }
        public Guid? LinkedCycleId { get; set; }
        public Guid? LinkedAppointmentId { get; set; }
        public Guid? LinkedTicketId { get; set; }
        public string? LinkedTicketStatusName { get; set; }
        public bool? LinkedTicketIsLocked { get; set; }
        public int RowVersion { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
        public DateTimeOffset UpdatedAt { get; set; }
    }
}

// =============================================================================
// 2b. STAFF: GET /api/service-bookings/summary (Admin, Manager — effective counts)
// =============================================================================
public sealed class GetServiceBookingSummaryEndpoint : Endpoint<GetServiceBookingSummaryRequest>
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;

    public GetServiceBookingSummaryEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser)
    {
        _db = db;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/service-bookings/summary");
        Roles("Admin", "Manager");
    }

    public override async Task HandleAsync(GetServiceBookingSummaryRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        Guid[]? allowedCenters = null;
        if (!_currentUser.IsAdmin)
        {
            var ids = await WorkshopScopeHelper.GetUserServiceCenterIdsAsync(conn, null, _currentUser.UserId, ct);
            if (ids.Count == 0)
            {
                await Send.OkAsync(new ServiceBookingSummaryResponse(), ct);
                return;
            }
            allowedCenters = ids.ToArray();
        }

        if (req.ServiceCenterId.HasValue && allowedCenters is not null && !allowedCenters.Contains(req.ServiceCenterId.Value))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Not authorized for the requested service centre.", ct: ct);
            return;
        }

        var search = string.IsNullOrWhiteSpace(req.Search) ? null : req.Search.Trim();
        if (search is { Length: > 100 }) search = search[..100];
        DateOnly? fromDate = ServiceBookingCatalog.TryParseLocalDate(req.FromDate, out var fd) ? fd : null;
        DateOnly? toDate = ServiceBookingCatalog.TryParseLocalDate(req.ToDate, out var td) ? td : null;

        var sql = $"""
            WITH scoped AS (
                SELECT ({ServiceBookingCatalog.EffectiveStatusSqlExpr}) AS EffectiveStatus
                FROM public.ServiceBookingRequests r
                LEFT JOIN public.Tickets t ON t.Id = r.LinkedTicketId
                LEFT JOIN public.Statuses ts ON ts.Id = t.StatusId
                WHERE (@CenterFilter::uuid IS NULL OR r.ServiceCenterId = @CenterFilter::uuid)
                  AND (@AllowedCenters::uuid[] IS NULL OR r.ServiceCenterId = ANY(@AllowedCenters::uuid[]))
                  AND (@FromDate::date IS NULL OR r.PreferredDate >= @FromDate::date)
                  AND (@ToDate::date IS NULL OR r.PreferredDate <= @ToDate::date)
                  AND (@Search::text IS NULL OR r.BookingReference ILIKE @SearchPattern OR r.Name ILIKE @SearchPattern OR r.PhoneNumber ILIKE @SearchPattern)
            )
            SELECT
                COUNT(*)::int AS Total,
                COUNT(*) FILTER (WHERE EffectiveStatus = 'Pending')::int AS Pending,
                COUNT(*) FILTER (WHERE EffectiveStatus = 'Confirmed')::int AS Confirmed,
                COUNT(*) FILTER (WHERE EffectiveStatus = 'In Progress')::int AS InProgress,
                COUNT(*) FILTER (WHERE EffectiveStatus = 'Completed')::int AS Completed,
                COUNT(*) FILTER (WHERE EffectiveStatus = 'Cancelled')::int AS Cancelled
            FROM scoped;
            """;

        var summary = await conn.QuerySingleAsync<ServiceBookingSummaryResponse>(new CommandDefinition(
            sql,
            new
            {
                CenterFilter = req.ServiceCenterId,
                AllowedCenters = allowedCenters,
                FromDate = fromDate,
                ToDate = toDate,
                Search = search,
                SearchPattern = search is null ? null : $"%{search}%"
            },
            cancellationToken: ct));

        await Send.OkAsync(summary, ct);
    }
}

// =============================================================================
// 3. STAFF: GET /api/service-bookings/{id} (Admin, Manager — detail + history)
// =============================================================================
public sealed class GetServiceBookingByIdEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;

    public GetServiceBookingByIdEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser)
    {
        _db = db;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/service-bookings/{id}");
        Roles("Admin", "Manager");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var id = Route<Guid>("id");
        await using var conn = await _db.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT r.*, sc.Name AS ServiceCenterName,
                   ts.Name AS LinkedTicketStatusName, t.IsLocked AS LinkedTicketIsLocked
            FROM public.ServiceBookingRequests r
            INNER JOIN public.ServiceCenters sc ON sc.Id = r.ServiceCenterId
            LEFT JOIN public.Tickets t ON t.Id = r.LinkedTicketId
            LEFT JOIN public.Statuses ts ON ts.Id = t.StatusId
            WHERE r.Id = @Id;

            SELECT Id, EventType, OldStatus, NewStatus, Reason, Details, ActorUserId, ActorRole, CreatedAt
            FROM public.ServiceBookingRequestStatusHistory
            WHERE BookingRequestId = @Id
            ORDER BY CreatedAt ASC, Id ASC;
            """;

        dynamic? row;
        List<dynamic> history;
        using (var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { Id = id }, cancellationToken: ct)))
        {
            row = await multi.ReadSingleOrDefaultAsync<dynamic>();
            history = row is null ? new List<dynamic>() : (await multi.ReadAsync<dynamic>()).ToList();
        }

        if (row is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service booking request not found.", ct: ct);
            return;
        }

        Guid centerId = row.servicecenterid;
        if (!_currentUser.IsAdmin && !await WorkshopScopeHelper.UserHasServiceCenterAsync(conn, null, _currentUser.UserId, centerId, ct))
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service booking request not found.", ct: ct);
            return;
        }

        string storedStatus = row.status;
        string? ticketStatusName = row.linkedticketstatusname;
        bool? ticketLocked = row.linkedticketislocked;

        await Send.OkAsync(new
        {
            id = (Guid)row.id,
            bookingReference = (string)row.bookingreference,
            serviceCenterId = centerId,
            serviceCenterName = (string)row.servicecentername,
            source = (string)row.source,
            name = (string)row.name,
            phoneNumber = (string)row.phonenumber,
            email = (string?)row.email,
            address = (string?)row.address,
            bicycleType = (string)row.bicycletype,
            bicycleModel = (string?)row.bicyclemodel,
            servicePackageCode = (string)row.servicepackagecode,
            servicePackageName = (string)row.servicepackagename,
            preferredDate = ((DateOnly)row.preferreddate).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            preferredTime = ((TimeOnly)row.preferredtime).ToString("HH:mm:ss", CultureInfo.InvariantCulture),
            issueNotes = (string?)row.issuenotes,
            status = storedStatus,
            effectiveStatus = ServiceBookingCatalog.DeriveEffectiveStatus(storedStatus, ticketStatusName, ticketLocked),
            confirmedDate = row.confirmeddate is DateOnly cd ? cd.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : null,
            confirmedTime = row.confirmedtime is TimeOnly ctVal ? ctVal.ToString("HH:mm:ss", CultureInfo.InvariantCulture) : null,
            confirmedBy = (Guid?)row.confirmedby,
            confirmedAt = (DateTimeOffset?)row.confirmedat,
            cancelledBy = (Guid?)row.cancelledby,
            cancelledAt = (DateTimeOffset?)row.cancelledat,
            cancellationReason = (string?)row.cancellationreason,
            linkedCustomerId = (Guid?)row.linkedcustomerid,
            linkedCycleId = (Guid?)row.linkedcycleid,
            linkedAppointmentId = (Guid?)row.linkedappointmentid,
            linkedTicketId = (Guid?)row.linkedticketid,
            rowVersion = (int)row.rowversion,
            createdAt = (DateTimeOffset)row.createdat,
            updatedAt = (DateTimeOffset)row.updatedat,
            history
        }, ct);
    }
}

// =============================================================================
// 4. STAFF: PATCH /api/service-bookings/{id}/status (Confirm / Cancel w/ reason)
// =============================================================================
public sealed class UpdateServiceBookingStatusEndpoint : Endpoint<UpdateServiceBookingStatusRequest>
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;

    public UpdateServiceBookingStatusEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser)
    {
        _db = db;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Patch("/api/service-bookings/{id}/status");
        Roles("Admin", "Manager");
    }

    public override async Task HandleAsync(UpdateServiceBookingStatusRequest req, CancellationToken ct)
    {
        var id = Route<Guid>("id");
        var targetStatus = req.Status?.Trim();
        if (!string.Equals(targetStatus, "Confirmed", StringComparison.OrdinalIgnoreCase) &&
            !string.Equals(targetStatus, "Cancelled", StringComparison.OrdinalIgnoreCase))
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidStatusTransition,
                "Only 'Confirmed' or 'Cancelled' transitions are permitted via this endpoint. Ticket progress is derived from the linked ticket.",
                ct: ct);
            return;
        }

        targetStatus = string.Equals(targetStatus, "Confirmed", StringComparison.OrdinalIgnoreCase) ? "Confirmed" : "Cancelled";

        if (req.ExpectedRowVersion is null or < 1)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "ExpectedRowVersion is required for optimistic concurrency.", ct: ct);
            return;
        }

        string? reason = ServiceBookingCatalog.NormalizeOptional(req.Reason);
        if (targetStatus == "Cancelled")
        {
            if (reason is null)
            {
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "A nonblank cancellation reason is mandatory (D12).", "reason", ErrorCodes.ValidationError, "Cancellation reason required.", ct);
                return;
            }
            if (reason.Length > 500)
            {
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Cancellation reason cannot exceed 500 characters.", "reason", ErrorCodes.ValidationError, "Too long.", ct);
                return;
            }
        }

        DateOnly? confirmedDate = null;
        TimeOnly? confirmedTime = null;
        if (targetStatus == "Confirmed" && (!string.IsNullOrWhiteSpace(req.ConfirmedDate) || !string.IsNullOrWhiteSpace(req.ConfirmedTime)))
        {
            if (!ServiceBookingCatalog.TryParseLocalDate(req.ConfirmedDate, out var cd) ||
                !ServiceBookingCatalog.TryParseLocalTime(req.ConfirmedTime, out var ctVal))
            {
                await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Both ConfirmedDate (YYYY-MM-DD) and ConfirmedTime (HH:mm[:ss]) must be provided together.", ct: ct);
                return;
            }
            confirmedDate = cd;
            confirmedTime = ctVal;
        }

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        await using var tx = await conn.BeginTransactionAsync(ct);

        var row = await conn.QuerySingleOrDefaultAsync<BookingLockRow>(new CommandDefinition("""
            SELECT r.Id, r.ServiceCenterId, r.Status, r.RowVersion, r.PreferredDate, r.PreferredTime,
                   r.LinkedTicketId, t.IsLocked AS TicketIsLocked, ts.Name AS TicketStatusName
            FROM public.ServiceBookingRequests r
            LEFT JOIN public.Tickets t ON t.Id = r.LinkedTicketId
            LEFT JOIN public.Statuses ts ON ts.Id = t.StatusId
            WHERE r.Id = @Id
            FOR UPDATE OF r;
            """, new { Id = id }, transaction: tx, cancellationToken: ct));

        if (row is null)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service booking request not found.", ct: ct);
            return;
        }

        if (!_currentUser.IsAdmin && !await WorkshopScopeHelper.UserHasServiceCenterAsync(conn, tx, _currentUser.UserId, row.ServiceCenterId, ct))
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service booking request not found.", ct: ct);
            return;
        }

        if (row.RowVersion != req.ExpectedRowVersion.Value)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, "Booking request was modified by another user. Refresh and retry.", ct: ct);
            return;
        }

        if (row.Status == "Cancelled")
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.InvalidStatusTransition, "Cancelled booking requests cannot be modified or reopened.", ct: ct);
            return;
        }

        if (targetStatus == "Confirmed" && row.Status != "Pending")
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.InvalidStatusTransition, $"Cannot confirm booking from status '{row.Status}'.", ct: ct);
            return;
        }

        if (targetStatus == "Cancelled" && row.LinkedTicketId.HasValue &&
            !string.Equals(row.TicketStatusName, "Cancelled", StringComparison.OrdinalIgnoreCase))
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(
                StatusCodes.Status409Conflict,
                ErrorCodes.InvalidStatusTransition,
                "Cannot cancel booking while a linked service ticket is active or completed. Handle the ticket through its lifecycle first.",
                ct: ct);
            return;
        }

        var actorRole = _currentUser.IsAdmin ? "Admin" : "Manager";
        if (targetStatus == "Confirmed")
        {
            var finalDate = confirmedDate ?? row.PreferredDate;
            var finalTime = confirmedTime ?? row.PreferredTime;
            await conn.ExecuteAsync(new CommandDefinition("""
                UPDATE public.ServiceBookingRequests
                SET Status = 'Confirmed',
                    ConfirmedDate = @ConfirmedDate,
                    ConfirmedTime = @ConfirmedTime,
                    ConfirmedBy = @ActorId,
                    ConfirmedAt = NOW(),
                    RowVersion = RowVersion + 1,
                    UpdatedAt = NOW()
                WHERE Id = @Id;
                """,
                new { Id = id, ConfirmedDate = finalDate, ConfirmedTime = finalTime.ToTimeSpan(), ActorId = _currentUser.UserId },
                transaction: tx, cancellationToken: ct));

            await conn.ExecuteAsync(new CommandDefinition("""
                INSERT INTO public.ServiceBookingRequestStatusHistory
                    (BookingRequestId, EventType, OldStatus, NewStatus, Details, ActorUserId, ActorRole)
                VALUES
                    (@Id, 'Confirmed', @OldStatus, 'Confirmed', @Details, @ActorId, @ActorRole);
                """,
                new
                {
                    Id = id,
                    OldStatus = row.Status,
                    Details = $"Manually confirmed for {finalDate:yyyy-MM-dd} {finalTime:HH:mm}.",
                    ActorId = _currentUser.UserId,
                    ActorRole = actorRole
                },
                transaction: tx, cancellationToken: ct));
        }
        else
        {
            await conn.ExecuteAsync(new CommandDefinition("""
                UPDATE public.ServiceBookingRequests
                SET Status = 'Cancelled',
                    CancelledBy = @ActorId,
                    CancelledAt = NOW(),
                    CancellationReason = @Reason,
                    RowVersion = RowVersion + 1,
                    UpdatedAt = NOW()
                WHERE Id = @Id;
                """,
                new { Id = id, ActorId = _currentUser.UserId, Reason = reason },
                transaction: tx, cancellationToken: ct));

            await conn.ExecuteAsync(new CommandDefinition("""
                INSERT INTO public.ServiceBookingRequestStatusHistory
                    (BookingRequestId, EventType, OldStatus, NewStatus, Reason, ActorUserId, ActorRole)
                VALUES
                    (@Id, 'Cancelled', @OldStatus, 'Cancelled', @Reason, @ActorId, @ActorRole);
                """,
                new { Id = id, OldStatus = row.Status, Reason = reason, ActorId = _currentUser.UserId, ActorRole = actorRole },
                transaction: tx, cancellationToken: ct));
        }

        await tx.CommitAsync(ct);
        await Send.OkAsync(new { id, status = targetStatus, rowVersion = row.RowVersion + 1 }, ct);
    }

    private sealed class BookingLockRow
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string Status { get; set; } = string.Empty;
        public int RowVersion { get; set; }
        public DateOnly PreferredDate { get; set; }
        public TimeOnly PreferredTime { get; set; }
        public Guid? LinkedTicketId { get; set; }
        public bool? TicketIsLocked { get; set; }
        public string? TicketStatusName { get; set; }
    }
}

// =============================================================================
// 5. STAFF: POST /api/service-bookings/{id}/link (Explicit verified entity link)
// =============================================================================
public sealed class LinkServiceBookingEntitiesEndpoint : Endpoint<LinkServiceBookingEntitiesRequest>
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;

    public LinkServiceBookingEntitiesEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser)
    {
        _db = db;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Post("/api/service-bookings/{id}/link");
        Roles("Admin", "Manager");
    }

    public override async Task HandleAsync(LinkServiceBookingEntitiesRequest req, CancellationToken ct)
    {
        var id = Route<Guid>("id");
        if (req.ExpectedRowVersion is null or < 1)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "ExpectedRowVersion is required.", ct: ct);
            return;
        }

        if (!req.CustomerId.HasValue && !req.CycleId.HasValue && !req.AppointmentId.HasValue && !req.TicketId.HasValue)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Provide at least one entity ID to link.", ct: ct);
            return;
        }

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        await using var tx = await conn.BeginTransactionAsync(ct);

        var row = await conn.QuerySingleOrDefaultAsync<BookingLinkRow>(new CommandDefinition("""
            SELECT Id, ServiceCenterId, Status, RowVersion,
                   LinkedCustomerId, LinkedCycleId, LinkedAppointmentId, LinkedTicketId
            FROM public.ServiceBookingRequests
            WHERE Id = @Id
            FOR UPDATE;
            """, new { Id = id }, transaction: tx, cancellationToken: ct));

        if (row is null)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service booking request not found.", ct: ct);
            return;
        }

        if (!_currentUser.IsAdmin && !await WorkshopScopeHelper.UserHasServiceCenterAsync(conn, tx, _currentUser.UserId, row.ServiceCenterId, ct))
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service booking request not found.", ct: ct);
            return;
        }

        if (row.RowVersion != req.ExpectedRowVersion.Value)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, "Booking request was modified by another user. Refresh and retry.", ct: ct);
            return;
        }

        if (row.Status == "Cancelled")
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.InvalidStatusTransition, "Cannot link operational records to a cancelled booking.", ct: ct);
            return;
        }

        var nextCust = row.LinkedCustomerId;
        var nextCycle = row.LinkedCycleId;
        var nextAppt = row.LinkedAppointmentId;
        var nextTicket = row.LinkedTicketId;
        var events = new List<(string EventType, string Details)>();

        // Refuse silent replacement of already-linked distinct IDs
        if (req.CustomerId.HasValue)
        {
            if (row.LinkedCustomerId.HasValue && row.LinkedCustomerId != req.CustomerId)
            { await SendConflictAsync(tx, "Booking is already linked to a different customer.", ct); return; }
            var custOk = await conn.QuerySingleAsync<bool>(new CommandDefinition(
                "SELECT EXISTS (SELECT 1 FROM public.CustomerProfiles WHERE Id = @Id AND IsActive = TRUE AND DeletedAt IS NULL);",
                new { Id = req.CustomerId.Value }, transaction: tx, cancellationToken: ct));
            if (!custOk) { await SendNotFoundTargetAsync(tx, "Customer not found or inactive.", ct); return; }
            if (!row.LinkedCustomerId.HasValue) { nextCust = req.CustomerId.Value; events.Add(("LinkedCustomer", $"Linked customer {nextCust}.")); }
        }

        if (req.CycleId.HasValue)
        {
            if (row.LinkedCycleId.HasValue && row.LinkedCycleId != req.CycleId)
            { await SendConflictAsync(tx, "Booking is already linked to a different bicycle.", ct); return; }
            var cyc = await conn.QuerySingleOrDefaultAsync<(Guid CustomerId, bool IsActive)?>(new CommandDefinition(
                "SELECT CustomerId, IsActive FROM public.Cycles WHERE Id = @Id AND DeletedAt IS NULL;",
                new { Id = req.CycleId.Value }, transaction: tx, cancellationToken: ct));
            if (cyc is null || !cyc.Value.IsActive) { await SendNotFoundTargetAsync(tx, "Bicycle not found or inactive.", ct); return; }
            if (nextCust.HasValue && cyc.Value.CustomerId != nextCust.Value)
            { await SendConflictAsync(tx, "Selected bicycle does not belong to the linked customer.", ct); return; }
            if (!nextCust.HasValue) nextCust = cyc.Value.CustomerId;
            if (!row.LinkedCycleId.HasValue) { nextCycle = req.CycleId.Value; events.Add(("LinkedCycle", $"Linked bicycle {nextCycle}.")); }
        }

        if (req.AppointmentId.HasValue)
        {
            if (row.LinkedAppointmentId.HasValue && row.LinkedAppointmentId != req.AppointmentId)
            { await SendConflictAsync(tx, "Booking is already linked to a different appointment.", ct); return; }
            var appt = await conn.QuerySingleOrDefaultAsync<(Guid ServiceCenterId, Guid CustomerId, Guid? CycleId)?>(new CommandDefinition(
                "SELECT ServiceCenterId, CustomerId, CycleId FROM public.Appointments WHERE Id = @Id AND DeletedAt IS NULL;",
                new { Id = req.AppointmentId.Value }, transaction: tx, cancellationToken: ct));
            if (appt is null) { await SendNotFoundTargetAsync(tx, "Appointment not found.", ct); return; }
            if (appt.Value.ServiceCenterId != row.ServiceCenterId)
            { await SendConflictAsync(tx, "Appointment belongs to a different service centre.", ct); return; }
            if (nextCust.HasValue && appt.Value.CustomerId != nextCust.Value)
            { await SendConflictAsync(tx, "Appointment belongs to a different customer.", ct); return; }
            if (nextCycle.HasValue && appt.Value.CycleId.HasValue && appt.Value.CycleId != nextCycle.Value)
            { await SendConflictAsync(tx, "Appointment references a different bicycle.", ct); return; }
            if (!row.LinkedAppointmentId.HasValue) { nextAppt = req.AppointmentId.Value; events.Add(("LinkedAppointment", $"Linked appointment {nextAppt}.")); }
        }

        if (req.TicketId.HasValue)
        {
            if (row.LinkedTicketId.HasValue && row.LinkedTicketId != req.TicketId)
            { await SendConflictAsync(tx, "Booking is already linked to a different ticket.", ct); return; }
            var tkt = await conn.QuerySingleOrDefaultAsync<(Guid ServiceCenterId, Guid CustomerId, Guid CycleId)?>(new CommandDefinition(
                "SELECT ServiceCenterId, CustomerId, CycleId FROM public.Tickets WHERE Id = @Id AND DeletedAt IS NULL;",
                new { Id = req.TicketId.Value }, transaction: tx, cancellationToken: ct));
            if (tkt is null) { await SendNotFoundTargetAsync(tx, "Service ticket not found.", ct); return; }
            if (tkt.Value.ServiceCenterId != row.ServiceCenterId)
            { await SendConflictAsync(tx, "Service ticket belongs to a different service centre.", ct); return; }
            if (nextCust.HasValue && tkt.Value.CustomerId != nextCust.Value)
            { await SendConflictAsync(tx, "Service ticket belongs to a different customer.", ct); return; }
            if (nextCycle.HasValue && tkt.Value.CycleId != nextCycle.Value)
            { await SendConflictAsync(tx, "Service ticket references a different bicycle.", ct); return; }
            if (!row.LinkedTicketId.HasValue) { nextTicket = req.TicketId.Value; events.Add(("LinkedTicket", $"Linked ticket {nextTicket}.")); }
        }

        if (events.Count == 0)
        {
            await tx.CommitAsync(ct);
            await Send.OkAsync(new { id, rowVersion = row.RowVersion, idempotentReplay = true }, ct);
            return;
        }

        try
        {
            await conn.ExecuteAsync(new CommandDefinition("""
                UPDATE public.ServiceBookingRequests
                SET LinkedCustomerId = @Cust,
                    LinkedCycleId = @Cycle,
                    LinkedAppointmentId = @Appt,
                    LinkedTicketId = @Ticket,
                    RowVersion = RowVersion + 1,
                    UpdatedAt = NOW()
                WHERE Id = @Id;
                """,
                new { Id = id, Cust = nextCust, Cycle = nextCycle, Appt = nextAppt, Ticket = nextTicket },
                transaction: tx, cancellationToken: ct));

            var actorRole = _currentUser.IsAdmin ? "Admin" : "Manager";
            foreach (var ev in events)
            {
                await conn.ExecuteAsync(new CommandDefinition("""
                    INSERT INTO public.ServiceBookingRequestStatusHistory
                        (BookingRequestId, EventType, OldStatus, NewStatus, Details, ActorUserId, ActorRole)
                    VALUES
                        (@Id, @EventType, @Status, @Status, @Details, @ActorId, @ActorRole);
                    """,
                    new { Id = id, ev.EventType, row.Status, ev.Details, ActorId = _currentUser.UserId, ActorRole = actorRole },
                    transaction: tx, cancellationToken: ct));
            }

            await tx.CommitAsync(ct);
            await Send.OkAsync(new
            {
                id,
                linkedCustomerId = nextCust,
                linkedCycleId = nextCycle,
                linkedAppointmentId = nextAppt,
                linkedTicketId = nextTicket,
                rowVersion = row.RowVersion + 1
            }, ct);
        }
        catch (PostgresException pgEx) when (pgEx.SqlState == "23505")
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, "Target appointment or ticket is already linked to another booking.", ct: ct);
        }
    }

    private async Task SendConflictAsync(NpgsqlTransaction tx, string message, CancellationToken ct)
    {
        await tx.RollbackAsync(ct);
        await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, message, ct: ct);
    }

    private async Task SendNotFoundTargetAsync(NpgsqlTransaction tx, string message, CancellationToken ct)
    {
        await tx.RollbackAsync(ct);
        await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, message, ct: ct);
    }

    private sealed class BookingLinkRow
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string Status { get; set; } = string.Empty;
        public int RowVersion { get; set; }
        public Guid? LinkedCustomerId { get; set; }
        public Guid? LinkedCycleId { get; set; }
        public Guid? LinkedAppointmentId { get; set; }
        public Guid? LinkedTicketId { get; set; }
    }
}

// =============================================================================
// DTOs
// =============================================================================
public sealed class CreateServiceBookingRequest
{
    public string Name { get; set; } = string.Empty;
    public string PhoneNumber { get; set; } = string.Empty;
    public string BicycleType { get; set; } = string.Empty;
    public string ServicePackageCode { get; set; } = string.Empty;
    public string PreferredDate { get; set; } = string.Empty;
    public string PreferredTime { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? Address { get; set; }
    public string? BicycleModel { get; set; }
    public string? IssueNotes { get; set; }
}

public sealed class CreateServiceBookingResponse
{
    public string BookingReference { get; set; } = string.Empty;
    public string Status { get; set; } = "Pending";
    public string Message { get; set; } = string.Empty;
}

public sealed class GetServiceBookingsRequest
{
    public int? Page { get; set; }
    public int? PageSize { get; set; }
    public string? Status { get; set; }
    public string? EffectiveStatus { get; set; }
    public Guid? ServiceCenterId { get; set; }
    public string? FromDate { get; set; }
    public string? ToDate { get; set; }
    public string? Search { get; set; }
}

public sealed class GetServiceBookingSummaryRequest
{
    public Guid? ServiceCenterId { get; set; }
    public string? FromDate { get; set; }
    public string? ToDate { get; set; }
    public string? Search { get; set; }
}

public sealed class ServiceBookingSummaryResponse
{
    public int Total { get; set; }
    public int Pending { get; set; }
    public int Confirmed { get; set; }
    public int InProgress { get; set; }
    public int Completed { get; set; }
    public int Cancelled { get; set; }
}

public sealed class UpdateServiceBookingStatusRequest
{
    public string Status { get; set; } = string.Empty;
    public int? ExpectedRowVersion { get; set; }
    public string? ConfirmedDate { get; set; }
    public string? ConfirmedTime { get; set; }
    public string? Reason { get; set; }
}

public sealed class LinkServiceBookingEntitiesRequest
{
    public int? ExpectedRowVersion { get; set; }
    public Guid? CustomerId { get; set; }
    public Guid? CycleId { get; set; }
    public Guid? AppointmentId { get; set; }
    public Guid? TicketId { get; set; }
}
