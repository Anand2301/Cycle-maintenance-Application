using FastEndpoints;

namespace Cycle_App.Common.Errors;

/// <summary>
/// Convenience extensions for FastEndpoints handlers to emit standardized <see cref="ApiErrorResponse"/> payloads.
/// </summary>
public static class EndpointErrorExtensions
{
    public static Task SendErrorAsync(
        this IEndpoint endpoint,
        int statusCode,
        string code,
        string message,
        List<ApiErrorDetail>? details = null,
        CancellationToken ct = default)
    {
        var error = ApiErrorFactory.Create(endpoint.HttpContext, statusCode, code, message, details);
        return ApiErrorFactory.WriteAsync(endpoint.HttpContext, error, ct);
    }

    public static Task SendErrorAsync(
        this IEndpoint endpoint,
        int statusCode,
        string code,
        string message,
        string field,
        string detailCode,
        string detailMessage,
        CancellationToken ct = default)
    {
        var details = new List<ApiErrorDetail>
        {
            new()
            {
                Field = field,
                Code = detailCode,
                Message = detailMessage
            }
        };

        var error = ApiErrorFactory.Create(endpoint.HttpContext, statusCode, code, message, details);
        return ApiErrorFactory.WriteAsync(endpoint.HttpContext, error, ct);
    }
}
