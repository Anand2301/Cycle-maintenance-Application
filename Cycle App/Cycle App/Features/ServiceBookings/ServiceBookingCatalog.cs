using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;

namespace CycleMaintenance.Features.ServiceBookings;

/// <summary>
/// Authoritative server-side mapping for the 17 website service packages (D05)
/// and 7 bicycle disciplines sourced verbatim from freewheel-frontend-demo/src/data/bookingPackages.js.
/// Client-supplied display labels, prices, and internal DB service IDs are never trusted.
/// </summary>
public static class ServiceBookingCatalog
{
    public static readonly IReadOnlyDictionary<string, string> Packages =
        new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
        {
            ["srv-01"] = "General Bicycle Service",
            ["srv-02"] = "Premium Complete Service",
            ["srv-03"] = "Drivetrain Deep Clean & Tune",
            ["srv-04"] = "Hydraulic & Mechanical Brake Service",
            ["srv-05"] = "Bicycle Eco-Wash & Detailing",
            ["srv-06"] = "Performance & Race Service",
            ["srv-07"] = "Suspension Fork & Shock Service",
            ["srv-08"] = "Professional 3D Bike Fitting",
            ["srv-09"] = "Cleat Alignment & Fitting",
            ["srv-10"] = "Wheel Truing & Hub Overhaul",
            ["srv-11"] = "Tyre, Tube & Tubeless Conversion",
            ["srv-12"] = "E-Bike Diagnostics & Electrical Service",
            ["srv-13"] = "Custom Component & Accessories Installation",
            ["srv-14"] = "Comprehensive Bicycle Health Audit",
            ["srv-15"] = "Pre-Owned / Used Bike Inspection",
            ["srv-16"] = "Box Bike Unboxing & Pro Assembly",
            ["srv-17"] = "Emergency Roadside / Doorstep Assistance",
        };

    public static readonly IReadOnlyList<string> BicycleTypes =
    [
        "Road Bike",
        "Mountain Bike (MTB)",
        "Gravel / Adventure",
        "Hybrid / Commuter",
        "E-Bike / Electric",
        "Triathlon / TT",
        "BMX / Kids Bike",
    ];

    private static readonly Dictionary<string, string> BicycleTypeMap =
        BicycleTypes.ToDictionary(t => t, t => t, StringComparer.OrdinalIgnoreCase);

    private static readonly Regex IdempotencyKeyPattern =
        new(@"^[A-Za-z0-9._:\-]{8,100}$", RegexOptions.Compiled);

    private static readonly Regex StrictDatePattern =
        new(@"^\d{4}-\d{2}-\d{2}$", RegexOptions.Compiled);

    private static readonly Regex StrictTimePattern =
        new(@"^\d{2}:\d{2}(:\d{2})?$", RegexOptions.Compiled);

    public static TimeZoneInfo GetIstZone()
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

    public static DateTime GetIstNow(TimeProvider timeProvider) =>
        TimeZoneInfo.ConvertTimeFromUtc(timeProvider.GetUtcNow().UtcDateTime, GetIstZone());

    public static bool TryResolvePackage(string? rawCode, out string canonicalCode, out string snapshotName)
    {
        canonicalCode = string.Empty;
        snapshotName = string.Empty;
        if (string.IsNullOrWhiteSpace(rawCode)) return false;

        var trimmed = rawCode.Trim().ToLowerInvariant();
        if (!Packages.TryGetValue(trimmed, out var name)) return false;

        canonicalCode = trimmed;
        snapshotName = name;
        return true;
    }

    public static bool TryResolveBicycleType(string? rawType, out string canonicalType)
    {
        canonicalType = string.Empty;
        if (string.IsNullOrWhiteSpace(rawType)) return false;
        return BicycleTypeMap.TryGetValue(rawType.Trim(), out canonicalType!);
    }

    public static bool IsValidIdempotencyKey(string? raw) =>
        !string.IsNullOrWhiteSpace(raw) && IdempotencyKeyPattern.IsMatch(raw.Trim());

    public static bool TryParseLocalDate(string? raw, out DateOnly date)
    {
        date = default;
        if (string.IsNullOrWhiteSpace(raw)) return false;
        var trimmed = raw.Trim();
        return StrictDatePattern.IsMatch(trimmed) &&
               DateOnly.TryParseExact(trimmed, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out date);
    }

    public static bool TryParseLocalTime(string? raw, out TimeOnly time)
    {
        time = default;
        if (string.IsNullOrWhiteSpace(raw)) return false;
        var trimmed = raw.Trim();
        if (!StrictTimePattern.IsMatch(trimmed)) return false;
        var format = trimmed.Length == 5 ? "HH:mm" : "HH:mm:ss";
        return TimeOnly.TryParseExact(trimmed, format, CultureInfo.InvariantCulture, DateTimeStyles.None, out time);
    }

    public static string? NormalizeOptional(string? raw) =>
        string.IsNullOrWhiteSpace(raw) ? null : raw.Trim();

    public static string ComputeRequestFingerprint(
        string name,
        string normalizedPhone,
        string? email,
        string? address,
        string bicycleType,
        string? bicycleModel,
        string packageCode,
        DateOnly preferredDate,
        TimeOnly preferredTime,
        string? issueNotes)
    {
        var canonical = string.Join('|',
            name.Trim(),
            normalizedPhone,
            (email ?? string.Empty).Trim().ToLowerInvariant(),
            (address ?? string.Empty).Trim(),
            bicycleType,
            (bicycleModel ?? string.Empty).Trim(),
            packageCode,
            preferredDate.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            preferredTime.ToString("HH:mm:ss", CultureInfo.InvariantCulture),
            (issueNotes ?? string.Empty).Trim());

        return Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(canonical))).ToLowerInvariant();
    }

    public static readonly IReadOnlyList<string> EffectiveStatuses =
    [
        "Pending",
        "Confirmed",
        "In Progress",
        "Completed",
        "Cancelled",
    ];

    private static readonly Dictionary<string, string> EffectiveStatusMap =
        EffectiveStatuses.ToDictionary(s => s, s => s, StringComparer.OrdinalIgnoreCase);

    /// <summary>
    /// Canonical PostgreSQL expression for effective booking status, shared across
    /// list, summary, and detail semantics (D14 / D17 / Launch 07).
    /// Expects aliases r (ServiceBookingRequests), t (LEFT JOIN Tickets), ts (LEFT JOIN Statuses).
    /// </summary>
    public const string EffectiveStatusSqlExpr = """
        CASE
            WHEN LOWER(r.Status) = 'cancelled' THEN 'Cancelled'
            WHEN NULLIF(BTRIM(COALESCE(ts.Name, '')), '') IS NOT NULL THEN
                CASE
                    WHEN COALESCE(t.IsLocked, FALSE) = TRUE
                         OR LOWER(ts.Name) IN ('completed', 'delivered') THEN 'Completed'
                    WHEN LOWER(ts.Name) <> 'cancelled' THEN 'In Progress'
                    ELSE r.Status
                END
            ELSE r.Status
        END
        """;

    public static bool TryResolveEffectiveStatus(string? rawStatus, out string canonicalStatus)
    {
        canonicalStatus = string.Empty;
        if (string.IsNullOrWhiteSpace(rawStatus)) return false;
        return EffectiveStatusMap.TryGetValue(rawStatus.Trim(), out canonicalStatus!);
    }

    public static string DeriveEffectiveStatus(string storedStatus, string? ticketStatusName, bool? ticketIsLocked)
    {
        if (string.Equals(storedStatus, "Cancelled", StringComparison.OrdinalIgnoreCase))
            return "Cancelled";

        if (!string.IsNullOrWhiteSpace(ticketStatusName))
        {
            if (ticketIsLocked == true ||
                string.Equals(ticketStatusName, "Completed", StringComparison.OrdinalIgnoreCase) ||
                string.Equals(ticketStatusName, "Delivered", StringComparison.OrdinalIgnoreCase))
            {
                return "Completed";
            }

            if (!string.Equals(ticketStatusName, "Cancelled", StringComparison.OrdinalIgnoreCase))
            {
                return "In Progress";
            }
        }

        return storedStatus;
    }

    public static string MaskPhone(string normalized)
    {
        if (string.IsNullOrEmpty(normalized) || normalized.Length <= 6) return "******";
        return normalized[..3] + new string('*', normalized.Length - 7) + normalized[^4..];
    }
}
