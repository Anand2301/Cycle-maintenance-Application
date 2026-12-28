using System.Collections.Concurrent;
using Cycle_App.Data;
using CycleMaintenance.Features.ServiceBookings;
using Dapper;
using Microsoft.AspNetCore.SignalR;
using Microsoft.Extensions.Logging.Abstractions;
using Npgsql;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Launch071ActiveSignalRSecurityTests
{
    private sealed class FixedTimeProvider(DateTimeOffset utcNow) : TimeProvider
    {
        public override DateTimeOffset GetUtcNow() => utcNow;
    }

    private sealed class RecordingClientProxy : IClientProxy
    {
        private readonly IReadOnlyList<string> _targets;
        private readonly ConcurrentQueue<(IReadOnlyList<string> Targets, string Method, object? Payload)> _sent;

        public RecordingClientProxy(
            IReadOnlyList<string> targets,
            ConcurrentQueue<(IReadOnlyList<string> Targets, string Method, object? Payload)> sent)
        {
            _targets = targets;
            _sent = sent;
        }

        public Task SendCoreAsync(string method, object?[] args, CancellationToken cancellationToken = default)
        {
            _sent.Enqueue((_targets, method, args.FirstOrDefault()));
            return Task.CompletedTask;
        }
    }

    private sealed class RecordingHubClients : IHubClients
    {
        public ConcurrentQueue<(IReadOnlyList<string> Targets, string Method, object? Payload)> Sent { get; } = new();

        public IClientProxy All => throw new InvalidOperationException("Must NOT broadcast via Clients.All!");
        public IClientProxy AllExcept(IReadOnlyList<string> excludedConnectionIds) => throw new NotSupportedException();
        public IClientProxy Client(string connectionId) => new RecordingClientProxy([connectionId], Sent);
        public IClientProxy Clients(IReadOnlyList<string> connectionIds) => new RecordingClientProxy(connectionIds.ToArray(), Sent);
        public IClientProxy Group(string groupName) => throw new InvalidOperationException("Must NOT broadcast via static Groups!");
        public IClientProxy GroupExcept(string groupName, IReadOnlyList<string> excludedConnectionIds) => throw new NotSupportedException();
        public IClientProxy Groups(IReadOnlyList<string> groupNames) => throw new NotSupportedException();
        public IClientProxy User(string userId) => throw new InvalidOperationException("Must NOT broadcast via Clients.User!");
        public IClientProxy Users(IReadOnlyList<string> userIds) => throw new NotSupportedException();
    }

    private sealed class RecordingHubContext : IHubContext<WorkshopNotificationsHub>
    {
        public RecordingHubClients RecordingClients { get; } = new();
        public IHubClients Clients => RecordingClients;
        public IGroupManager Groups => throw new NotSupportedException();
    }

    private sealed class TestDbFactory(string cs) : IDbConnectionFactory
    {
        public System.Data.IDbConnection CreateConnection() => new NpgsqlConnection(cs);

        public async Task<NpgsqlConnection> CreateOpenConnectionAsync(CancellationToken ct = default)
        {
            var c = new NpgsqlConnection(cs);
            await c.OpenAsync(ct);
            return c;
        }
    }

    private sealed class FailingDbFactory : IDbConnectionFactory
    {
        public System.Data.IDbConnection CreateConnection() =>
            throw new InvalidOperationException("Simulated DB outage during SignalR revalidation.");

        public Task<NpgsqlConnection> CreateOpenConnectionAsync(CancellationToken ct = default) =>
            throw new InvalidOperationException("Simulated DB outage during SignalR revalidation.");
    }

    [Fact]
    public async Task DispatchTimeRevalidation_EnforcesDeactivation_TokenVersion_Expiry_RoleAndCenter_MultiTab_AndFailClosed()
    {
        var cs = TestEnvironmentHelper.LoadTestConnectionString();
        await using var conn = new NpgsqlConnection(cs);
        await conn.OpenAsync();

        var mainCenter = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'MAIN';");
        var otherCenter = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.ServiceCenters WHERE Code = 'TEST_SECONDARY';");
        var adminRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Admin';");
        var mgrRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Manager';");
        var techRole = await conn.QuerySingleAsync<Guid>("SELECT Id FROM public.Roles WHERE Name = 'Technician';");

        async Task<Guid> CreateUserAsync(Guid roleId, Guid centerId, string tag)
        {
            var uid = Guid.NewGuid();
            await conn.ExecuteAsync("""
                INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
                VALUES (@Id, 'Sec', @Tag, @Email, @Phone, '!LOCKED!', 'Staff', TRUE, 1);
                INSERT INTO public.UserRoles (UserId, RoleId) VALUES (@Id, @RoleId);
                INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (@Id, @CenterId, TRUE);
                """, new { Id = uid, Tag = tag, Email = $"sec.{uid:N}@example.com", Phone = $"+9198{Random.Shared.Next(10000000, 99999999)}", RoleId = roleId, CenterId = centerId });
            return uid;
        }

        var validAdmin = await CreateUserAsync(adminRole, mainCenter, "ValidAdmin");
        var validTech = await CreateUserAsync(techRole, mainCenter, "ValidTech");
        var otherCenterMgr = await CreateUserAsync(mgrRole, otherCenter, "OtherMgr");
        var deactMgr = await CreateUserAsync(mgrRole, mainCenter, "DeactMgr");
        var revokedMgr = await CreateUserAsync(mgrRole, mainCenter, "RevokedMgr");
        var expiredMgr = await CreateUserAsync(mgrRole, mainCenter, "ExpiredMgr");
        var demotedMgr = await CreateUserAsync(mgrRole, mainCenter, "DemotedMgr");
        var elevatedTech = await CreateUserAsync(techRole, mainCenter, "ElevatedTech");
        var removedCenterMgr = await CreateUserAsync(mgrRole, mainCenter, "RemovedCenterMgr");
        var multiTabUser = await CreateUserAsync(mgrRole, mainCenter, "MultiTabMgr");

        var now = new DateTimeOffset(2027, 1, 1, 10, 0, 0, TimeSpan.Zero);
        var registry = new WorkshopConnectionRegistry();

        registry.Register(new("conn-admin", validAdmin, 1, now.AddMinutes(30), new HashSet<string>(["Admin"], StringComparer.OrdinalIgnoreCase)));
        registry.Register(new("conn-tech", validTech, 1, now.AddMinutes(30), new HashSet<string>(["Technician"], StringComparer.OrdinalIgnoreCase)));
        registry.Register(new("conn-other-center", otherCenterMgr, 1, now.AddMinutes(30), new HashSet<string>(["Manager"], StringComparer.OrdinalIgnoreCase)));
        registry.Register(new("conn-deact", deactMgr, 1, now.AddMinutes(30), new HashSet<string>(["Manager"], StringComparer.OrdinalIgnoreCase)));
        registry.Register(new("conn-revoked", revokedMgr, 1, now.AddMinutes(30), new HashSet<string>(["Manager"], StringComparer.OrdinalIgnoreCase)));
        registry.Register(new("conn-expired", expiredMgr, 1, now.AddSeconds(-1), new HashSet<string>(["Manager"], StringComparer.OrdinalIgnoreCase))); // SEC-04
        registry.Register(new("conn-demoted", demotedMgr, 1, now.AddMinutes(30), new HashSet<string>(["Manager"], StringComparer.OrdinalIgnoreCase)));
        registry.Register(new("conn-elevated-stale", elevatedTech, 1, now.AddMinutes(30), new HashSet<string>(["Technician"], StringComparer.OrdinalIgnoreCase)));
        registry.Register(new("conn-removed-center", removedCenterMgr, 1, now.AddMinutes(30), new HashSet<string>(["Manager"], StringComparer.OrdinalIgnoreCase)));
        registry.Register(new("conn-multitab-stale", multiTabUser, 1, now.AddMinutes(30), new HashSet<string>(["Manager"], StringComparer.OrdinalIgnoreCase)));
        registry.Register(new("conn-multitab-fresh", multiTabUser, 2, now.AddMinutes(30), new HashSet<string>(["Manager"], StringComparer.OrdinalIgnoreCase)));

        // Commit post-connect revocations/mutations directly in PostgreSQL
        await conn.ExecuteAsync("UPDATE public.Users SET IsActive = FALSE WHERE Id = @Id;", new { Id = deactMgr }); // SEC-02
        await conn.ExecuteAsync("UPDATE public.Users SET TokenVersion = 2 WHERE Id = @Id;", new { Id = revokedMgr }); // SEC-03
        await conn.ExecuteAsync("DELETE FROM public.UserRoles WHERE UserId = @Id; INSERT INTO public.UserRoles (UserId, RoleId) VALUES (@Id, @TechRole);", new { Id = demotedMgr, TechRole = techRole }); // SEC-05
        await conn.ExecuteAsync("DELETE FROM public.UserRoles WHERE UserId = @Id; INSERT INTO public.UserRoles (UserId, RoleId) VALUES (@Id, @MgrRole);", new { Id = elevatedTech, MgrRole = mgrRole }); // SEC-06
        await conn.ExecuteAsync("DELETE FROM public.UserServiceCenters WHERE UserId = @Id;", new { Id = removedCenterMgr }); // SEC-07
        await conn.ExecuteAsync("UPDATE public.Users SET TokenVersion = 2 WHERE Id = @Id;", new { Id = multiTabUser }); // SEC-08

        var hubCtx = new RecordingHubContext();
        var notifier = new SignalRServiceBookingLiveNotifier(
            hubCtx, registry, new TestDbFactory(cs), new FixedTimeProvider(now), NullLogger<SignalRServiceBookingLiveNotifier>.Instance);

        await notifier.NotifyNewBookingCreatedAsync(mainCenter, Guid.NewGuid(), "FWF-20270101-0701", now);

        var sent = hubCtx.RecordingClients.Sent.ToList();
        var mgmtTargets = sent.Where(s => s.Payload is NewServiceBookingManagementEvent).SelectMany(s => s.Targets).ToHashSet();
        var staffTargets = sent.Where(s => s.Payload is NewServiceBookingStaffEvent).SelectMany(s => s.Targets).ToHashSet();

        // Eligible management targets: ONLY validAdmin + fresh multi-tab connection!
        Assert.Equal(new HashSet<string>(["conn-admin", "conn-multitab-fresh"]), mgmtTargets);
        // Eligible generic staff targets: ONLY validTech!
        Assert.Equal(new HashSet<string>(["conn-tech"]), staffTargets);

        // Verify invalid connections were pruned from registry (SEC-15)
        var remainingIds = registry.Snapshot().Select(c => c.ConnectionId).ToHashSet();
        Assert.DoesNotContain("conn-deact", remainingIds);
        Assert.DoesNotContain("conn-revoked", remainingIds);
        Assert.DoesNotContain("conn-expired", remainingIds);
        Assert.DoesNotContain("conn-demoted", remainingIds);
        Assert.DoesNotContain("conn-elevated-stale", remainingIds);
        Assert.DoesNotContain("conn-multitab-stale", remainingIds);

        // SEC-11: DB validation failure fails closed (zero events dispatched)
        var failCtx = new RecordingHubContext();
        var failNotifier = new SignalRServiceBookingLiveNotifier(
            failCtx, registry, new FailingDbFactory(), new FixedTimeProvider(now), NullLogger<SignalRServiceBookingLiveNotifier>.Instance);
        await failNotifier.NotifyNewBookingCreatedAsync(mainCenter, Guid.NewGuid(), "FWF-20270101-0702", now);
        Assert.Empty(failCtx.RecordingClients.Sent);
    }
}
