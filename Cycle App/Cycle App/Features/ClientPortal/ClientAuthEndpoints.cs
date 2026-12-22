using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.ClientPortal;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.ClientPortal;

public class RequestOtpEndpoint : Endpoint<RequestOtpEndpoint.Request, RequestOtpEndpoint.Response>
{
    private readonly CustomerOtpService _otpService;

    public RequestOtpEndpoint(CustomerOtpService otpService)
    {
        _otpService = otpService;
    }

    public override void Configure()
    {
        Post("/api/client/auth/request-otp");
        AllowAnonymous();
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        var normalizedChannel = CustomerOtpService.NormalizeChannel(req.Channel);
        if (normalizedChannel is null)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.ValidationError,
                "Unsupported OTP channel. Please select SMS or WhatsApp.",
                "channel",
                ErrorCodes.ValidationError,
                "Unsupported OTP channel.",
                ct);
            return;
        }

        var ip = HttpContext.Connection.RemoteIpAddress?.ToString();
        var (providerAvailable, rateLimited, message) = await _otpService.RequestOtpAsync(req.Phone, normalizedChannel, ip, ct);

        if (!providerAvailable)
        {
            await this.SendErrorAsync(
                StatusCodes.Status503ServiceUnavailable,
                "OTP_PROVIDER_UNAVAILABLE",
                message,
                ct: ct);
            return;
        }

        if (rateLimited)
        {
            await this.SendErrorAsync(
                StatusCodes.Status429TooManyRequests,
                ErrorCodes.RateLimitExceeded,
                message,
                ct: ct);
            return;
        }

        await Send.OkAsync(new Response
        {
            Message = message,
            Channel = normalizedChannel,
            ExpiresInSeconds = CustomerOtpService.OtpExpiryMinutes * 60,
            ResendCooldownSeconds = CustomerOtpService.ResendCooldownSeconds
        }, ct);
    }

    public class Request
    {
        public string Phone { get; set; } = string.Empty;
        public string? Channel { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.Phone).NotEmpty().MaximumLength(25);
            RuleFor(x => x.Channel).MaximumLength(20);
        }
    }

    public new class Response
    {
        public string Message { get; set; } = string.Empty;
        public string Channel { get; set; } = "SMS";
        public int ExpiresInSeconds { get; set; }
        public int ResendCooldownSeconds { get; set; }
    }
}

public class VerifyOtpEndpoint : Endpoint<VerifyOtpEndpoint.Request, VerifyOtpEndpoint.Response>
{
    private readonly CustomerOtpService _otpService;

    public VerifyOtpEndpoint(CustomerOtpService otpService)
    {
        _otpService = otpService;
    }

    public override void Configure()
    {
        Post("/api/client/auth/verify-otp");
        AllowAnonymous();
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        var (success, token, customerId, customerName, error) = await _otpService.VerifyOtpAsync(req.Phone, req.Otp, ct);
        if (!success)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, error, ct: ct);
            return;
        }

        await Send.OkAsync(new Response
        {
            AccessToken = token!,
            CustomerId = customerId!.Value,
            CustomerName = customerName!
        }, ct);
    }

    public class Request
    {
        public string Phone { get; set; } = string.Empty;
        public string Otp { get; set; } = string.Empty;
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.Phone).NotEmpty().MaximumLength(25);
            RuleFor(x => x.Otp).NotEmpty().Length(6);
        }
    }

    public new class Response
    {
        public string AccessToken { get; set; } = string.Empty;
        public Guid CustomerId { get; set; }
        public string CustomerName { get; set; } = string.Empty;
        public string Role { get; set; } = "Customer";
    }
}

public class ClientLogoutEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;

    public ClientLogoutEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser)
    {
        _db = db;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Post("/api/client/auth/logout");
        Roles("Customer");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        await conn.ExecuteAsync(new CommandDefinition(
            "UPDATE public.CustomerProfiles SET TokenVersion = TokenVersion + 1 WHERE Id = @Id;",
            new { Id = customerId }, cancellationToken: ct));

        await Send.OkAsync(new { loggedOut = true }, ct);
    }
}

internal static class ClientPortalGuard
{
    public static bool TryGetCustomerId(IEndpoint endpoint, ICurrentUserService currentUser, out Guid customerId)
    {
        customerId = Guid.Empty;
        var scope = endpoint.HttpContext.User.FindFirst("token_scope")?.Value;
        if (!string.Equals(scope, "customer", StringComparison.Ordinal)) return false;
        if (currentUser.UserId == Guid.Empty) return false;
        customerId = currentUser.UserId;
        return true;
    }
}
