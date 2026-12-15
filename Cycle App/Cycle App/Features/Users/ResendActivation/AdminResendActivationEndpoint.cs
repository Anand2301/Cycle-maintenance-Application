using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Users;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Email;
using Dapper;
using FastEndpoints;
using Microsoft.Extensions.Options;

namespace Cycle_App.Features.Users.ResendActivation;

public class AdminResendActivationResponse
{
    public Guid UserId { get; set; }
    public bool ActivationEmailSent { get; set; }
    public string Message { get; set; } = string.Empty;
}

public class AdminResendActivationEndpoint : EndpointWithoutRequest<AdminResendActivationResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly IAccountActivationService _activationService;
    private readonly IEmailService _emailService;
    private readonly FrontendSettings _frontendSettings;
    private readonly ActivationPolicySettings _policySettings;
    private readonly ILogger<AdminResendActivationEndpoint> _logger;

    public AdminResendActivationEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser,
        IAccountActivationService activationService,
        IEmailService emailService,
        IOptions<FrontendSettings> frontendSettings,
        IOptions<ActivationPolicySettings> policySettings,
        ILogger<AdminResendActivationEndpoint> logger)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
        _activationService = activationService;
        _emailService = emailService;
        _frontendSettings = frontendSettings.Value;
        _policySettings = policySettings.Value;
        _logger = logger;
    }

    public override void Configure()
    {
        Post("/api/users/{id}/resend-activation");
        Roles("Admin");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var userId = Route<Guid>("id");
        if (userId == Guid.Empty)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "Invalid user ID.",
                "id",
                ErrorCodes.InvalidInputFormat,
                "User ID must be a valid non-empty GUID.",
                ct);
            return;
        }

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

        string? rawToken = null;
        string? targetEmail = null;
        string targetFirstName = string.Empty;

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

        try
        {
            const string lockUserSql = """
                SELECT Id, FirstName, Email, IsActive, DeletedAt, TokenVersion
                FROM Users
                WHERE Id = @UserId
                FOR UPDATE;
                """;

            var user = await connection.QuerySingleOrDefaultAsync<LockedUserRow>(
                new CommandDefinition(lockUserSql, new { UserId = userId }, transaction: transaction, cancellationToken: ct));

            if (user is null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.UserNotFound,
                    "User not found.",
                    "id",
                    ErrorCodes.UserNotFound,
                    "User not found.",
                    ct);
                return;
            }

            if (user.DeletedAt.HasValue || (!user.IsActive && !UserLifecycleHelper.IsPendingActivation(user.IsActive, user.DeletedAt, user.TokenVersion)))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "Administratively deactivated accounts cannot receive activation links.",
                    "id",
                    ErrorCodes.Conflict,
                    "Administratively deactivated accounts cannot receive activation links.",
                    ct);
                return;
            }

            if (user.IsActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "Account is already active.",
                    "id",
                    ErrorCodes.Conflict,
                    "Account is already active.",
                    ct);
                return;
            }

            if (string.IsNullOrWhiteSpace(user.Email))
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.ValidationError,
                    "Account does not have a valid activation email address.",
                    "email",
                    ErrorCodes.ValidationError,
                    "Account does not have a valid activation email address.",
                    ct);
                return;
            }

            var policyCheck = await ActivationRecoveryHelper.CheckIssuancePolicyAsync(
                connection,
                transaction,
                user.Id,
                _policySettings,
                ct);

            if (!policyCheck.Allowed)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status429TooManyRequests,
                    ErrorCodes.RateLimitExceeded,
                    policyCheck.Reason!,
                    "id",
                    ErrorCodes.RateLimitExceeded,
                    policyCheck.Reason!,
                    ct);
                return;
            }

            rawToken = await _activationService.CreateActivationTokenAsync(connection, transaction, user.Id, ct);
            targetEmail = user.Email;
            targetFirstName = user.FirstName;

            await transaction.CommitAsync(ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }

        var emailSent = await ActivationRecoveryHelper.TrySendActivationEmailAsync(
            _emailService,
            _logger,
            userId,
            targetEmail!,
            targetFirstName,
            activationBaseUrl,
            rawToken!,
            ct);

        await Send.OkAsync(
            new AdminResendActivationResponse
            {
                UserId = userId,
                ActivationEmailSent = emailSent,
                Message = emailSent
                    ? "Activation email has been resent."
                    : "Activation token was issued, but email delivery failed."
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
