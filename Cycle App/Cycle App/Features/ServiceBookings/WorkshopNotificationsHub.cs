using System.Collections.Concurrent;
using System.Globalization;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace CycleMaintenance.Features.ServiceBookings;

public sealed record NewServiceBookingStaffEvent(
    string EventId,
    string Type,
    DateTimeOffset OccurredAt,
    string Message);

public sealed record NewServiceBookingManagementEvent(
    string EventId,
    string Type,
    DateTimeOffset OccurredAt,
    string Message,
    string BookingReference,
    Guid BookingId);

/// <summary>
/// Minimal non-sensitive per-connection authorization metadata (Launch 07.1).
/// Never stores raw bearer tokens, PII, or booking payloads.
/// </summary>
public sealed record TrackedWorkshopConnection(
    string ConnectionId,
    Guid UserId,
    int TokenVersion,
    DateTimeOffset ExpiresAtUtc,
    IReadOnlySet<string> JwtRoles);

/// <summary>
/// Thread-safe, process-local registry of currently connected workshop staff SignalR connections.
/// Used strictly for dispatch-time canonical DB revalidation (never as sole authorization authority).
/// </summary>
public sealed class WorkshopConnectionRegistry
{
    private readonly ConcurrentDictionary<string, TrackedWorkshopConnection> _connections = new(StringComparer.Ordinal);

    public int Count => _connections.Count;

    public void Register(TrackedWorkshopConnection connection)
    {
        _connections[connection.ConnectionId] = connection;
    }

    public void Remove(string connectionId)
    {
        _connections.TryRemove(connectionId, out _);
    }

    public IReadOnlyList<TrackedWorkshopConnection> Snapshot() => _connections.Values.ToArray();
}

public interface IServiceBookingLiveNotifier
{
    Task NotifyNewBookingCreatedAsync(
        Guid serviceCenterId,
        Guid bookingId,
        string bookingReference,
        DateTimeOffset occurredAt,
        CancellationToken ct = default);
}

public sealed class SignalRServiceBookingLiveNotifier : IServiceBookingLiveNotifier
{
    private readonly IHubContext<WorkshopNotificationsHub> _hubContext;
    private readonly WorkshopConnectionRegistry _registry;
    private readonly IDbConnectionFactory _db;
    private readonly TimeProvider _timeProvider;
    private readonly ILogger<SignalRServiceBookingLiveNotifier> _logger;

    public SignalRServiceBookingLiveNotifier(
        IHubContext<WorkshopNotificationsHub> hubContext,
        WorkshopConnectionRegistry registry,
        IDbConnectionFactory db,
        TimeProvider timeProvider,
        ILogger<SignalRServiceBookingLiveNotifier> logger)
    {
        _hubContext = hubContext;
        _registry = registry;
        _db = db;
        _timeProvider = timeProvider;
        _logger = logger;
    }

    public async Task NotifyNewBookingCreatedAsync(
        Guid serviceCenterId,
        Guid bookingId,
        string bookingReference,
        DateTimeOffset occurredAt,
        CancellationToken ct = default)
    {
        var snapshot = _registry.Snapshot();
        if (snapshot.Count == 0)
            return;

        using var timeoutCts = new CancellationTokenSource(TimeSpan.FromSeconds(3));
        var nowUtc = _timeProvider.GetUtcNow();

        // 1. Prune expired connections immediately before hitting DB (ClockSkew = Zero per Program.cs).
        var candidates = new List<TrackedWorkshopConnection>(snapshot.Count);
        foreach (var entry in snapshot)
        {
            if (entry.ExpiresAtUtc <= nowUtc)
            {
                _registry.Remove(entry.ConnectionId);
                continue;
            }
            candidates.Add(entry);
        }

        if (candidates.Count == 0)
            return;

        // 2. Batch canonical DB revalidation across all distinct candidate user IDs (no N+1 per connection).
        var distinctUserIds = candidates.Select(c => c.UserId).Distinct().ToArray();
        Dictionary<Guid, UserAuthSnapshot> dbUsers;
        Dictionary<Guid, HashSet<string>> dbRolesByUser;
        Dictionary<Guid, HashSet<Guid>> dbCentersByUser;
        bool centerIsActive;

        try
        {
            await using var conn = await _db.CreateOpenConnectionAsync(timeoutCts.Token);

            const string sql = """
                SELECT IsActive
                FROM public.ServiceCenters
                WHERE Id = @CenterId;

                SELECT Id, IsActive, DeletedAt, TokenVersion
                FROM public.Users
                WHERE Id = ANY(@UserIds);

                SELECT ur.UserId, r.Name AS RoleName
                FROM public.UserRoles ur
                INNER JOIN public.Roles r ON r.Id = ur.RoleId
                WHERE ur.UserId = ANY(@UserIds)
                  AND r.IsActive = TRUE;

                SELECT UserId, ServiceCenterId
                FROM public.UserServiceCenters
                WHERE UserId = ANY(@UserIds)
                  AND ServiceCenterId = @CenterId;
                """;

            using var multi = await conn.QueryMultipleAsync(new CommandDefinition(
                sql,
                new { CenterId = serviceCenterId, UserIds = distinctUserIds },
                cancellationToken: timeoutCts.Token));

            centerIsActive = await multi.ReadSingleOrDefaultAsync<bool?>() == true;
            if (!centerIsActive)
                return;

            dbUsers = (await multi.ReadAsync<UserAuthSnapshot>()).ToDictionary(u => u.Id);

            dbRolesByUser = new Dictionary<Guid, HashSet<string>>();
            foreach (var row in await multi.ReadAsync<UserRoleRow>())
            {
                if (string.IsNullOrWhiteSpace(row.RoleName)) continue;
                if (!dbRolesByUser.TryGetValue(row.UserId, out var set))
                {
                    set = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                    dbRolesByUser[row.UserId] = set;
                }
                set.Add(row.RoleName.Trim());
            }

            dbCentersByUser = new Dictionary<Guid, HashSet<Guid>>();
            foreach (var row in await multi.ReadAsync<UserCenterRow>())
            {
                if (!dbCentersByUser.TryGetValue(row.UserId, out var set))
                {
                    set = new HashSet<Guid>();
                    dbCentersByUser[row.UserId] = set;
                }
                set.Add(row.ServiceCenterId);
            }
        }
        catch (Exception ex)
        {
            // Fail closed on DB/revalidation failure: zero unvalidated broadcasts, booking stays durable.
            _logger.LogWarning(
                ex,
                "Fail-closed SignalR revalidation error; skipped live dispatch | Ref={BookingReference} Center={CenterId}",
                bookingReference,
                serviceCenterId);
            return;
        }

        // 3. Revalidate EVERY connection independently (handles multi-tab old vs current TokenVersion).
        var mgmtConnectionIds = new List<string>();
        var staffConnectionIds = new List<string>();

        foreach (var entry in candidates)
        {
            if (!dbUsers.TryGetValue(entry.UserId, out var user) ||
                !user.IsActive ||
                user.DeletedAt.HasValue ||
                user.TokenVersion != entry.TokenVersion)
            {
                _registry.Remove(entry.ConnectionId);
                continue;
            }

            if (!dbRolesByUser.TryGetValue(entry.UserId, out var currentRoles) || currentRoles.Count == 0)
            {
                _registry.Remove(entry.ConnectionId);
                continue;
            }

            // Require exact match between token roles and current active DB roles (blocks both demotion & stale elevation).
            if (!currentRoles.SetEquals(entry.JwtRoles))
            {
                _registry.Remove(entry.ConnectionId);
                continue;
            }

            var isAdmin = currentRoles.Contains("Admin");
            var isManager = currentRoles.Contains("Manager");
            var isOtherStaff = currentRoles.Contains("Technician") || currentRoles.Contains("Employee");

            if (!isAdmin && !isManager && !isOtherStaff)
            {
                _registry.Remove(entry.ConnectionId);
                continue;
            }

            // Authorize center scope strictly from current DB state (Admin sees active centers; others require membership).
            var hasCenterAccess = isAdmin || (dbCentersByUser.TryGetValue(entry.UserId, out var centers) && centers.Contains(serviceCenterId));
            if (!hasCenterAccess)
            {
                continue;
            }

            if (isAdmin || isManager)
                mgmtConnectionIds.Add(entry.ConnectionId);
            else
                staffConnectionIds.Add(entry.ConnectionId);
        }

        if (mgmtConnectionIds.Count == 0 && staffConnectionIds.Count == 0)
            return;

        // 4. Stable opaque event ID per newly created booking (never derived from PII or idempotency key).
        var eventId = Guid.NewGuid().ToString("N");
        var mgmtEvent = new NewServiceBookingManagementEvent(
            eventId,
            "new-booking",
            occurredAt,
            "New service booking received.",
            bookingReference,
            bookingId);
        var staffEvent = new NewServiceBookingStaffEvent(
            eventId,
            "new-booking",
            occurredAt,
            "New service booking received.");

        try
        {
            var tasks = new List<Task>(2);
            if (mgmtConnectionIds.Count > 0)
            {
                tasks.Add(_hubContext.Clients
                    .Clients(mgmtConnectionIds)
                    .SendAsync("NewServiceBooking", mgmtEvent, timeoutCts.Token));
            }
            if (staffConnectionIds.Count > 0)
            {
                tasks.Add(_hubContext.Clients
                    .Clients(staffConnectionIds)
                    .SendAsync("NewServiceBooking", staffEvent, timeoutCts.Token));
            }
            await Task.WhenAll(tasks);
        }
        catch (Exception ex)
        {
            // Best-effort post-commit notification: never fail or roll back an already committed booking.
            _logger.LogWarning(
                ex,
                "Live SignalR notification failed after booking commit | Ref={BookingReference} Center={CenterId}",
                bookingReference,
                serviceCenterId);
        }
    }

    private sealed class UserAuthSnapshot
    {
        public Guid Id { get; set; }
        public bool IsActive { get; set; }
        public DateTime? DeletedAt { get; set; }
        public int TokenVersion { get; set; }
    }

    private sealed class UserRoleRow
    {
        public Guid UserId { get; set; }
        public string RoleName { get; set; } = string.Empty;
    }

    private sealed class UserCenterRow
    {
        public Guid UserId { get; set; }
        public Guid ServiceCenterId { get; set; }
    }
}

/// <summary>
/// Authenticated workshop-staff-only live notification hub (Launch 06 / Launch 07.1 / D07).
/// Registers minimal server-controlled connection metadata; all dispatches revalidate current DB authority.
/// Exposes zero client-callable join, subscribe, or broadcast methods.
/// </summary>
[Authorize(Policy = "WorkshopStaffNotifications")]
public sealed class WorkshopNotificationsHub : Hub
{
    private readonly IDbConnectionFactory _db;
    private readonly WorkshopConnectionRegistry _registry;

    public WorkshopNotificationsHub(IDbConnectionFactory db, WorkshopConnectionRegistry registry)
    {
        _db = db;
        _registry = registry;
    }

    public static string ManagementGroup(Guid serviceCenterId) => $"center:{serviceCenterId:N}:mgmt";
    public static string StaffGroup(Guid serviceCenterId) => $"center:{serviceCenterId:N}:staff";

    public override async Task OnConnectedAsync()
    {
        var user = Context.User;
        if (user is null || user.Identity?.IsAuthenticated != true)
        {
            Context.Abort();
            return;
        }

        // Strict isolation: reject customer tokens even if somehow matched by policy.
        if (string.Equals(user.FindFirst("token_scope")?.Value, "customer", StringComparison.OrdinalIgnoreCase))
        {
            Context.Abort();
            return;
        }

        var sub = user.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? user.FindFirst(JwtRegisteredClaimNames.Sub)?.Value;
        if (!Guid.TryParse(sub, out var userId) || userId == Guid.Empty)
        {
            Context.Abort();
            return;
        }

        var verRaw = user.FindFirst("ver")?.Value;
        if (!int.TryParse(verRaw, NumberStyles.None, CultureInfo.InvariantCulture, out var tokenVersion) || tokenVersion < 1)
        {
            Context.Abort();
            return;
        }

        var expRaw = user.FindFirst(JwtRegisteredClaimNames.Exp)?.Value;
        if (!long.TryParse(expRaw, NumberStyles.Integer, CultureInfo.InvariantCulture, out var expUnix))
        {
            Context.Abort();
            return;
        }
        var expiresAtUtc = DateTimeOffset.FromUnixTimeSeconds(expUnix);

        var roles = user.FindAll(ClaimTypes.Role)
            .Select(c => c.Value.Trim())
            .Where(v => v.Length > 0)
            .ToHashSet(StringComparer.OrdinalIgnoreCase);

        var isAdmin = roles.Contains("Admin");
        var isManager = roles.Contains("Manager");
        var isOtherStaff = roles.Contains("Technician") || roles.Contains("Employee");

        if (!isAdmin && !isManager && !isOtherStaff)
        {
            Context.Abort();
            return;
        }

        await using var conn = await _db.CreateOpenConnectionAsync(Context.ConnectionAborted);

        var hasCenter = isAdmin
            ? await conn.QuerySingleAsync<bool>(new CommandDefinition(
                "SELECT EXISTS (SELECT 1 FROM public.ServiceCenters WHERE IsActive = TRUE);",
                cancellationToken: Context.ConnectionAborted))
            : (await WorkshopScopeHelper.GetUserServiceCenterIdsAsync(
                conn, null, userId, Context.ConnectionAborted)).Count > 0;

        if (!hasCenter)
        {
            Context.Abort();
            return;
        }

        _registry.Register(new TrackedWorkshopConnection(
            Context.ConnectionId,
            userId,
            tokenVersion,
            expiresAtUtc,
            roles));

        await base.OnConnectedAsync();
    }

    public override Task OnDisconnectedAsync(Exception? exception)
    {
        _registry.Remove(Context.ConnectionId);
        return base.OnDisconnectedAsync(exception);
    }
}
