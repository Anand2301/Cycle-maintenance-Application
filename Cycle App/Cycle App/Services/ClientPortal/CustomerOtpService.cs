using System.Security.Cryptography;
using System.Text;
using Cycle_App.Data;
using Dapper;
using Microsoft.Extensions.Options;
using CycleMaintenance.Services.Authentication;

namespace CycleMaintenance.Services.ClientPortal;

public interface ICustomerOtpSender
{
    bool IsConfigured { get; }
    string ProviderName { get; }
    bool IsChannelConfigured(string channel) => IsConfigured;
    Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
        string maskedPhone,
        string normalizedPhone,
        string otpCode,
        CancellationToken ct);
    Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
        string channel,
        string maskedPhone,
        string normalizedPhone,
        string otpCode,
        CancellationToken ct) => SendOtpAsync(maskedPhone, normalizedPhone, otpCode, ct);
}

public sealed class DisabledCustomerOtpSender : ICustomerOtpSender
{
    public bool IsConfigured => false;
    public string ProviderName => "Unconfigured";
    public bool IsChannelConfigured(string channel) => false;

    public Task<(bool Sent, string? ProviderMessageId, string? Error)> SendOtpAsync(
        string maskedPhone,
        string normalizedPhone,
        string otpCode,
        CancellationToken ct)
    {
        return Task.FromResult<(bool, string?, string?)>((
            false,
            null,
            "OTP messaging provider is not configured. Contact workshop staff."));
    }
}

public sealed class CustomerOtpService
{
    public const int OtpExpiryMinutes = 5;
    public const int ResendCooldownSeconds = 60;
    public const int MaxRequestsPer15Minutes = 5;
    public const int MaxVerifyAttempts = 5;

    private readonly IDbConnectionFactory _db;
    private readonly ICustomerOtpSender _sender;
    private readonly IJwtService _jwtService;
    private readonly byte[] _hmacKey;
    private readonly ILogger<CustomerOtpService> _logger;

    public CustomerOtpService(
        IDbConnectionFactory db,
        ICustomerOtpSender sender,
        IJwtService jwtService,
        IOptions<JwtSettings> jwtOptions,
        IConfiguration configuration,
        ILogger<CustomerOtpService> logger)
    {
        _db = db;
        _sender = sender;
        _jwtService = jwtService;
        _logger = logger;
        var secret = configuration["Otp:Secret"];
        if (string.IsNullOrWhiteSpace(secret))
        {
            secret = jwtOptions.Value.Secret + ":customer-otp";
        }
        _hmacKey = Encoding.UTF8.GetBytes(secret);
    }

    public static string? NormalizePhone(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        var digits = new string(raw.Where(char.IsDigit).ToArray());
        if (digits.Length == 10) return "+91" + digits;
        if (digits.Length >= 7 && digits.Length <= 15) return "+" + digits;
        return null;
    }

    public static string MaskPhone(string normalized)
    {
        if (normalized.Length <= 6) return "******";
        return normalized[..3] + new string('*', normalized.Length - 7) + normalized[^4..];
    }

    private string HashOtp(string normalizedPhone, string code)
    {
        using var hmac = new HMACSHA256(_hmacKey);
        var bytes = hmac.ComputeHash(Encoding.UTF8.GetBytes($"{normalizedPhone}:{code}"));
        return Convert.ToHexString(bytes);
    }

    public static string? NormalizeChannel(string? rawChannel)
    {
        if (string.IsNullOrWhiteSpace(rawChannel)) return "SMS";
        var trimmed = rawChannel.Trim();
        if (string.Equals(trimmed, "SMS", StringComparison.OrdinalIgnoreCase)) return "SMS";
        if (string.Equals(trimmed, "WhatsApp", StringComparison.OrdinalIgnoreCase)) return "WhatsApp";
        return null;
    }

    public Task<(bool ProviderAvailable, bool RateLimited, string Message)> RequestOtpAsync(
        string rawPhone,
        string? requestIp,
        CancellationToken ct)
        => RequestOtpAsync(rawPhone, "SMS", requestIp, ct);

    public async Task<(bool ProviderAvailable, bool RateLimited, string Message)> RequestOtpAsync(
        string rawPhone,
        string? rawChannel,
        string? requestIp,
        CancellationToken ct)
    {
        var channel = NormalizeChannel(rawChannel);
        if (channel is null)
        {
            return (false, false, "Unsupported OTP delivery channel.");
        }

        if (!_sender.IsChannelConfigured(channel))
        {
            _logger.LogWarning("Customer OTP request blocked for channel {Channel}: SMS/WhatsApp provider is not configured.", channel);
            return (false, false, $"OTP delivery service ({channel}) is not configured. Please contact the workshop.");
        }

        var phone = NormalizePhone(rawPhone);
        if (phone is null)
        {
            return (true, false, "If an eligible customer account exists for this number, an OTP has been queued.");
        }

        var masked = MaskPhone(phone);
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        await using var tx = await conn.BeginTransactionAsync(ct);

        // Rate limit check per phone (last 15m and 60s cooldown)
        const string rateSql = """
            SELECT
                COUNT(*) FILTER (WHERE CreatedAt >= NOW() - INTERVAL '15 minutes') AS RecentCount,
                MAX(CreatedAt) AS LastCreatedAt
            FROM public.CustomerOtpChallenges
            WHERE NormalizedPhone = @Phone;
            """;
        var rate = await conn.QuerySingleAsync<(int RecentCount, DateTimeOffset? LastCreatedAt)>(
            new CommandDefinition(rateSql, new { Phone = phone }, transaction: tx, cancellationToken: ct));

        if (rate.RecentCount >= MaxRequestsPer15Minutes)
        {
            await tx.RollbackAsync(ct);
            return (true, true, "Too many OTP requests. Please try again later.");
        }

        if (rate.LastCreatedAt.HasValue && (DateTimeOffset.UtcNow - rate.LastCreatedAt.Value).TotalSeconds < ResendCooldownSeconds)
        {
            await tx.RollbackAsync(ct);
            return (true, true, "Please wait before requesting another OTP.");
        }

        // Resolve unique active CustomerProfile by normalized phone (fail closed on ambiguous duplicates)
        const string custSql = """
            SELECT Id, Name
            FROM public.CustomerProfiles
            WHERE PhoneNumber = @Phone AND IsActive = TRUE AND DeletedAt IS NULL
            LIMIT 2;
            """;
        var matches = (await conn.QueryAsync<(Guid Id, string Name)>(
            new CommandDefinition(custSql, new { Phone = phone }, transaction: tx, cancellationToken: ct))).ToList();

        if (matches.Count != 1)
        {
            if (matches.Count > 1)
            {
                _logger.LogWarning("Ambiguous duplicate phone {MaskedPhone} during OTP request; failing closed.", masked);
            }
            // Generic response: do not leak account existence
            await tx.CommitAsync(ct);
            return (true, false, "If an eligible customer account exists for this number, an OTP has been sent.");
        }

        var customer = matches[0];

        // Supersede any prior active challenges
        await conn.ExecuteAsync(new CommandDefinition("""
            UPDATE public.CustomerOtpChallenges
            SET SupersededAt = NOW()
            WHERE NormalizedPhone = @Phone AND ConsumedAt IS NULL AND SupersededAt IS NULL;
            """, new { Phone = phone }, transaction: tx, cancellationToken: ct));

        var code = RandomNumberGenerator.GetInt32(100000, 1000000).ToString();
        var codeHash = HashOtp(phone, code);
        var expiresAt = DateTimeOffset.UtcNow.AddMinutes(OtpExpiryMinutes);

        var challengeId = await conn.ExecuteScalarAsync<Guid>(new CommandDefinition("""
            INSERT INTO public.CustomerOtpChallenges (NormalizedPhone, CustomerId, CodeHash, ExpiresAt, MaxAttempts, RequestIp, Channel)
            VALUES (@Phone, @CustomerId, @CodeHash, @ExpiresAt, @MaxAttempts, @RequestIp, @Channel)
            RETURNING Id;
            """,
            new
            {
                Phone = phone,
                CustomerId = customer.Id,
                CodeHash = codeHash,
                ExpiresAt = expiresAt,
                MaxAttempts = MaxVerifyAttempts,
                RequestIp = requestIp,
                Channel = channel
            },
            transaction: tx, cancellationToken: ct));

        await tx.CommitAsync(ct);

        bool sent;
        string? providerMsgId;
        string? err;
        try
        {
            (sent, providerMsgId, err) = await _sender.SendOtpAsync(channel, masked, phone, code, ct);
        }
        catch (OperationCanceledException)
        {
            sent = false;
            providerMsgId = null;
            err = "OTP send cancelled or timed out.";
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Customer OTP send failed with exception on channel {Channel} for {MaskedPhone}.", channel, masked);
            sent = false;
            providerMsgId = null;
            err = "OTP delivery failed.";
        }

        if (!sent)
        {
            await conn.ExecuteAsync(new CommandDefinition("""
                UPDATE public.CustomerOtpChallenges
                SET SupersededAt = NOW()
                WHERE Id = @ChallengeId AND ConsumedAt IS NULL;
                """, new { ChallengeId = challengeId }, cancellationToken: CancellationToken.None));
        }

        await conn.ExecuteAsync(new CommandDefinition("""
            INSERT INTO public.NotificationLogs (CustomerId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, ProviderMessageId, ErrorMessage, SentAt)
            VALUES (@CustomerId, @Recipient, @Channel, 'CustomerOtp', 'Login OTP', 'One-time login verification code', @Status, @ProviderMsgId, @Error, CASE WHEN @Status = 'Sent' THEN NOW() ELSE NULL END);
            """,
            new
            {
                CustomerId = customer.Id,
                Recipient = masked,
                Channel = channel,
                Status = sent ? "Sent" : "Failed",
                ProviderMsgId = providerMsgId,
                Error = err
            },
            cancellationToken: CancellationToken.None));

        if (!sent)
        {
            return (false, false, "OTP delivery is currently unavailable. Please contact the workshop.");
        }

        return (true, false, "If an eligible customer account exists for this number, an OTP has been sent.");
    }

    public async Task<(bool Success, string? Token, Guid? CustomerId, string? CustomerName, string Error)> VerifyOtpAsync(
        string rawPhone,
        string code,
        CancellationToken ct)
    {
        var phone = NormalizePhone(rawPhone);
        if (phone is null || string.IsNullOrWhiteSpace(code))
        {
            return (false, null, null, null, "Invalid phone number or OTP.");
        }

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        await using var tx = await conn.BeginTransactionAsync(ct);

        const string lockSql = """
            SELECT id, customerid, codehash, expiresat, attemptcount, maxattempts
            FROM public.CustomerOtpChallenges
            WHERE NormalizedPhone = @Phone
              AND ConsumedAt IS NULL
              AND SupersededAt IS NULL
            ORDER BY CreatedAt DESC
            LIMIT 1
            FOR UPDATE;
            """;

        var challenge = await conn.QuerySingleOrDefaultAsync<ChallengeRow>(
            new CommandDefinition(lockSql, new { Phone = phone }, transaction: tx, cancellationToken: ct));

        if (challenge is null || challenge.CustomerId is null)
        {
            await tx.CommitAsync(ct);
            return (false, null, null, null, "Invalid or expired OTP.");
        }

        if (challenge.ExpiresAt <= DateTimeOffset.UtcNow)
        {
            await conn.ExecuteAsync(new CommandDefinition(
                "UPDATE public.CustomerOtpChallenges SET SupersededAt = NOW() WHERE Id = @Id;",
                new { challenge.Id }, transaction: tx, cancellationToken: ct));
            await tx.CommitAsync(ct);
            return (false, null, null, null, "OTP has expired. Please request a new one.");
        }

        if (challenge.AttemptCount >= challenge.MaxAttempts)
        {
            await tx.CommitAsync(ct);
            return (false, null, null, null, "Maximum verification attempts exceeded. Please request a new OTP.");
        }

        var expectedHash = HashOtp(phone, code.Trim());
        var match = CryptographicOperations.FixedTimeEquals(
            Encoding.UTF8.GetBytes(expectedHash),
            Encoding.UTF8.GetBytes(challenge.CodeHash));

        if (!match)
        {
            await conn.ExecuteAsync(new CommandDefinition(
                "UPDATE public.CustomerOtpChallenges SET AttemptCount = AttemptCount + 1 WHERE Id = @Id;",
                new { challenge.Id }, transaction: tx, cancellationToken: ct));
            await tx.CommitAsync(ct);
            return (false, null, null, null, "Invalid or expired OTP.");
        }

        // Verify unique active customer profile
        const string custSql = """
            SELECT Id, Name, TokenVersion
            FROM public.CustomerProfiles
            WHERE Id = @CustomerId AND PhoneNumber = @Phone AND IsActive = TRUE AND DeletedAt IS NULL;
            """;
        var customer = await conn.QuerySingleOrDefaultAsync<(Guid Id, string Name, int TokenVersion)>(
            new CommandDefinition(custSql, new { challenge.CustomerId, Phone = phone }, transaction: tx, cancellationToken: ct));

        if (customer.Id == Guid.Empty)
        {
            await tx.RollbackAsync(ct);
            return (false, null, null, null, "Customer account is inactive or unavailable.");
        }

        await conn.ExecuteAsync(new CommandDefinition(
            "UPDATE public.CustomerOtpChallenges SET ConsumedAt = NOW() WHERE Id = @Id;",
            new { challenge.Id }, transaction: tx, cancellationToken: ct));

        await tx.CommitAsync(ct);

        var token = _jwtService.GenerateCustomerToken(customer.Id, customer.Name, customer.TokenVersion);
        return (true, token, customer.Id, customer.Name, string.Empty);
    }

    private sealed class ChallengeRow
    {
        public Guid Id { get; set; }
        public Guid? CustomerId { get; set; }
        public string CodeHash { get; set; } = string.Empty;
        public DateTimeOffset ExpiresAt { get; set; }
        public int AttemptCount { get; set; }
        public int MaxAttempts { get; set; }
    }
}
