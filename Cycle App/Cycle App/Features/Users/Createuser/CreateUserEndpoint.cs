using System.Net;
using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Email;
using Dapper;
using FastEndpoints;
using Microsoft.Extensions.Options;

namespace CycleMaintenance.Features.Users.CreateUser;

public class CreateUserEndpoint
    : Endpoint<CreateUserRequest, CreateUserResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IAccountActivationService _accountActivationService;
    private readonly ICurrentUserService _currentUser;
    private readonly IEmailService _emailService;
    private readonly FrontendSettings _frontendSettings;
    private readonly ILogger<CreateUserEndpoint> _logger;

    public CreateUserEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        IPasswordHasher passwordHasher,
        IAccountActivationService accountActivationService,
        ICurrentUserService currentUser,
        IEmailService emailService,
        IOptions<FrontendSettings> frontendOptions,
        ILogger<CreateUserEndpoint> logger)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _passwordHasher = passwordHasher;
        _accountActivationService = accountActivationService;
        _currentUser = currentUser;
        _emailService = emailService;
        _frontendSettings = frontendOptions.Value;
        _logger = logger;
    }

    public override void Configure()
    {
        Post("/api/users");
        Roles("Admin");
    }

    public override async Task HandleAsync(
        CreateUserRequest req,
        CancellationToken ct)
    {
        string? activationBaseUrl = null;
        if (!req.IsActive)
        {
            if (string.IsNullOrWhiteSpace(req.Email))
            {
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.ValidationError,
                    "A valid email address is required for pending-activation accounts.",
                    "email",
                    ErrorCodes.ValidationError,
                    "A valid email address is required for pending-activation accounts.",
                    ct);
                return;
            }

            if (!TryBuildActivationBaseUrl(_frontendSettings, out activationBaseUrl))
            {
                await this.SendErrorAsync(
                    StatusCodes.Status503ServiceUnavailable,
                    ErrorCodes.ConfigurationError,
                    "Account activation destination is not configured.",
                    "frontend",
                    ErrorCodes.ConfigurationError,
                    "Frontend activation URL is not configured for pending-activation accounts.",
                    ct);
                return;
            }
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionWithActorAsync(
            _currentUser.UserId,
            ct);

        CreateUserResponse user;
        string? rawActivationToken = null;

        try
        {
            var (roles, roleFailure) = await UserLifecycleHelper.ValidateRolesAsync(
                connection,
                transaction,
                req.RoleIds ?? [],
                ct);
            if (roleFailure is not null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    roleFailure.StatusCode,
                    roleFailure.ErrorCode,
                    roleFailure.Message,
                    roleFailure.Field,
                    roleFailure.ErrorCode,
                    roleFailure.Message,
                    ct);
                return;
            }

            var (groupIds, groupFailure) = await UserLifecycleHelper.ValidateGroupsAsync(
                connection,
                transaction,
                req.GroupIds ?? [],
                ct);
            if (groupFailure is not null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    groupFailure.StatusCode,
                    groupFailure.ErrorCode,
                    groupFailure.Message,
                    groupFailure.Field,
                    groupFailure.ErrorCode,
                    groupFailure.Message,
                    ct);
                return;
            }

            var (serviceCenters, scFailure) = await UserLifecycleHelper.ResolveServiceCentersAsync(
                connection,
                transaction,
                req.ServiceCenterIds,
                req.PrimaryServiceCenterId,
                defaultToMainIfNull: true,
                ct);
            if (scFailure is not null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    scFailure.StatusCode,
                    scFailure.ErrorCode,
                    scFailure.Message,
                    scFailure.Field,
                    scFailure.ErrorCode,
                    scFailure.Message,
                    ct);
                return;
            }

            var passwordHash = _passwordHasher.HashPassword(req.Password);

            const string userSql = """
                INSERT INTO Users
                (
                    FirstName,
                    LastName,
                    Email,
                    PhoneNumber,
                    PasswordHash,
                    UserType,
                    IsActive
                )
                VALUES
                (
                    @FirstName,
                    @LastName,
                    @Email,
                    @PhoneNumber,
                    @PasswordHash,
                    'Staff',
                    @IsActive
                )
                RETURNING
                    Id,
                    FirstName,
                    LastName,
                    Email,
                    PhoneNumber,
                    IsActive,
                    CreatedAt;
                """;

            user = await connection.QuerySingleAsync<CreateUserResponse>(
                new CommandDefinition(
                    userSql,
                    new
                    {
                        req.FirstName,
                        req.LastName,
                        req.Email,
                        req.PhoneNumber,
                        PasswordHash = passwordHash,
                        req.IsActive
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            const string roleSql = """
                INSERT INTO UserRoles (Id, UserId, RoleId, CreatedAt)
                VALUES (gen_random_uuid(), @UserId, @RoleId, NOW());
                """;

            foreach (var role in roles!)
            {
                await connection.ExecuteAsync(
                    new CommandDefinition(
                        roleSql,
                        new { UserId = user.Id, RoleId = role.Id },
                        transaction: transaction,
                        cancellationToken: ct));
            }

            const string groupSql = """
                INSERT INTO UserGroups (Id, UserId, GroupId, CreatedAt)
                VALUES (gen_random_uuid(), @UserId, @GroupId, NOW());
                """;

            foreach (var groupId in groupIds!)
            {
                await connection.ExecuteAsync(
                    new CommandDefinition(
                        groupSql,
                        new { UserId = user.Id, GroupId = groupId },
                        transaction: transaction,
                        cancellationToken: ct));
            }

            const string serviceCenterSql = """
                INSERT INTO UserServiceCenters (Id, UserId, ServiceCenterId, IsPrimary, AssignedAt)
                VALUES (gen_random_uuid(), @UserId, @ServiceCenterId, @IsPrimary, NOW());
                """;

            foreach (var sc in serviceCenters!)
            {
                await connection.ExecuteAsync(
                    new CommandDefinition(
                        serviceCenterSql,
                        new
                        {
                            UserId = user.Id,
                            ServiceCenterId = sc.Id,
                            sc.IsPrimary
                        },
                        transaction: transaction,
                        cancellationToken: ct));
            }

            if (!req.IsActive)
            {
                rawActivationToken = await _accountActivationService.CreateActivationTokenAsync(
                    connection,
                    transaction,
                    user.Id,
                    ct);
            }

            await transaction.CommitAsync(ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }

        if (!req.IsActive && rawActivationToken is not null && activationBaseUrl is not null)
        {
            var activationUrl = $"{activationBaseUrl}?token={Uri.EscapeDataString(rawActivationToken)}";
            var encodedName = WebUtility.HtmlEncode(user.FirstName);
            var encodedUrl = WebUtility.HtmlEncode(activationUrl);

            var htmlBody = $"""
                <p>Hello {encodedName},</p>
                <p>Your Cycle Maintenance account has been created and is pending activation.</p>
                <p><a href="{encodedUrl}">Activate your account</a> (expires in 24 hours).</p>
                """;

            var plainBody = $"Hello {user.FirstName},\n\nActivate your Cycle Maintenance account (expires in 24 hours): {activationUrl}\n";

            try
            {
                await _emailService.SendEmailAsync(
                    user.Email!,
                    "Activate your Cycle Maintenance account",
                    htmlBody,
                    plainBody,
                    ct);
                user.ActivationEmailSent = true;
            }
            catch (OperationCanceledException)
            {
                throw;
            }
            catch (Exception ex)
            {
                _logger.LogWarning(
                    ex,
                    "Account {UserId} committed, but activation email delivery failed.",
                    user.Id);
                user.ActivationEmailSent = false;
            }
        }

        await Send.OkAsync(user, ct);
    }

    private static bool TryBuildActivationBaseUrl(FrontendSettings settings, out string? activationUrl)
    {
        activationUrl = null;
        if (string.IsNullOrWhiteSpace(settings.BaseUrl) || string.IsNullOrWhiteSpace(settings.ActivationPath))
        {
            return false;
        }

        if (!Uri.TryCreate(settings.BaseUrl.Trim(), UriKind.Absolute, out var baseUri) ||
            (baseUri.Scheme != Uri.UriSchemeHttp && baseUri.Scheme != Uri.UriSchemeHttps))
        {
            return false;
        }

        var path = settings.ActivationPath.Trim();
        if (!path.StartsWith('/'))
        {
            path = "/" + path;
        }

        activationUrl = $"{baseUri.GetLeftPart(UriPartial.Authority)}{baseUri.AbsolutePath.TrimEnd('/')}{path}";
        return true;
    }
}
