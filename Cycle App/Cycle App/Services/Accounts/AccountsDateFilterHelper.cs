namespace CycleMaintenance.Services.Accounts;

public static class AccountsDateFilterHelper
{
    private static readonly TimeZoneInfo IstZone = TimeZoneInfo.FindSystemTimeZoneById("Asia/Kolkata");

    public static DateOnly TodayIst() =>
        DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, IstZone));

    public static (DateOnly FromDate, DateOnly ToDate, string PeriodLabel) ResolveRange(
        string? period,
        DateOnly? fromDate,
        DateOnly? toDate)
    {
        var today = TodayIst();
        var normalized = (period ?? "monthly").Trim().ToLowerInvariant();

        if (fromDate.HasValue || toDate.HasValue)
        {
            var start = fromDate ?? toDate!.Value;
            var end = toDate ?? fromDate!.Value;
            if (end < start)
                throw new ArgumentException("ToDate must be greater than or equal to FromDate.");
            if (end.DayNumber - start.DayNumber > 3660)
                throw new ArgumentException("Date range cannot exceed 10 years.");
            return (start, end, "custom");
        }

        return normalized switch
        {
            "weekly" => (today.AddDays(-6), today, "weekly"),
            "fy" => ResolveIndianFy(today),
            _ => (new DateOnly(today.Year, today.Month, 1), today, "monthly"),
        };
    }

    public static (DateOnly FromDate, DateOnly ToDate, string PeriodLabel) ResolveIndianFy(DateOnly referenceDate)
    {
        var fyStartYear = referenceDate.Month >= 4 ? referenceDate.Year : referenceDate.Year - 1;
        return (new DateOnly(fyStartYear, 4, 1), new DateOnly(fyStartYear + 1, 3, 31), "fy");
    }
}
