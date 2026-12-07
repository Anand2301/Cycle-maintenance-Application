using System.Diagnostics;
using System.Text.Json;
using System.Text.Json.Serialization;
using FluentValidation.Results;

namespace Cycle_App.Common.Errors;

/// <summary>
/// Builds and writes standardized <see cref="ApiErrorResponse"/> payloads.
/// </summary>
public static class ApiErrorFactory
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
    };

    public static ApiErrorResponse Create(
        HttpContext httpContext,
        int statusCode,
        string code,
        string message,
        List<ApiErrorDetail>? details = null)
    {
        return new ApiErrorResponse
        {
            Success = false,
            StatusCode = statusCode,
            Error = new ApiErrorBody
            {
                Code = code,
                Type = ResolveErrorType(statusCode),
                Message = message,
                Details = details is { Count: > 0 } ? details : null
            },
            TraceId = ResolveTraceId(httpContext),
            Timestamp = DateTime.UtcNow,
            Path = httpContext.Request.Path.Value ?? "/"
        };
    }

    public static ApiErrorResponse FromValidationFailures(
        HttpContext httpContext,
        IReadOnlyCollection<ValidationFailure> failures,
        int statusCode = StatusCodes.Status400BadRequest)
    {
        var details = failures
            .Select(f => new ApiErrorDetail
            {
                Field = string.IsNullOrWhiteSpace(f.PropertyName) ? null : ToCamelCase(f.PropertyName),
                Code = MapValidationCode(f.ErrorCode),
                Message = f.ErrorMessage
            })
            .ToList();

        var (code, message) = statusCode switch
        {
            StatusCodes.Status401Unauthorized => (
                ErrorCodes.Unauthorized,
                details.FirstOrDefault()?.Message ?? "Authentication is required."),
            StatusCodes.Status403Forbidden => (
                ErrorCodes.Forbidden,
                details.FirstOrDefault()?.Message ?? "You do not have permission to perform this action."),
            StatusCodes.Status404NotFound => (
                ErrorCodes.NotFound,
                details.FirstOrDefault()?.Message ?? "The requested resource was not found."),
            StatusCodes.Status409Conflict => (
                ErrorCodes.Conflict,
                details.FirstOrDefault()?.Message ?? "The request conflicts with existing data."),
            StatusCodes.Status500InternalServerError => (
                ErrorCodes.InternalServerError,
                "An unexpected error occurred. Please try again later."),
            _ => (
                ErrorCodes.ValidationError,
                "The provided request contains invalid information.")
        };

        return Create(
            httpContext,
            statusCode,
            code,
            message,
            statusCode >= 500 ? null : details);
    }

    public static async Task WriteAsync(
        HttpContext httpContext,
        ApiErrorResponse response,
        CancellationToken ct = default)
    {
        if (httpContext.Response.HasStarted)
        {
            return;
        }

        httpContext.Response.StatusCode = response.StatusCode;
        httpContext.Response.ContentType = "application/json; charset=utf-8";

        await httpContext.Response.WriteAsJsonAsync(response, JsonOptions, ct);
    }

    public static string ResolveTraceId(HttpContext httpContext)
        => Activity.Current?.Id ?? httpContext.TraceIdentifier;

    public static string ResolveErrorType(int statusCode) => statusCode switch
    {
        StatusCodes.Status400BadRequest => "BadRequest",
        StatusCodes.Status401Unauthorized => "Unauthorized",
        StatusCodes.Status403Forbidden => "Forbidden",
        StatusCodes.Status404NotFound => "NotFound",
        StatusCodes.Status405MethodNotAllowed => "MethodNotAllowed",
        StatusCodes.Status409Conflict => "Conflict",
        StatusCodes.Status422UnprocessableEntity => "UnprocessableEntity",
        StatusCodes.Status429TooManyRequests => "TooManyRequests",
        StatusCodes.Status503ServiceUnavailable => "ServiceUnavailable",
        _ when statusCode >= 500 => "InternalServerError",
        _ => "Error"
    };

    private static string MapValidationCode(string? validatorErrorCode)
    {
        if (string.IsNullOrWhiteSpace(validatorErrorCode))
        {
            return "VALIDATION_FAILED";
        }

        return validatorErrorCode switch
        {
            "NotEmptyValidator" or "NotNullValidator" => "REQUIRED",
            "EmailValidator" or "AspNetCoreCompatibleEmailValidator" => "INVALID_EMAIL",
            "MinimumLengthValidator" => "MIN_LENGTH_NOT_MET",
            "MaximumLengthValidator" => "MAX_LENGTH_EXCEEDED",
            "LengthValidator" => "INVALID_LENGTH",
            "RegularExpressionValidator" => "INVALID_FORMAT",
            "GeneralErrors" => "INVALID_INPUT",
            _ => validatorErrorCode.ToUpperInvariant()
        };
    }

    private static string ToCamelCase(string value)
    {
        if (string.IsNullOrEmpty(value))
        {
            return value;
        }

        var segments = value.Split('.');
        for (var i = 0; i < segments.Length; i++)
        {
            var s = segments[i];
            if (s.Length > 0 && char.IsUpper(s[0]))
            {
                segments[i] = char.ToLowerInvariant(s[0]) + s[1..];
            }
        }

        return string.Join('.', segments);
    }
}
