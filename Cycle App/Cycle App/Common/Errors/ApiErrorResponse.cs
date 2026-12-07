using System.Text.Json.Serialization;

namespace Cycle_App.Common.Errors;

/// <summary>
/// Standard API error response envelope returned for all non-2xx error responses.
/// </summary>
public sealed class ApiErrorResponse
{
    public bool Success { get; init; } = false;

    public int StatusCode { get; init; }

    public ApiErrorBody Error { get; init; } = new();

    public string TraceId { get; init; } = string.Empty;

    public DateTime Timestamp { get; init; } = DateTime.UtcNow;

    public string Path { get; init; } = string.Empty;
}

/// <summary>
/// Core error payload containing a machine-readable code, category, message, and optional details.
/// </summary>
public sealed class ApiErrorBody
{
    public string Code { get; init; } = string.Empty;

    public string Type { get; init; } = string.Empty;

    public string Message { get; init; } = string.Empty;

    [JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)]
    public List<ApiErrorDetail>? Details { get; init; }
}

/// <summary>
/// Field-level or item-level error detail.
/// </summary>
public sealed class ApiErrorDetail
{
    [JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)]
    public string? Field { get; init; }

    public string Code { get; init; } = string.Empty;

    public string Message { get; init; } = string.Empty;
}
