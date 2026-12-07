using System.Text.Json;
using Npgsql;

namespace Cycle_App.Common.Errors;

/// <summary>
/// Global exception handling middleware that logs full technical details server-side
/// and returns a safe, standardized <see cref="ApiErrorResponse"/> to clients.
/// </summary>
public sealed class GlobalExceptionMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<GlobalExceptionMiddleware> _logger;

    public GlobalExceptionMiddleware(
        RequestDelegate next,
        ILogger<GlobalExceptionMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (OperationCanceledException) when (context.RequestAborted.IsCancellationRequested)
        {
            _logger.LogInformation(
                "Request cancelled by client. Method={Method}, Path={Path}, TraceId={TraceId}",
                context.Request.Method,
                context.Request.Path.Value,
                ApiErrorFactory.ResolveTraceId(context));
        }
        catch (BadHttpRequestException ex)
        {
            var traceId = ApiErrorFactory.ResolveTraceId(context);
            _logger.LogWarning(
                ex,
                "Malformed HTTP request. Method={Method}, Path={Path}, TraceId={TraceId}",
                context.Request.Method,
                context.Request.Path.Value,
                traceId);

            var error = ApiErrorFactory.Create(
                context,
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "The request body or parameters are malformed.");

            await ApiErrorFactory.WriteAsync(context, error, context.RequestAborted);
        }
        catch (JsonException ex)
        {
            var traceId = ApiErrorFactory.ResolveTraceId(context);
            _logger.LogWarning(
                ex,
                "Invalid JSON payload. Method={Method}, Path={Path}, TraceId={TraceId}",
                context.Request.Method,
                context.Request.Path.Value,
                traceId);

            var error = ApiErrorFactory.Create(
                context,
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "The request body contains invalid JSON.");

            await ApiErrorFactory.WriteAsync(context, error, context.RequestAborted);
        }
        catch (Exception ex) when (ex is NpgsqlException or TimeoutException)
        {
            var traceId = ApiErrorFactory.ResolveTraceId(context);
            var (statusCode, code, message, details) = DatabaseExceptionMapper.Map(ex);

            if (statusCode >= 500)
            {
                _logger.LogError(
                    ex,
                    "Database failure. StatusCode={StatusCode}, Code={Code}, Method={Method}, Path={Path}, TraceId={TraceId}",
                    statusCode,
                    code,
                    context.Request.Method,
                    context.Request.Path.Value,
                    traceId);
            }
            else
            {
                _logger.LogWarning(
                    ex,
                    "Database constraint violation mapped to client error. StatusCode={StatusCode}, Code={Code}, Method={Method}, Path={Path}, TraceId={TraceId}",
                    statusCode,
                    code,
                    context.Request.Method,
                    context.Request.Path.Value,
                    traceId);
            }

            var error = ApiErrorFactory.Create(context, statusCode, code, message, details);
            await ApiErrorFactory.WriteAsync(context, error, context.RequestAborted);
        }
        catch (Exception ex)
        {
            var traceId = ApiErrorFactory.ResolveTraceId(context);
            _logger.LogError(
                ex,
                "Unhandled exception. Method={Method}, Path={Path}, TraceId={TraceId}",
                context.Request.Method,
                context.Request.Path.Value,
                traceId);

            var error = ApiErrorFactory.Create(
                context,
                StatusCodes.Status500InternalServerError,
                ErrorCodes.InternalServerError,
                "An unexpected error occurred. Please try again later.");

            await ApiErrorFactory.WriteAsync(context, error, context.RequestAborted);
        }
    }
}
