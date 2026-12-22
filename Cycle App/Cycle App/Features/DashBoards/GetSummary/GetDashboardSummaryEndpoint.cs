using System.Data;
using System.Globalization;
using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Dashboard.GetSummary;

public class GetDashboardSummaryEndpoint
    : Endpoint<GetDashboardSummaryEndpoint.Request, GetDashboardSummaryEndpoint.Response>
{
    private const int MaxCustomRangeDays = 90;
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetDashboardSummaryEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/dashboard/summary");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        var isAdmin = _currentUser.IsAdmin;
        var isManager = _currentUser.IsManager;
        var isTechnician = _currentUser.IsTechnician;

        if (!isAdmin && !isManager && !isTechnician)
        {
            await this.SendErrorAsync(
                StatusCodes.Status403Forbidden,
                ErrorCodes.Forbidden,
                "You are not authorized to access the dashboard.",
                ct: ct);
            return;
        }

        var istTz = ResolveIstTimeZone();
        var istToday = DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, istTz));
        var (preset, startDate, endDate) = ResolveAndValidatePeriod(req, istToday);

        var startUtc = TimeZoneInfo.ConvertTimeToUtc(startDate.ToDateTime(TimeOnly.MinValue), istTz);
        var endUtc = TimeZoneInfo.ConvertTimeToUtc(endDate.AddDays(1).ToDateTime(TimeOnly.MinValue), istTz);

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var tx = await connection.BeginTransactionAsync(IsolationLevel.RepeatableRead, ct);

        const string summarySql = """
            SELECT
                COUNT(DISTINCT t.Id)::int AS TotalTickets,
                COUNT(DISTINCT t.Id) FILTER (WHERE s.Name = 'New')::int AS NewTickets,
                COUNT(DISTINCT t.Id) FILTER (WHERE s.Name = 'Assigned')::int AS AssignedTickets,
                COUNT(DISTINCT t.Id) FILTER (WHERE s.Name = 'In Progress')::int AS InProgressTickets,
                COUNT(DISTINCT t.Id) FILTER (WHERE s.Name = 'Completed')::int AS CompletedTickets,
                COUNT(DISTINCT t.Id) FILTER (WHERE s.Name = 'Cancelled')::int AS CancelledTickets,
                COUNT(DISTINCT t.Id) FILTER (WHERE s.IsTerminal = FALSE)::int AS OpenQueueTickets,
                COUNT(DISTINCT t.Id) FILTER (
                    WHERE s.IsTerminal = FALSE
                      AND s.Name NOT IN ('New', 'Assigned', 'In Progress')
                )::int AS OtherOpenTickets,
                COUNT(DISTINCT t.Id) FILTER (
                    WHERE s.Id IS NULL
                       OR s.Name NOT IN (
                           'New', 'Assigned', 'In Progress', 'On Hold',
                           'Quality Check', 'Ready for Collection', 'Delivered',
                           'Completed', 'Cancelled'
                       )
                )::int AS UnexpectedStatusTickets
            FROM Tickets t
            LEFT JOIN Statuses s ON t.StatusId = s.Id
            WHERE t.DeletedAt IS NULL
              AND (@IsAdmin = TRUE OR (@IsManager = TRUE AND EXISTS (SELECT 1 FROM public.UserServiceCenters usc WHERE usc.UserId = @UserId AND usc.ServiceCenterId = t.ServiceCenterId)) OR t.AssigneeId = @UserId);
            """;

        var scopeParams = new
        {
            IsAdmin = isAdmin,
            IsManager = isManager,
            UserId = _currentUser.UserId,
            StartUtc = startUtc,
            EndUtc = endUtc
        };

        var summary = await connection.QuerySingleAsync<TicketSummaryRow>(
            new CommandDefinition(summarySql, scopeParams, transaction: tx, cancellationToken: ct));

        var totalCustomers = 0;
        var totalCycles = 0;
        if (isAdmin || isManager)
        {
            const string fleetSql = """
                SELECT
                    (SELECT COUNT(*)::int FROM CustomerProfiles WHERE IsActive = TRUE AND DeletedAt IS NULL) AS TotalCustomers,
                    (SELECT COUNT(*)::int FROM Cycles WHERE IsActive = TRUE AND DeletedAt IS NULL) AS TotalCycles;
                """;
            var fleet = await connection.QuerySingleAsync<FleetCountsRow>(
                new CommandDefinition(fleetSql, transaction: tx, cancellationToken: ct));
            totalCustomers = fleet.TotalCustomers;
            totalCycles = fleet.TotalCycles;
        }

        const string createdActivitySql = """
            SELECT
                (t.CreatedAt AT TIME ZONE 'Asia/Kolkata')::date AS Day,
                COUNT(*)::int AS Count
            FROM Tickets t
            WHERE t.DeletedAt IS NULL
              AND (@IsAdmin = TRUE OR (@IsManager = TRUE AND EXISTS (SELECT 1 FROM public.UserServiceCenters usc WHERE usc.UserId = @UserId AND usc.ServiceCenterId = t.ServiceCenterId)) OR t.AssigneeId = @UserId)
              AND t.CreatedAt >= @StartUtc
              AND t.CreatedAt < @EndUtc
            GROUP BY 1;
            """;

        const string completedActivitySql = """
            SELECT
                (t.CompletedAt AT TIME ZONE 'Asia/Kolkata')::date AS Day,
                COUNT(*)::int AS Count
            FROM Tickets t
            WHERE t.DeletedAt IS NULL
              AND (@IsAdmin = TRUE OR (@IsManager = TRUE AND EXISTS (SELECT 1 FROM public.UserServiceCenters usc WHERE usc.UserId = @UserId AND usc.ServiceCenterId = t.ServiceCenterId)) OR t.AssigneeId = @UserId)
              AND t.CompletedAt IS NOT NULL
              AND t.CompletedAt >= @StartUtc
              AND t.CompletedAt < @EndUtc
            GROUP BY 1;
            """;

        var createdByDay = (await connection.QueryAsync<DailyCountRow>(
                new CommandDefinition(createdActivitySql, scopeParams, transaction: tx, cancellationToken: ct)))
            .ToDictionary(x => x.Day, x => x.Count);

        var completedByDay = (await connection.QueryAsync<DailyCountRow>(
                new CommandDefinition(completedActivitySql, scopeParams, transaction: tx, cancellationToken: ct)))
            .ToDictionary(x => x.Day, x => x.Count);

        var totalDays = endDate.DayNumber - startDate.DayNumber + 1;
        var activity = new List<ActivityBucket>(totalDays);
        for (var d = startDate; d <= endDate; d = d.AddDays(1))
        {
            activity.Add(new ActivityBucket
            {
                Date = d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
                CreatedCount = createdByDay.GetValueOrDefault(d, 0),
                CompletedCount = completedByDay.GetValueOrDefault(d, 0)
            });
        }

        const string intakeSql = """
            SELECT
                t.Id,
                t.TicketNumber,
                t.CustomerId,
                c.Name AS CustomerName,
                t.CycleId,
                cy.Brand,
                cy.Model AS CycleModel,
                cy.SerialNumber,
                t.StatusId,
                s.Name AS Status,
                t.PriorityId,
                p.Name AS Priority,
                t.AssigneeId,
                NULLIF(TRIM(CONCAT(u.FirstName, ' ', COALESCE(u.LastName, ''))), '') AS AssigneeName,
                CASE WHEN @IsAdmin = TRUE THEN t.ContactPhone ELSE NULL END AS ContactPhone,
                CASE WHEN @IsAdmin = TRUE THEN t.ContactEmail ELSE NULL END AS ContactEmail,
                t.CreatedAt
            FROM Tickets t
            INNER JOIN CustomerProfiles c ON t.CustomerId = c.Id
            INNER JOIN Cycles cy ON t.CycleId = cy.Id
            INNER JOIN Statuses s ON t.StatusId = s.Id
            INNER JOIN Priorities p ON t.PriorityId = p.Id
            LEFT JOIN Users u ON t.AssigneeId = u.Id
            WHERE t.DeletedAt IS NULL
              AND (@IsAdmin = TRUE OR t.AssigneeId = @UserId)
              AND s.Name IN ('New', 'Assigned')
            ORDER BY t.CreatedAt ASC, t.Id ASC
            LIMIT 10;
            """;

        var intakeQueue = (await connection.QueryAsync<IntakeQueueItem>(
                new CommandDefinition(intakeSql, scopeParams, transaction: tx, cancellationToken: ct)))
            .ToList();

        await tx.CommitAsync(ct);

        await Send.OkAsync(
            new Response
            {
                Role = isAdmin ? "Admin" : "Employee",

                TotalTickets = summary.TotalTickets,
                NewTickets = summary.NewTickets,
                AssignedTickets = isAdmin ? summary.AssignedTickets : summary.TotalTickets,
                InProgressTickets = summary.InProgressTickets,
                CompletedTickets = summary.CompletedTickets,
                CancelledTickets = summary.CancelledTickets,
                OpenQueueTickets = summary.OpenQueueTickets,
                OtherOpenTickets = summary.OtherOpenTickets,
                UnexpectedStatusTickets = summary.UnexpectedStatusTickets,

                TotalCustomers = totalCustomers,
                TotalCycles = totalCycles,

                // Preserved legacy field for technician consumers; aligned to all non-terminal statuses.
                PendingTickets = isAdmin ? 0 : summary.OpenQueueTickets,

                Period = new PeriodMetadata
                {
                    Preset = preset,
                    From = startDate.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
                    To = endDate.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
                    TimeZone = "Asia/Kolkata",
                    Days = totalDays
                },
                Activity = activity,
                IntakeQueue = intakeQueue
            },
            ct);
    }

    private (string Preset, DateOnly StartDate, DateOnly EndDate) ResolveAndValidatePeriod(
        Request req,
        DateOnly istToday)
    {
        var hasFrom = !string.IsNullOrWhiteSpace(req.From);
        var hasTo = !string.IsNullOrWhiteSpace(req.To);
        var rawPreset = req.Preset?.Trim().ToLowerInvariant();

        if (string.IsNullOrEmpty(rawPreset))
        {
            if (hasFrom || hasTo)
            {
                AddError(r => r.Preset, "preset='custom' is required when specifying from or to dates.");
                ThrowIfAnyErrors();
            }

            return ("7d", istToday.AddDays(-6), istToday);
        }

        switch (rawPreset)
        {
            case "today":
                if (hasFrom || hasTo)
                {
                    AddError(r => r.From, "from and to are only allowed when preset is 'custom'.");
                    ThrowIfAnyErrors();
                }
                return ("today", istToday, istToday);

            case "7d":
                if (hasFrom || hasTo)
                {
                    AddError(r => r.From, "from and to are only allowed when preset is 'custom'.");
                    ThrowIfAnyErrors();
                }
                return ("7d", istToday.AddDays(-6), istToday);

            case "month":
                if (hasFrom || hasTo)
                {
                    AddError(r => r.From, "from and to are only allowed when preset is 'custom'.");
                    ThrowIfAnyErrors();
                }
                return ("month", new DateOnly(istToday.Year, istToday.Month, 1), istToday);

            case "custom":
                if (!hasFrom)
                {
                    AddError(r => r.From, "from date (YYYY-MM-DD) is required when preset is 'custom'.");
                }
                if (!hasTo)
                {
                    AddError(r => r.To, "to date (YYYY-MM-DD) is required when preset is 'custom'.");
                }
                ThrowIfAnyErrors();

                if (!DateOnly.TryParseExact(req.From!.Trim(), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var fromDate))
                {
                    AddError(r => r.From, "from must be a valid ISO date in YYYY-MM-DD format.");
                }
                if (!DateOnly.TryParseExact(req.To!.Trim(), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var toDate))
                {
                    AddError(r => r.To, "to must be a valid ISO date in YYYY-MM-DD format.");
                }
                ThrowIfAnyErrors();

                if (fromDate > toDate)
                {
                    AddError(r => r.From, "from date must be less than or equal to to date.");
                    ThrowIfAnyErrors();
                }

                var inclusiveDays = toDate.DayNumber - fromDate.DayNumber + 1;
                if (inclusiveDays > MaxCustomRangeDays)
                {
                    AddError(r => r.To, $"Custom date range cannot exceed {MaxCustomRangeDays} inclusive days.");
                    ThrowIfAnyErrors();
                }

                return ("custom", fromDate, toDate);

            default:
                AddError(r => r.Preset, "Invalid preset. Allowed values are: today, 7d, month, custom.");
                ThrowIfAnyErrors();
                return ("7d", istToday.AddDays(-6), istToday);
        }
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

    public class Request
    {
        public string? Preset { get; set; }
        public string? From { get; set; }
        public string? To { get; set; }
    }

    private sealed class TicketSummaryRow
    {
        public int TotalTickets { get; set; }
        public int NewTickets { get; set; }
        public int AssignedTickets { get; set; }
        public int InProgressTickets { get; set; }
        public int CompletedTickets { get; set; }
        public int CancelledTickets { get; set; }
        public int OpenQueueTickets { get; set; }
        public int OtherOpenTickets { get; set; }
        public int UnexpectedStatusTickets { get; set; }
    }

    private sealed class FleetCountsRow
    {
        public int TotalCustomers { get; set; }
        public int TotalCycles { get; set; }
    }

    private sealed class DailyCountRow
    {
        public DateOnly Day { get; set; }
        public int Count { get; set; }
    }

    public sealed class PeriodMetadata
    {
        public string Preset { get; set; } = "7d";
        public string From { get; set; } = string.Empty;
        public string To { get; set; } = string.Empty;
        public string TimeZone { get; set; } = "Asia/Kolkata";
        public int Days { get; set; }
    }

    public sealed class ActivityBucket
    {
        public string Date { get; set; } = string.Empty;
        public int CreatedCount { get; set; }
        public int CompletedCount { get; set; }
    }

    public sealed class IntakeQueueItem
    {
        public Guid Id { get; set; }
        public string? TicketNumber { get; set; }
        public Guid CustomerId { get; set; }
        public string CustomerName { get; set; } = string.Empty;
        public Guid CycleId { get; set; }
        public string? Brand { get; set; }
        public string CycleModel { get; set; } = string.Empty;
        public string? SerialNumber { get; set; }
        public Guid StatusId { get; set; }
        public string Status { get; set; } = string.Empty;
        public Guid PriorityId { get; set; }
        public string Priority { get; set; } = string.Empty;
        public Guid? AssigneeId { get; set; }
        public string? AssigneeName { get; set; }
        public string? ContactPhone { get; set; }
        public string? ContactEmail { get; set; }
        public DateTime CreatedAt { get; set; }
    }

    public new class Response
    {
        public string Role { get; set; } = string.Empty;

        // Admin & Technician
        public int TotalTickets { get; set; }
        public int NewTickets { get; set; }
        public int AssignedTickets { get; set; }
        public int InProgressTickets { get; set; }
        public int CompletedTickets { get; set; }
        public int CancelledTickets { get; set; }
        public int OpenQueueTickets { get; set; }
        public int OtherOpenTickets { get; set; }
        public int UnexpectedStatusTickets { get; set; }

        public int TotalCustomers { get; set; }
        public int TotalCycles { get; set; }

        // Employee
        public int PendingTickets { get; set; }

        public PeriodMetadata Period { get; set; } = new();
        public List<ActivityBucket> Activity { get; set; } = new();
        public List<IntakeQueueItem> IntakeQueue { get; set; } = new();
    }
}
