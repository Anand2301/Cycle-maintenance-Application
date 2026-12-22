using System.Data;
using Dapper;

namespace CycleMaintenance.Services.ClientPortal;

/// <summary>
/// Generates deduplicated in-portal notification log records on committed workshop transitions
/// and authorized cycle service due dates (exact 3-day lead time in Asia/Kolkata).
/// External SMS/WhatsApp dispatch remains gated on explicit customer consent and configured provider credentials.
/// </summary>
public sealed class CustomerNotificationService
{
    private readonly TimeProvider _timeProvider;
    private readonly TimeZoneInfo _istTz;

    public CustomerNotificationService(TimeProvider? timeProvider = null)
    {
        _timeProvider = timeProvider ?? TimeProvider.System;
        _istTz = ResolveIstTimeZone();
    }

    private static TimeZoneInfo ResolveIstTimeZone()
    {
        try
        {
            return TimeZoneInfo.FindSystemTimeZoneById("Asia/Kolkata");
        }
        catch (TimeZoneNotFoundException)
        {
            return TimeZoneInfo.FindSystemTimeZoneById("India Standard Time");
        }
    }

    public DateOnly GetIstToday()
        => DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeFromUtc(_timeProvider.GetUtcNow().UtcDateTime, _istTz));

    public async Task EnqueueTicketStatusNotificationAsync(
        IDbConnection conn,
        IDbTransaction? tx,
        Guid ticketId,
        string newStatus,
        CancellationToken ct)
    {
        const string lookupSql = """
            SELECT
                t.CustomerId,
                t.TicketNumber,
                c.PhoneNumber,
                c.PreferredContactChannel
            FROM public.Tickets t
            INNER JOIN public.CustomerProfiles c ON c.Id = t.CustomerId
            WHERE t.Id = @TicketId AND c.DeletedAt IS NULL;
            """;

        var info = await conn.QueryFirstOrDefaultAsync<(Guid CustomerId, string? TicketNumber, string? PhoneNumber, string? PreferredContactChannel)>(
            new CommandDefinition(lookupSql, new { TicketId = ticketId }, transaction: tx, cancellationToken: ct));

        if (info.CustomerId == Guid.Empty)
            return;

        var channel = info.PreferredContactChannel is "WhatsApp" or "SMS" or "Email" or "PushNotification"
            ? info.PreferredContactChannel
            : "SMS";
        var normalized = CustomerOtpService.NormalizePhone(info.PhoneNumber);
        var recipient = normalized is not null ? CustomerOtpService.MaskPhone(normalized) : "portal";
        var ticketLabel = string.IsNullOrWhiteSpace(info.TicketNumber) ? ticketId.ToString()[..8] : info.TicketNumber;
        var idempotencyKey = $"ticket:{ticketId}:status:{newStatus}";

        const string insertSql = """
            INSERT INTO public.NotificationLogs
                (CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, IdempotencyKey)
            VALUES
                (@CustomerId, @TicketId, @Recipient, @Channel, 'TicketStatus', @Subject, @BodyPreview, 'Queued', @IdempotencyKey)
            ON CONFLICT (CustomerId, IdempotencyKey) WHERE IdempotencyKey IS NOT NULL DO NOTHING;
            """;

        await conn.ExecuteAsync(new CommandDefinition(
            insertSql,
            new
            {
                info.CustomerId,
                TicketId = ticketId,
                Recipient = recipient,
                Channel = channel,
                Subject = $"Service {ticketLabel}: {newStatus}",
                BodyPreview = $"Your service ticket {ticketLabel} status is now {newStatus}.",
                IdempotencyKey = idempotencyKey
            },
            transaction: tx,
            cancellationToken: ct));
    }

    public Task<int> EnsureDueDateRemindersAsync(
        IDbConnection conn,
        Guid customerId,
        CancellationToken ct)
        => GenerateThreeDayRemindersInternalAsync(conn, customerId, 200, ct);

    public async Task<int> RunDueReminderSweepAsync(
        IDbConnection conn,
        CancellationToken ct)
    {
        var locked = await conn.QuerySingleAsync<bool>(new CommandDefinition(
            "SELECT pg_try_advisory_lock(hashtext('p17_service_reminder_sweep'));",
            cancellationToken: ct));
        if (!locked)
            return 0;

        try
        {
            return await GenerateThreeDayRemindersInternalAsync(conn, null, 200, ct);
        }
        finally
        {
            await conn.ExecuteAsync(new CommandDefinition(
                "SELECT pg_advisory_unlock(hashtext('p17_service_reminder_sweep'));",
                cancellationToken: CancellationToken.None));
        }
    }

    private async Task<int> GenerateThreeDayRemindersInternalAsync(
        IDbConnection conn,
        Guid? customerId,
        int batchLimit,
        CancellationToken ct)
    {
        var istToday = GetIstToday();
        var windowEnd = istToday.AddDays(3);

        const string dueSql = """
            SELECT
                cy.CustomerId,
                cy.Id AS CycleId,
                cy.Brand,
                cy.Model,
                cy.NextServiceDueDate,
                cp.PhoneNumber,
                cp.PreferredContactChannel
            FROM public.Cycles cy
            INNER JOIN public.CustomerProfiles cp ON cp.Id = cy.CustomerId
            WHERE (CAST(@CustomerId AS uuid) IS NULL OR cy.CustomerId = CAST(@CustomerId AS uuid))
              AND cy.IsActive = TRUE
              AND cy.DeletedAt IS NULL
              AND cp.IsActive = TRUE
              AND cp.DeletedAt IS NULL
              AND cy.NextServiceDueDate IS NOT NULL
              AND cy.NextServiceDueDate >= @IstToday
              AND cy.NextServiceDueDate <= @WindowEnd
            ORDER BY cy.NextServiceDueDate ASC, cy.Id ASC
            LIMIT @BatchLimit;
            """;

        var dueCycles = (await conn.QueryAsync<(Guid CustomerId, Guid CycleId, string Brand, string Model, DateOnly NextServiceDueDate, string? PhoneNumber, string? PreferredContactChannel)>(
            new CommandDefinition(dueSql, new { CustomerId = customerId, IstToday = istToday, WindowEnd = windowEnd, BatchLimit = batchLimit }, cancellationToken: ct))).ToList();

        var insertedCount = 0;
        foreach (var item in dueCycles)
        {
            var channel = item.PreferredContactChannel is "WhatsApp" or "SMS" or "Email" or "PushNotification"
                ? item.PreferredContactChannel
                : "SMS";
            var normalized = CustomerOtpService.NormalizePhone(item.PhoneNumber);
            var recipient = normalized is not null ? CustomerOtpService.MaskPhone(normalized) : "portal";
            var dueStr = item.NextServiceDueDate.ToString("yyyy-MM-dd");
            var idempotencyKey = $"reminder:{item.CycleId}:{dueStr}:3d";
            var isCatchUp = item.NextServiceDueDate < windowEnd;
            var body = isCatchUp
                ? $"Scheduled service due on {dueStr} for {item.Brand} {item.Model} (catch-up reminder)."
                : $"Scheduled service due on {dueStr} for {item.Brand} {item.Model} (3-day reminder).";

            // Remove stale un-sent queued reminders for this cycle if its due date changed
            await conn.ExecuteAsync(new CommandDefinition("""
                DELETE FROM public.NotificationLogs
                WHERE CustomerId = @CustomerId
                  AND NotificationType = 'ServiceReminder'
                  AND Status = 'Queued'
                  AND IdempotencyKey LIKE @CyclePrefix
                  AND IdempotencyKey <> @IdempotencyKey;
                """, new
            {
                item.CustomerId,
                CyclePrefix = $"reminder:{item.CycleId}:%",
                IdempotencyKey = idempotencyKey
            }, cancellationToken: ct));

            var rows = await conn.ExecuteAsync(new CommandDefinition("""
                INSERT INTO public.NotificationLogs
                    (CustomerId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, IdempotencyKey)
                VALUES
                    (@CustomerId, @Recipient, @Channel, 'ServiceReminder', @Subject, @BodyPreview, 'Queued', @IdempotencyKey)
                ON CONFLICT (CustomerId, IdempotencyKey) WHERE IdempotencyKey IS NOT NULL DO NOTHING;
                """, new
            {
                item.CustomerId,
                Recipient = recipient,
                Channel = channel,
                Subject = $"Service Reminder: {item.Brand} {item.Model}",
                BodyPreview = body,
                IdempotencyKey = idempotencyKey
            }, cancellationToken: ct));

            insertedCount += rows;
        }

        return insertedCount;
    }
}
