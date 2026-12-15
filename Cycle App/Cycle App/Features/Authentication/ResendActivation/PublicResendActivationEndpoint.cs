using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Users;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Email;
using Dapper;
using FastEndpoints;
using FluentValidation;
using Microsoft.Extensions.Options;

namespace CycleMaintenance.Features.Authentication.ResendActivation;

public class PublicResendActivationRequest
{
    public string Email { get; set; } = string.Empty;
}

public class PublicResendActivationValidator : Validator<PublicResendActivationRequest>
{
    public PublicResendActivationValidator()
    {
        RuleFor(x => x.Email)
            .NotEmpty()
            .WithMessage("Email is required.")
            .EmailAddress()
            .WithMessage("Please provide a valid email address.")
            .MaximumLength(255)
            .WithMessage("Email cannot exceed 255 characters.");
    }
}

public class PublicResendActivationResponse
{
    public string Message { get; set; } = string.Empty;
}

public class PublicResendActivationEndpoint : Endpoint<PublicResendActivationRequest, PublicResendActivationResponse>
{
    private const string GenericResponseMessage =
        "If an eligible pending account exists for that email, a new activation link has been sent.";

    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly IAccountActivationService _activationService;
    private readonly IEmailService _emailService;
    private readonly FrontendSettings _frontendSettings;
    private readonly ActivationPolicySettings _policySettings;
    private readonly ILogger<PublicResendActivationEndpoint> _logger;

    public PublicResendActivationEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        IAccountActivationService activationService,
        IEmailService emailService,
        IOptions<FrontendSettings> frontendSettings,
        IOptions<ActivationPolicySettings> policySettings,
        ILogger<PublicResendActivationEndpoint> logger)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _activationService = activationService;
        _emailService = emailService;
        _frontendSettings = frontendSettings.Value;
        _policySettings = policySettings.Value;
        _logger = logger;
    }

    public override void Configure()
    {
        Post("/api/auth/resend-activation");
        AllowAnonymous();
        Options(x => x.RequireRateLimiting("ActivationResendPolicy"));
    }

    public override async Task HandleAsync(PublicResendActivationRequest req, CancellationToken ct)
    {
        if (!ActivationRecoveryHelper.TryBuildActivationBaseUrl(_frontendSettings, out var activationBaseUrl) ||
            activationBaseUrl is null)
        {
            await this.SendErrorAsync(
                StatusCodes.Status503ServiceUnavailable,
                ErrorCodes.ConfigurationError,
                "Account activation destination is not configured.",
                "frontend",
                ErrorCodes.ConfigurationError,
                "Frontend activation URL is not configured.",
                ct);
            return;
        }

        Guid? issuedUserId = null;
        string? targetEmail = null;
        string? targetFirstName = null;
        string? rawToken = null;

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        try
        {
            const string lockUserSql = """
                SELECT Id, FirstName, Email, IsActive, DeletedAt, TokenVersion
                FROM Users
                WHERE LOWER(TRIM(Email)) = LOWER(TRIM(@Email))
                  AND DeletedAt IS NULL
                FOR UPDATE;
                """;

            var user = await connection.QuerySingleOrDefaultAsync<LockedUserRow>(
                new CommandDefinition(lockUserSql, new { req.Email }, transaction: transaction, cancellationToken: ct));

            if (user is not null &&
                UserLifecycleHelper.IsPendingActivation(user.IsActive, user.DeletedAt, user.TokenVersion) &&
                !string.IsNullOrWhiteSpace(user.Email))
            {
                var policyCheck = await ActivationRecoveryHelper.CheckIssuancePolicyAsync(
                    connection,
                    transaction,
                    user.Id,
                    _policySettings,
                    ct);

                if (policyCheck.Allowed)
                {
                    rawToken = await _activationService.CreateActivationTokenAsync(connection, transaction, user.Id, ct);
                    issuedUserId = user.Id;
                    targetEmail = user.Email;
                    targetFirstName = user.FirstName;
                }
            }

            await transaction.CommitAsync(ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }

        if (issuedUserId.HasValue && rawToken is not null && targetEmail is not null && targetFirstName is not null)
        {
            await ActivationRecoveryHelper.TrySendActivationEmailAsync(
                _emailService,
                _logger,
                issuedUserId.Value,
                targetEmail,
                targetFirstName,
                activationBaseUrl,
                rawToken,
                ct);
        }

        await Send.OkAsync(
            new PublicResendActivationResponse
            {
                Message = GenericResponseMessage
            },
            ct);
    }

    private sealed class LockedUserRow
    {
        public Guid Id { get; set; }
        public string FirstName { get; set; } = string.Empty;
        public string? Email { get; set; }
        public bool IsActive { get; set; }
        public DateTime? DeletedAt { get; set; }
        public int TokenVersion { get; set; }
    }
}
