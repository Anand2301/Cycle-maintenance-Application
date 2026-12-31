using System.Data;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.Options;

namespace CycleMaintenance.Features.ServiceBookings;

public sealed record ClaimedOutboxItem(
    Guid Id,
    Guid BookingRequestId,
    string NotificationType,
    int AttemptCount,
    Guid ProcessingToken);

public sealed class ServiceBookingNotificationOutboxRepository
{
    private static readonly TimeSpan[] RetryDelays =
    [
        TimeSpan.FromSeconds(30),
        TimeSpan.FromMinutes(2),
        TimeSpan.FromMinutes(10),
        TimeSpan.FromMinutes(30)
    ];

    private readonly IDbConnectionFactory _db;

    public ServiceBookingNotificationOutboxRepository(IDbConnectionFactory db)
    {
        _db = db;
    }

    public static TimeSpan ComputeRetryDelay(int attemptCountAfterFailure, TimeSpan? retryAfter)
    {
        var idx = Math.Clamp(attemptCountAfterFailure - 1, 0, RetryDelays.Length - 1);
        var baseDelay = RetryDelays[idx];
        if (retryAfter is { TotalSeconds: > 0 } ra && ra > baseDelay)
        {
            return ra;
        }
        return baseDelay;
    }

    /// <summary>
    /// Inserts the durable workshop email outbox entry atomically within the booking transaction.
    /// Zero customer PII is duplicated into the outbox table.
    /// </summary>
    public static Task EnqueueWorkshopEmailAsync(
        IDbConnection conn,
        IDbTransaction tx,
        Guid bookingRequestId,
        DateTimeOffset nowUtc,
        CancellationToken ct)
    {
        return conn.ExecuteAsync(new CommandDefinition("""
            INSERT INTO public.ServiceBookingNotificationOutbox
                (BookingRequestId, NotificationType, Status, AttemptCount, NextRetryAt, CreatedAt, UpdatedAt)
            VALUES
                (@BookingId, @Type, 'Pending', 0, @NowUtc, @NowUtc, @NowUtc)
            ON CONFLICT (BookingRequestId, NotificationType) DO NOTHING;
            """,
            new
            {
                BookingId = bookingRequestId,
                Type = BookingEmailSettings.NotificationTypeWorkshopEmail,
                NowUtc = nowUtc
            },
            transaction: tx,
            cancellationToken: ct));
    }

    /// <summary>
    /// Atomically claims due Pending/RetryScheduled rows or expired Processing leases
    /// using PostgreSQL FOR UPDATE SKIP LOCKED and a unique fencing ProcessingToken.
    /// </summary>
    public async Task<IReadOnlyList<ClaimedOutboxItem>> ClaimDueBatchAsync(
        int batchSize,
        int maxAttempts,
        TimeSpan leaseDuration,
        DateTimeOffset nowUtc,
        CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        await using var tx = await conn.BeginTransactionAsync(ct);

        var leaseExpiresAt = nowUtc + leaseDuration;

        var rows = (await conn.QueryAsync<ClaimedOutboxItem>(new CommandDefinition("""
            WITH due AS (
                SELECT Id
                FROM public.ServiceBookingNotificationOutbox
                WHERE AttemptCount < @MaxAttempts
                  AND (
                        (Status IN ('Pending', 'RetryScheduled') AND NextRetryAt <= @NowUtc)
                     OR (Status = 'Processing' AND LeaseExpiresAt IS NOT NULL AND LeaseExpiresAt <= @NowUtc)
                  )
                ORDER BY NextRetryAt ASC, CreatedAt ASC
                LIMIT @BatchSize
                FOR UPDATE SKIP LOCKED
            )
            UPDATE public.ServiceBookingNotificationOutbox o
            SET Status = 'Processing',
                AttemptCount = o.AttemptCount + 1,
                ProcessingStartedAt = @NowUtc,
                LeaseExpiresAt = @LeaseExpiresAt,
                ProcessingToken = gen_random_uuid(),
                UpdatedAt = @NowUtc
            FROM due
            WHERE o.Id = due.Id
            RETURNING o.Id, o.BookingRequestId, o.NotificationType, o.AttemptCount, o.ProcessingToken;
            """,
            new
            {
                MaxAttempts = maxAttempts,
                NowUtc = nowUtc,
                LeaseExpiresAt = leaseExpiresAt,
                BatchSize = batchSize
            },
            transaction: tx,
            cancellationToken: ct))).ToList();

        await tx.CommitAsync(ct);
        return rows;
    }

    public async Task<ServiceBookingEmailRecord?> LoadBookingSnapshotAsync(Guid bookingRequestId, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        return await conn.QuerySingleOrDefaultAsync<ServiceBookingEmailRecord>(new CommandDefinition("""
            SELECT
                Id,
                BookingReference,
                Status,
                CreatedAt,
                Name,
                PhoneNumber,
                Email,
                Address,
                BicycleType,
                BicycleModel,
                ServicePackageCode,
                ServicePackageName,
                PreferredDate,
                PreferredTime,
                IssueNotes
            FROM public.ServiceBookingRequests
            WHERE Id = @Id;
            """,
            new { Id = bookingRequestId },
            cancellationToken: ct));
    }

    public async Task<bool> MarkSentAsync(
        Guid outboxId,
        Guid processingToken,
        string? providerMessageId,
        DateTimeOffset nowUtc,
        CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var updated = await conn.ExecuteAsync(new CommandDefinition("""
            UPDATE public.ServiceBookingNotificationOutbox
            SET Status = 'Sent',
                SentAt = @NowUtc,
                UpdatedAt = @NowUtc,
                LastError = NULL,
                ProviderMessageId = @ProviderMessageId,
                LeaseExpiresAt = NULL,
                ProcessingToken = NULL
            WHERE Id = @Id
              AND Status = 'Processing'
              AND ProcessingToken = @Token;
            """,
            new
            {
                Id = outboxId,
                Token = processingToken,
                ProviderMessageId = string.IsNullOrWhiteSpace(providerMessageId)
                    ? null
                    : providerMessageId.Trim()[..Math.Min(providerMessageId.Trim().Length, 160)],
                NowUtc = nowUtc
            },
            cancellationToken: ct));

        return updated == 1;
    }

    public async Task<bool> RecordFailureAsync(
        Guid outboxId,
        Guid processingToken,
        int attemptCount,
        int maxAttempts,
        bool isTransient,
        string sanitizedError,
        TimeSpan? retryAfter,
        DateTimeOffset nowUtc,
        CancellationToken ct)
    {
        var shouldRetry = isTransient && attemptCount < maxAttempts;
        var nextStatus = shouldRetry ? "RetryScheduled" : "Failed";
        var nextRetryAt = shouldRetry
            ? nowUtc + ComputeRetryDelay(attemptCount, retryAfter)
            : nowUtc;

        var boundedError = string.IsNullOrWhiteSpace(sanitizedError)
            ? "Delivery failed"
            : sanitizedError.Trim()[..Math.Min(sanitizedError.Trim().Length, 500)];

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var updated = await conn.ExecuteAsync(new CommandDefinition("""
            UPDATE public.ServiceBookingNotificationOutbox
            SET Status = @Status,
                NextRetryAt = @NextRetryAt,
                LastError = @LastError,
                UpdatedAt = @NowUtc,
                LeaseExpiresAt = NULL,
                ProcessingToken = NULL
            WHERE Id = @Id
              AND Status = 'Processing'
              AND ProcessingToken = @Token;
            """,
            new
            {
                Id = outboxId,
                Token = processingToken,
                Status = nextStatus,
                NextRetryAt = nextRetryAt,
                LastError = boundedError,
                NowUtc = nowUtc
            },
            cancellationToken: ct));

        return updated == 1;
    }
}

public sealed class ServiceBookingEmailDispatcher : BackgroundService
{
    private readonly ServiceBookingNotificationOutboxRepository _repo;
    private readonly IServiceBookingEmailTransport _transport;
    private readonly BookingEmailSettings _settings;
    private readonly FrontendSettings _frontendSettings;
    private readonly TimeProvider _timeProvider;
    private readonly ILogger<ServiceBookingEmailDispatcher> _logger;

    public ServiceBookingEmailDispatcher(
        ServiceBookingNotificationOutboxRepository repo,
        IServiceBookingEmailTransport transport,
        IOptions<BookingEmailSettings> settings,
        IOptions<FrontendSettings> frontendSettings,
        TimeProvider timeProvider,
        ILogger<ServiceBookingEmailDispatcher> logger)
    {
        _repo = repo;
        _transport = transport;
        _settings = settings.Value;
        _frontendSettings = frontendSettings.Value;
        _timeProvider = timeProvider;
        _logger = logger;
    }

    public async Task<int> ProcessOnceAsync(CancellationToken ct)
    {
        if (!_settings.Enabled || !_settings.DispatcherEnabled)
        {
            return 0;
        }

        var now = _timeProvider.GetUtcNow();
        var claimed = await _repo.ClaimDueBatchAsync(
            _settings.BatchSize,
            _settings.MaxAttempts,
            TimeSpan.FromSeconds(_settings.ProcessingLeaseSeconds),
            now,
            ct);

        var processed = 0;
        foreach (var item in claimed)
        {
            try
            {
                var booking = await _repo.LoadBookingSnapshotAsync(item.BookingRequestId, ct);
                if (booking is null)
                {
                    await _repo.RecordFailureAsync(
                        item.Id,
                        item.ProcessingToken,
                        item.AttemptCount,
                        _settings.MaxAttempts,
                        isTransient: false,
                        sanitizedError: "Referenced booking record not found",
                        retryAfter: null,
                        _timeProvider.GetUtcNow(),
                        ct);
                    continue;
                }

                var content = ServiceBookingEmailTemplateBuilder.Build(booking, _frontendSettings.BaseUrl);
                var result = await _transport.SendAsync(item.Id, content, ct);

                if (result.Succeeded)
                {
                    await _repo.MarkSentAsync(item.Id, item.ProcessingToken, result.ProviderMessageId, _timeProvider.GetUtcNow(), ct);
                    processed++;
                }
                else
                {
                    await _repo.RecordFailureAsync(
                        item.Id,
                        item.ProcessingToken,
                        item.AttemptCount,
                        _settings.MaxAttempts,
                        result.IsTransientFailure,
                        result.SanitizedError ?? "Provider rejected email",
                        result.RetryAfter,
                        _timeProvider.GetUtcNow(),
                        ct);
                }
            }
            catch (OperationCanceledException) when (ct.IsCancellationRequested)
            {
                throw;
            }
            catch (Exception ex)
            {
                _logger.LogError(
                    "Unexpected error processing booking email outbox item | OutboxId={OutboxId} ErrorType={ErrorType}",
                    item.Id, ex.GetType().Name);
                try
                {
                    await _repo.RecordFailureAsync(
                        item.Id,
                        item.ProcessingToken,
                        item.AttemptCount,
                        _settings.MaxAttempts,
                        isTransient: true,
                        sanitizedError: $"Unexpected dispatcher error ({ex.GetType().Name})",
                        retryAfter: null,
                        _timeProvider.GetUtcNow(),
                        ct);
                }
                catch (Exception recordEx)
                {
                    _logger.LogError(
                        "Failed to record outbox failure state | OutboxId={OutboxId} ErrorType={ErrorType}",
                        item.Id, recordEx.GetType().Name);
                }
            }
        }

        return processed;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        if (!_settings.Enabled || !_settings.DispatcherEnabled)
        {
            _logger.LogInformation("ServiceBookingEmailDispatcher is disabled by configuration.");
            return;
        }

        var delay = TimeSpan.FromSeconds(Math.Max(1, _settings.PollingIntervalSeconds));
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await ProcessOnceAsync(stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Unexpected error in ServiceBookingEmailDispatcher loop.");
            }

            try
            {
                await Task.Delay(delay, stoppingToken);
            }
            catch (OperationCanceledException)
            {
                break;
            }
        }
    }
}
