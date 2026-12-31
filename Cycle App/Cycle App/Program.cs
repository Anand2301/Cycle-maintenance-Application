
using System.Net;
using System.Text;
using System.Threading.RateLimiting;
using Cycle_App.Common.Errors;
using Cycle_App.Configuration;
using Cycle_App.Data;
using Cycle_App.Features.Tickets.CompleteTicket;
using Cycle_App.Services.WhatsApp;
using CycleMaintenance.Services.Accounts;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using CycleMaintenance.Services.ClientPortal;
using CycleMaintenance.Services.Email;
using CycleMaintenance.Services.PurchasesAndInventory;
using FastEndpoints;
using FastEndpoints.Swagger;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.IdentityModel.Tokens;

var builder = WebApplication.CreateBuilder(args);

var runtimeListenUrl = RuntimeDeploymentExtensions.ResolveRuntimeListenUrl(
    Environment.GetEnvironmentVariable("PORT"),
    Environment.GetEnvironmentVariable("ASPNETCORE_URLS"),
    Environment.GetEnvironmentVariable("ASPNETCORE_HTTP_PORTS"));
if (runtimeListenUrl is not null)
{
    builder.WebHost.UseUrls(runtimeListenUrl);
}

if (!builder.Environment.IsDevelopment() &&
    string.Equals(Environment.GetEnvironmentVariable("CYCLE_USE_LOCAL_USER_SECRETS"), "true", StringComparison.OrdinalIgnoreCase))
{
    builder.Configuration.AddUserSecrets<Program>(optional: true);
}

// FastEndpoints + Swagger (Swagger middleware enabled in Development/Testing only)
builder.Services
    .AddFastEndpoints()
    .SwaggerDocument();

// Database
builder.Services.AddSingleton<IDbConnectionFactory, DbConnectionFactory>();

// Application Services
builder.Services.Configure<WhatsAppSettings>(
    builder.Configuration.GetSection(WhatsAppSettings.SectionName));
var whatsAppSettings = builder.Configuration
    .GetSection(WhatsAppSettings.SectionName)
    .Get<WhatsAppSettings>() ?? new WhatsAppSettings();
whatsAppSettings.Validate();

builder.Services.AddHttpClient<IWhatsAppCloudApiClient, WhatsAppCloudApiClient>();
builder.Services.AddScoped<IWhatsAppService, WhatsAppService>();
builder.Services.AddScoped<IPasswordHasher, Argon2PasswordHasher>();
builder.Services.AddScoped<IAccountActivationService, AccountActivationService>();
builder.Services.AddScoped<IJwtService, JwtService>();
builder.Services.AddSingleton<ICompletionTransactionHook, NoOpCompletionTransactionHook>();
builder.Services.AddScoped<IInventoryValuationService, InventoryValuationService>();
builder.Services.AddScoped<IJournalPostingService, JournalPostingService>();
builder.Services.AddSingleton<IPurchasePostingHook, NoOpPurchasePostingHook>();
builder.Services.AddScoped<IBillingJournalService, BillingJournalService>();
builder.Services.AddScoped<ITicketPartStockService, TicketPartStockService>();
builder.Services.AddSingleton<IBillingPostingHook, NoOpBillingPostingHook>();
builder.Services.AddScoped<AccountsReportingService>();
builder.Services.AddScoped<IExpensePostingService, ExpensePostingService>();
builder.Services.AddSingleton<IExpensePostingHook, NoOpExpensePostingHook>();
builder.Services.AddSingleton(TimeProvider.System);
if (whatsAppSettings.IsActiveMode)
{
    builder.Services.TryAddScoped<ICustomerOtpSender, WhatsAppCloudApiOtpSender>();
}
else
{
    builder.Services.TryAddScoped<ICustomerOtpSender, DisabledCustomerOtpSender>();
}
builder.Services.AddScoped<CustomerOtpService>();
builder.Services.AddScoped<CustomerNotificationService>();
builder.Services.AddHostedService<ServiceReminderHostedService>();
builder.Services.AddScoped<ITokenUserValidationService, TokenUserValidationService>();
builder.Services.AddScoped<ICurrentUserService, CurrentUserService>();
builder.Services.AddScoped<IEmailService, EmailService>();

// Frontend & Email Settings
builder.Services.Configure<FrontendSettings>(
    builder.Configuration.GetSection("Frontend"));
builder.Services.Configure<ActivationPolicySettings>(
    builder.Configuration.GetSection("ActivationPolicy"));
builder.Services.Configure<EmailSettings>(
    builder.Configuration.GetSection("Email"));

// Rate Limiting for password reset endpoints
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.OnRejected = async (context, cancellationToken) =>
    {
        if (context.Lease.TryGetMetadata(MetadataName.RetryAfter, out var retryAfter))
        {
            context.HttpContext.Response.Headers.RetryAfter =
                Math.Ceiling(retryAfter.TotalSeconds).ToString(System.Globalization.CultureInfo.InvariantCulture);
        }

        var error = ApiErrorFactory.Create(
            context.HttpContext,
            StatusCodes.Status429TooManyRequests,
            ErrorCodes.RateLimitExceeded,
            "Too many requests. Please try again later.");

        await ApiErrorFactory.WriteAsync(context.HttpContext, error, cancellationToken);
    };

    options.AddPolicy("PasswordResetPolicy", httpContext =>
    {
        var remoteIp = httpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";
        var partitionKey = $"{httpContext.Request.Path}:{remoteIp}";

        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey,
            _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 10,
                Window = TimeSpan.FromMinutes(15),
                QueueLimit = 0,
                AutoReplenishment = true
            });
    });

    options.AddPolicy("ActivationResendPolicy", httpContext =>
    {
        var remoteIp = httpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";
        var partitionKey = $"{httpContext.Request.Path}:{remoteIp}";

        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey,
            _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 10,
                Window = TimeSpan.FromMinutes(15),
                QueueLimit = 0,
                AutoReplenishment = true
            });
    });

    options.AddPolicy("PublicRolesPolicy", httpContext =>
    {
        var remoteIp = httpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";
        var partitionKey = $"{httpContext.Request.Path}:{remoteIp}";

        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey,
            _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 30,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
                AutoReplenishment = true
            });
    });

    options.AddPolicy("InquiryPolicy", httpContext =>
    {
        var remoteIp = httpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";
        var partitionKey = $"{httpContext.Request.Path}:{remoteIp}";

        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey,
            _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 10,
                Window = TimeSpan.FromMinutes(15),
                QueueLimit = 0,
                AutoReplenishment = true
            });
    });
});


// JWT Settings
builder.Services.Configure<JwtSettings>(
    builder.Configuration.GetSection("Jwt"));

var jwtSettings = builder.Configuration
    .GetSection("Jwt")
    .Get<JwtSettings>()
    ?? throw new InvalidOperationException(
        "JWT configuration section is missing.");

if (string.IsNullOrWhiteSpace(jwtSettings.Secret))
{
    throw new InvalidOperationException(
        "JWT Secret is empty. Check appsettings.json.");
}

if (Encoding.UTF8.GetByteCount(jwtSettings.Secret) < 32)
{
    throw new InvalidOperationException(
        "JWT Secret must be at least 32 bytes.");
}

if (string.IsNullOrWhiteSpace(jwtSettings.Issuer) ||
    string.IsNullOrWhiteSpace(jwtSettings.Audience))
{
    throw new InvalidOperationException(
        "JWT Issuer or Audience is missing.");
}

builder.Services.AddSignalR();
builder.Services.AddSingleton<CycleMaintenance.Features.ServiceBookings.WorkshopConnectionRegistry>();
builder.Services.AddSingleton<CycleMaintenance.Features.ServiceBookings.IServiceBookingLiveNotifier, CycleMaintenance.Features.ServiceBookings.SignalRServiceBookingLiveNotifier>();

// Durable Service Booking Email Outbox & Resend HTTPS Transport (Gate B)
builder.Services.Configure<CycleMaintenance.Features.ServiceBookings.BookingEmailSettings>(
    builder.Configuration.GetSection(CycleMaintenance.Features.ServiceBookings.BookingEmailSettings.SectionName));
var bookingEmailSettings = builder.Configuration
    .GetSection(CycleMaintenance.Features.ServiceBookings.BookingEmailSettings.SectionName)
    .Get<CycleMaintenance.Features.ServiceBookings.BookingEmailSettings>()
    ?? new CycleMaintenance.Features.ServiceBookings.BookingEmailSettings();
bookingEmailSettings.Validate();
builder.Services.AddSingleton<CycleMaintenance.Features.ServiceBookings.ServiceBookingNotificationOutboxRepository>();
builder.Services.AddHttpClient<
    CycleMaintenance.Features.ServiceBookings.IServiceBookingEmailTransport,
    CycleMaintenance.Features.ServiceBookings.ResendBookingEmailTransport>(client =>
{
    client.Timeout = TimeSpan.FromSeconds(Math.Clamp(bookingEmailSettings.HttpTimeoutSeconds, 3, 60));
});
builder.Services.AddHostedService<CycleMaintenance.Features.ServiceBookings.ServiceBookingEmailDispatcher>();

// JWT Authentication
builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters =
            new TokenValidationParameters
            {
                ValidateIssuer = true,
                ValidIssuer = jwtSettings.Issuer,

                ValidateAudience = true,
                ValidAudiences = new[] { jwtSettings.Audience, $"{jwtSettings.Audience}:customer" },

                ValidateLifetime = true,
                ClockSkew = TimeSpan.Zero,

                IssuerSigningKey = new SymmetricSecurityKey(
                    Encoding.UTF8.GetBytes(jwtSettings.Secret)),

                ValidateIssuerSigningKey = true,
                RoleClaimType = System.Security.Claims.ClaimTypes.Role
            };

        options.Events = new JwtBearerEvents
        {
            OnMessageReceived = context =>
            {
                // Extract access_token query string ONLY on the exact SignalR hub path.
                var path = context.HttpContext.Request.Path;
                if (path.StartsWithSegments("/hubs/workshop-notifications", StringComparison.OrdinalIgnoreCase))
                {
                    var accessToken = context.Request.Query["access_token"];
                    if (!string.IsNullOrWhiteSpace(accessToken))
                    {
                        context.Token = accessToken;
                    }
                }
                return Task.CompletedTask;
            },
            OnTokenValidated = async context =>
            {
                var validator = context.HttpContext.RequestServices
                    .GetRequiredService<ITokenUserValidationService>();

                var result = await validator.ValidateAsync(
                    context.Principal,
                    context.HttpContext.RequestAborted);

                if (result.Outcome == TokenValidationOutcome.Unavailable)
                {
                    context.HttpContext.Items[TokenUserValidationService.ValidationUnavailableItemKey] = true;
                    context.Fail(result.FailureReason ?? "Authentication validation unavailable.");
                }
                else if (result.Outcome == TokenValidationOutcome.Unauthorized)
                {
                    context.Fail(result.FailureReason ?? "User is not authorized.");
                }
            },
            OnChallenge = async context =>
            {
                context.HandleResponse();

                if (context.HttpContext.Items.ContainsKey(TokenUserValidationService.ValidationUnavailableItemKey))
                {
                    var unavailableError = ApiErrorFactory.Create(
                        context.HttpContext,
                        StatusCodes.Status503ServiceUnavailable,
                        ErrorCodes.DatabaseError,
                        "Authentication service is temporarily unavailable.");

                    await ApiErrorFactory.WriteAsync(
                        context.HttpContext,
                        unavailableError,
                        context.HttpContext.RequestAborted);
                    return;
                }

                var hasAuthHeader = !string.IsNullOrWhiteSpace(
                    context.Request.Headers.Authorization);

                var (code, message) = context.AuthenticateFailure switch
                {
                    SecurityTokenExpiredException => (
                        ErrorCodes.SessionExpired,
                        "Your session has expired. Please log in again."),
                    not null => (
                        ErrorCodes.InvalidToken,
                        "Invalid authentication token."),
                    _ when !hasAuthHeader => (
                        ErrorCodes.TokenMissing,
                        "Authentication token is missing."),
                    _ => (
                        ErrorCodes.Unauthorized,
                        "Authentication is required to access this resource.")
                };

                var error = ApiErrorFactory.Create(
                    context.HttpContext,
                    StatusCodes.Status401Unauthorized,
                    code,
                    message);

                await ApiErrorFactory.WriteAsync(
                    context.HttpContext,
                    error,
                    context.HttpContext.RequestAborted);
            },
            OnForbidden = async context =>
            {
                var error = ApiErrorFactory.Create(
                    context.HttpContext,
                    StatusCodes.Status403Forbidden,
                    ErrorCodes.Forbidden,
                    "You do not have permission to access this resource.");

                await ApiErrorFactory.WriteAsync(
                    context.HttpContext,
                    error,
                    context.HttpContext.RequestAborted);
            }
        };
    });



// Authorization
builder.Services.AddAuthorization(options =>
{
    options.AddPolicy("AdminOnly", policy =>
        policy.RequireRole("Admin"));

    options.AddPolicy("TechnicianOrAdmin", policy =>
        policy.RequireRole("Admin", "Employee", "Technician"));

    options.AddPolicy("WorkshopStaffNotifications", policy =>
        policy.RequireAuthenticatedUser()
              .RequireRole("Admin", "Manager", "Employee", "Technician"));
});

// CORS (validated explicit origins from configuration; no wildcard or localhost fallback in production)
var allowedCorsOrigins = RuntimeDeploymentExtensions.ResolveCorsAllowedOrigins(
    builder.Configuration,
    builder.Environment);

builder.Services.AddCors(options =>
{
    options.AddPolicy("Frontend", policy =>
    {
        if (allowedCorsOrigins.Length > 0)
        {
            policy
                .WithOrigins(allowedCorsOrigins)
                .AllowAnyHeader()
                .AllowAnyMethod()
                .AllowCredentials();
        }
    });
});

// Conditional trusted forwarded headers (disabled unless explicit KnownProxies/KnownNetworks provided)
var forwardedHeadersOptions = new Microsoft.AspNetCore.Builder.ForwardedHeadersOptions();
var useForwardedHeaders = RuntimeDeploymentExtensions.TryConfigureTrustedForwardedHeaders(
    forwardedHeadersOptions,
    builder.Configuration);

var app = builder.Build();

// Middleware
if (useForwardedHeaders)
{
    app.UseForwardedHeaders(forwardedHeadersOptions);
}
app.UseCors("Frontend");
app.UseMiddleware<GlobalExceptionMiddleware>();
app.UseStatusCodePages(async statusCodeContext =>
{
    var httpContext = statusCodeContext.HttpContext;
    if (httpContext.Response.HasStarted)
    {
        return;
    }

    var statusCode = httpContext.Response.StatusCode;
    if (statusCode < 400)
    {
        return;
    }

    var (code, message) = statusCode switch
    {
        StatusCodes.Status400BadRequest => (ErrorCodes.BadRequest, "The request could not be processed."),
        StatusCodes.Status401Unauthorized => (ErrorCodes.Unauthorized, "Authentication is required to access this resource."),
        StatusCodes.Status403Forbidden => (ErrorCodes.Forbidden, "You do not have permission to access this resource."),
        StatusCodes.Status404NotFound => (ErrorCodes.RouteNotFound, "The requested endpoint or resource was not found."),
        StatusCodes.Status405MethodNotAllowed => (ErrorCodes.MethodNotAllowed, "The HTTP method is not allowed for this endpoint."),
        StatusCodes.Status409Conflict => (ErrorCodes.Conflict, "The request conflicts with the current state of the resource."),
        StatusCodes.Status429TooManyRequests => (ErrorCodes.RateLimitExceeded, "Too many requests. Please try again later."),
        _ when statusCode >= 500 => (ErrorCodes.InternalServerError, "An unexpected error occurred. Please try again later."),
        _ => (ErrorCodes.BadRequest, "The request failed.")
    };

    var error = ApiErrorFactory.Create(httpContext, statusCode, code, message);
    await ApiErrorFactory.WriteAsync(httpContext, error, httpContext.RequestAborted);
});

var isDevOrTest = app.Environment.IsDevelopment() || app.Environment.IsEnvironment("Testing");

if (!isDevOrTest)
{
    app.Use(async (context, next) =>
    {
        if (context.Request.Path.StartsWithSegments("/api/test", StringComparison.OrdinalIgnoreCase))
        {
            context.Response.StatusCode = StatusCodes.Status404NotFound;
            return;
        }

        await next(context);
    });
}

app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();

app.UseFastEndpoints(c =>
{
    c.Errors.ResponseBuilder = (failures, ctx, statusCode) =>
        ApiErrorFactory.FromValidationFailures(ctx, failures, statusCode);
});

app.MapHub<CycleMaintenance.Features.ServiceBookings.WorkshopNotificationsHub>("/hubs/workshop-notifications", options =>
    {
        options.CloseOnAuthenticationExpiration = true;
    })
    .RequireAuthorization("WorkshopStaffNotifications");

var swaggerOptIn = string.Equals(
    Environment.GetEnvironmentVariable("CYCLE_ENABLE_SWAGGER"),
    "true",
    StringComparison.OrdinalIgnoreCase);

var configuredUrls = Environment.GetEnvironmentVariable("ASPNETCORE_URLS") ?? string.Empty;
var hasWildcardListener =
    configuredUrls.Contains("0.0.0.0", StringComparison.OrdinalIgnoreCase) ||
    configuredUrls.Contains("+", StringComparison.Ordinal) ||
    configuredUrls.Contains("*", StringComparison.Ordinal);

if (isDevOrTest || (swaggerOptIn && !hasWildcardListener))
{
    if (!isDevOrTest)
    {
        app.Use(async (context, next) =>
        {
            if (context.Request.Path.StartsWithSegments("/swagger", StringComparison.OrdinalIgnoreCase))
            {
                var remoteIp = context.Connection.RemoteIpAddress;
                var isLoopbackRemote = remoteIp is null || IPAddress.IsLoopback(remoteIp);
                var reqHost = context.Request.Host.Host;
                var isLoopbackHost =
                    string.Equals(reqHost, "localhost", StringComparison.OrdinalIgnoreCase) ||
                    string.Equals(reqHost, "127.0.0.1", StringComparison.OrdinalIgnoreCase) ||
                    string.Equals(reqHost, "::1", StringComparison.OrdinalIgnoreCase);

                if (!isLoopbackRemote || !isLoopbackHost)
                {
                    context.Response.StatusCode = StatusCodes.Status404NotFound;
                    return;
                }
            }

            await next(context);
        });
    }

    app.UseSwaggerGen();
}

// Minimal unauthenticated health endpoints (no business data, credentials, or stack traces)
app.MapGet("/health", () => Results.Ok(new { status = "healthy" })).AllowAnonymous();
app.MapGet("/health/live", () => Results.Ok(new { status = "live" })).AllowAnonymous();
app.MapGet("/health/ready", async (IDbConnectionFactory dbFactory, CancellationToken ct) =>
{
    using var timeoutCts = CancellationTokenSource.CreateLinkedTokenSource(ct);
    timeoutCts.CancelAfter(TimeSpan.FromSeconds(3));
    try
    {
        await using var conn = await dbFactory.CreateOpenConnectionAsync(timeoutCts.Token);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT 1";
        cmd.CommandTimeout = 3;
        await cmd.ExecuteScalarAsync(timeoutCts.Token);
        return Results.Ok(new { status = "ready" });
    }
    catch
    {
        return Results.Json(new { status = "unavailable" }, statusCode: StatusCodes.Status503ServiceUnavailable);
    }
}).AllowAnonymous();

app.Run();

public partial class Program { }
