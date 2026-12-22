using Cycle_App.Data;

namespace CycleMaintenance.Services.ClientPortal;

/// <summary>
/// Periodically sweeps authorized Cycle NextServiceDueDate records in Asia/Kolkata
/// to generate deduplicated 3-day in-portal service reminders independent of customer portal visits.
/// </summary>
public sealed class ServiceReminderHostedService : BackgroundService
{
    private static readonly TimeSpan SweepInterval = TimeSpan.FromMinutes(15);
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<ServiceReminderHostedService> _logger;

    public ServiceReminderHostedService(
        IServiceScopeFactory scopeFactory,
        ILogger<ServiceReminderHostedService> logger)
    {
        _scopeFactory = scopeFactory;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        try
        {
            await Task.Delay(TimeSpan.FromSeconds(5), stoppingToken);
        }
        catch (OperationCanceledException)
        {
            return;
        }

        await RunSweepOnceAsync(stoppingToken);

        using var timer = new PeriodicTimer(SweepInterval);
        while (await timer.WaitForNextTickAsync(stoppingToken))
        {
            await RunSweepOnceAsync(stoppingToken);
        }
    }

    public async Task<int> RunSweepOnceAsync(CancellationToken ct)
    {
        try
        {
            using var scope = _scopeFactory.CreateScope();
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            var notifier = scope.ServiceProvider.GetRequiredService<CustomerNotificationService>();
            await using var conn = await db.CreateOpenConnectionAsync(ct);
            return await notifier.RunDueReminderSweepAsync(conn, ct);
        }
        catch (OperationCanceledException)
        {
            return 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Automatic 3-day service reminder sweep failed; will retry on next tick.");
            return 0;
        }
    }
}
