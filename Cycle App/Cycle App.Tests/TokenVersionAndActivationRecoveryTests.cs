using System.IdentityModel.Tokens.Jwt;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Claims;
using System.Text;
using Cycle_App.Data;
using Cycle_App.Features.Users.ResendActivation;
using CycleMaintenance.Features.Authentication.ResendActivation;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Email;
using Dapper;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.IdentityModel.Tokens;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class TokenVersionAndActivationRecoveryTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public TokenVersionAndActivationRecoveryTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private sealed class CapturingEmailService : IEmailService
    {
        public bool ShouldThrow { get; set; }
        public List<(string To, string Subject, string PlainBody)> Sent { get; } = [];

        public Task SendEmailAsync(string toEmail, string subject, string htmlBody, string? plainTextBody = null, CancellationToken ct = default)
        {
            if (ShouldThrow)
            {
                throw new InvalidOperationException("Simulated SMTP failure.");
            }
            Sent.Add((toEmail, subject, plainTextBody ?? htmlBody));
            return Task.CompletedTask;
        }

        public Task SendPasswordResetEmailAsync(string toEmail, string firstName, string resetUrl, int expirationMinutes, CancellationToken ct = default)
        {
            if (ShouldThrow)
            {
                throw new InvalidOperationException("Simulated SMTP failure.");
            }
            Sent.Add((toEmail, "Reset", resetUrl));
            return Task.CompletedTask;
        }
    }

    private async Task<(Guid UserId, string Email, string Token)> CreateAndLoginUserAsync(
        HttpClient client,
        string roleName,
        bool isActive = true)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"tv_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = isActive ? hasher.HashPassword(password) : null;

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
            VALUES ('Sec', @LastName, @Email, @Phone, @Hash, 'Staff', @IsActive)
            RETURNING Id;
            """,
            new { LastName = unique, Email = email, Phone = phone, Hash = hash, IsActive = isActive });

        await conn.ExecuteAsync("""
            INSERT INTO UserRoles (UserId, RoleId)
            SELECT @UserId, Id FROM Roles WHERE Name = @RoleName;
            """,
            new { UserId = userId, RoleName = roleName });

        await conn.ExecuteAsync("""
            INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary)
            SELECT @UserId, Id, TRUE FROM ServiceCenters WHERE Code = 'MAIN';
            """,
            new { UserId = userId });

        if (!isActive)
        {
            return (userId, email, string.Empty);
        }

        var resp = await client.PostAsJsonAsync("/api/auth/login", new { Login = email, Password = password });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var payload = await resp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, email, payload!.AccessToken);
    }

    private string ForgeTokenWithCustomVer(Guid userId, string email, string role, string? verClaimValue)
    {
        using var scope = _factory.Services.CreateScope();
        var config = scope.ServiceProvider.GetRequiredService<IConfiguration>();
        var secret = config["Jwt:Secret"]!;
        var issuer = config["Jwt:Issuer"]!;
        var audience = config["Jwt:Audience"]!;

        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, userId.ToString()),
            new(ClaimTypes.Name, "Sec"),
            new(JwtRegisteredClaimNames.Email, email),
            new(ClaimTypes.Role, role)
        };
        if (verClaimValue is not null)
        {
            claims.Add(new Claim("ver", verClaimValue));
        }

        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(secret));
        var token = new JwtSecurityToken(
            issuer: issuer,
            audience: audience,
            claims: claims,
            expires: DateTime.UtcNow.AddMinutes(30),
            signingCredentials: new SigningCredentials(key, SecurityAlgorithms.HmacSha256));
        return new JwtSecurityTokenHandler().WriteToken(token);
    }

    [Fact]
    public async Task TokenVersion_MissingMalformedResetRoleRestoreAndProfileEdits_BehaveCorrectly()
    {
        var adminClient = _factory.CreateClient();
        var (_, _, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var techClient = _factory.CreateClient();
        var (techId, techEmail, techToken1) = await CreateAndLoginUserAsync(techClient, "Technician");

        // 1. Newly issued JWT has ver=1 and succeeds
        var parsed1 = new JwtSecurityTokenHandler().ReadJwtToken(techToken1);
        Assert.Equal("1", parsed1.Claims.First(c => c.Type == "ver").Value);
        techClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techToken1);
        Assert.Equal(HttpStatusCode.OK, (await techClient.GetAsync("/api/misc/statuses")).StatusCode);

        // 2. Missing or malformed ver claim -> 401
        foreach (var badToken in new[]
        {
            ForgeTokenWithCustomVer(techId, techEmail, "Technician", null),
            ForgeTokenWithCustomVer(techId, techEmail, "Technician", "abc"),
            ForgeTokenWithCustomVer(techId, techEmail, "Technician", "0")
        })
        {
            var badClient = _factory.CreateClient();
            badClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", badToken);
            Assert.Equal(HttpStatusCode.Unauthorized, (await badClient.GetAsync("/api/misc/statuses")).StatusCode);
        }

        // 3. Ordinary profile edit & unchanged RoleIds must NOT invalidate techToken1
        Guid techRoleId;
        Guid empRoleId;
        Guid mainScId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            techRoleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE Name = 'Technician';");
            empRoleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE Name = 'Employee';");
            mainScId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM ServiceCenters WHERE Code = 'MAIN';");
        }

        var profilePut = await adminClient.PutAsJsonAsync($"/api/users/{techId}", new
        {
            FirstName = "UpdatedFirst",
            LastName = "UpdatedLast",
            Email = techEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            IsActive = true,
            RoleIds = new[] { techRoleId },
            ServiceCenterIds = new[] { mainScId }
        });
        Assert.Equal(HttpStatusCode.OK, profilePut.StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await techClient.GetAsync("/api/misc/statuses")).StatusCode);

        // 4. Role removal (Technician -> Employee) invalidates techToken1, AND restoring Technician keeps techToken1 invalid!
        var removeRolePut = await adminClient.PutAsJsonAsync($"/api/users/{techId}", new
        {
            FirstName = "UpdatedFirst",
            LastName = "UpdatedLast",
            Email = techEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            IsActive = true,
            RoleIds = new[] { empRoleId },
            ServiceCenterIds = new[] { mainScId }
        });
        Assert.Equal(HttpStatusCode.OK, removeRolePut.StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await techClient.GetAsync("/api/misc/statuses")).StatusCode);

        var restoreRolePut = await adminClient.PutAsJsonAsync($"/api/users/{techId}", new
        {
            FirstName = "UpdatedFirst",
            LastName = "UpdatedLast",
            Email = techEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            IsActive = true,
            RoleIds = new[] { techRoleId },
            ServiceCenterIds = new[] { mainScId }
        });
        Assert.Equal(HttpStatusCode.OK, restoreRolePut.StatusCode);
        // CRITICAL: Old JWT remains rejected even after role restoration!
        Assert.Equal(HttpStatusCode.Unauthorized, (await techClient.GetAsync("/api/misc/statuses")).StatusCode);

        // 5. New login receives TokenVersion = 3 and works
        var login2 = await (await techClient.PostAsJsonAsync("/api/auth/login", new { Login = techEmail, Password = "ValidPass123!" }))
            .Content.ReadFromJsonAsync<LoginPayload>();
        var parsed2 = new JwtSecurityTokenHandler().ReadJwtToken(login2!.AccessToken);
        Assert.Equal("3", parsed2.Claims.First(c => c.Type == "ver").Value);
        techClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", login2.AccessToken);
        Assert.Equal(HttpStatusCode.OK, (await techClient.GetAsync("/api/misc/statuses")).StatusCode);

        // 6. Password reset increments TokenVersion and rejects login2 token
        string rawResetToken;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var (token, hash) = PasswordResetTokenHelper.GenerateToken();
            rawResetToken = token;
            await conn.ExecuteAsync("""
                INSERT INTO UserTokens (UserId, TokenHash, TokenType, ExpiresAt)
                VALUES (@UserId, @Hash, 'PasswordReset', @Exp);
                """,
                new { UserId = techId, Hash = hash, Exp = DateTime.UtcNow.AddHours(1) });
        }

        var resetResp = await _factory.CreateClient().PostAsJsonAsync(
            $"/api/auth/reset-password/{Uri.EscapeDataString(rawResetToken)}",
            new { NewPassword = "NewValidPass456!" });
        Assert.Equal(HttpStatusCode.OK, resetResp.StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await techClient.GetAsync("/api/misc/statuses")).StatusCode);

        // 7. Failed self-deactivation rollback leaves admin TokenVersion unchanged
        var selfDelResp = await adminClient.DeleteAsync($"/api/users/{GetUserIdByTokenAsync(adminToken)}");
        Assert.Equal(HttpStatusCode.Conflict, selfDelResp.StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await adminClient.GetAsync("/api/misc/statuses")).StatusCode);
    }

    private static Guid GetUserIdByTokenAsync(string token)
    {
        var jwt = new JwtSecurityTokenHandler().ReadJwtToken(token);
        return Guid.Parse(jwt.Claims.First(c => c.Type == JwtRegisteredClaimNames.Sub).Value);
    }

    [Fact]
    public async Task TokenVersion_ConcurrentLoginVsPasswordReset_NeverPairsObsoletePasswordWithNewVersion()
    {
        var client = _factory.CreateClient();
        var (userId, email, _) = await CreateAndLoginUserAsync(client, "Technician");

        string rawResetToken;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var (token, hash) = PasswordResetTokenHelper.GenerateToken();
            rawResetToken = token;
            await conn.ExecuteAsync("""
                INSERT INTO UserTokens (UserId, TokenHash, TokenType, ExpiresAt)
                VALUES (@UserId, @Hash, 'PasswordReset', @Exp);
                """,
                new { UserId = userId, Hash = hash, Exp = DateTime.UtcNow.AddHours(1) });
        }

        var gate = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var loginTask = Task.Run(async () =>
        {
            await gate.Task;
            return await _factory.CreateClient().PostAsJsonAsync("/api/auth/login", new { Login = email, Password = "ValidPass123!" });
        });
        var resetTask = Task.Run(async () =>
        {
            await gate.Task;
            return await _factory.CreateClient().PostAsJsonAsync(
                $"/api/auth/reset-password/{Uri.EscapeDataString(rawResetToken)}",
                new { NewPassword = "NewValidPass456!" });
        });
        gate.SetResult();

        var loginResp = await loginTask;
        var resetResp = await resetTask;
        Assert.Equal(HttpStatusCode.OK, resetResp.StatusCode);

        if (loginResp.StatusCode == HttpStatusCode.OK)
        {
            // If old-password login won the lock first, its token MUST have ver=1 (now invalid after reset committed ver=2!)
            var payload = await loginResp.Content.ReadFromJsonAsync<LoginPayload>();
            var ver = new JwtSecurityTokenHandler().ReadJwtToken(payload!.AccessToken).Claims.First(c => c.Type == "ver").Value;
            Assert.Equal("1", ver);

            var checkClient = _factory.CreateClient();
            checkClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", payload.AccessToken);
            Assert.Equal(HttpStatusCode.Unauthorized, (await checkClient.GetAsync("/api/misc/statuses")).StatusCode);
        }
        else
        {
            Assert.Equal(HttpStatusCode.Unauthorized, loginResp.StatusCode);
        }
    }

    [Fact]
    public async Task ActivationRecovery_AdminAndPublicEndpoints_EnforceEligibilityCooldownConcurrencyAndNoEnumeration()
    {
        var emailMock = new CapturingEmailService();
        using var customFactory = _factory.WithWebHostBuilder(builder =>
        {
            builder.ConfigureAppConfiguration((_, cfg) =>
            {
                cfg.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Frontend:BaseUrl"] = "https://app.cycle.test",
                    ["Frontend:ActivationPath"] = "/activate",
                    ["ActivationPolicy:CooldownMinutes"] = "5",
                    ["ActivationPolicy:MaxPer24Hours"] = "5"
                });
            });
            builder.ConfigureServices(services =>
            {
                services.RemoveAll<IEmailService>();
                services.AddSingleton<IEmailService>(emailMock);
            });
        });

        var adminClient = customFactory.CreateClient();
        var (_, adminEmail, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var techClient = customFactory.CreateClient();
        var (_, _, techToken) = await CreateAndLoginUserAsync(techClient, "Technician");
        techClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techToken);

        var (pendingId, pendingEmail, _) = await CreateAndLoginUserAsync(adminClient, "Technician", isActive: false);
        var (deletedId, deletedEmail, _) = await CreateAndLoginUserAsync(adminClient, "Technician", isActive: false);
        Assert.Equal(HttpStatusCode.NoContent, (await adminClient.DeleteAsync($"/api/users/{deletedId}")).StatusCode);

        var (deactivatedId, deactivatedEmail, _) = await CreateAndLoginUserAsync(adminClient, "Technician", isActive: true);
        Assert.Equal(HttpStatusCode.OK, (await adminClient.PutAsJsonAsync($"/api/users/{deactivatedId}", new
        {
            FirstName = "DeactivatedTech",
            Email = deactivatedEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            IsActive = false
        })).StatusCode);

        // 1. Non-Admin rejected on Admin resend endpoint
        Assert.Equal(HttpStatusCode.Forbidden, (await techClient.PostAsync($"/api/users/{pendingId}/resend-activation", null)).StatusCode);

        // 2. Admin resend rejects active, deleted, & administratively deactivated accounts with 409, missing with 404
        Assert.Equal(HttpStatusCode.NotFound, (await adminClient.PostAsync($"/api/users/{Guid.NewGuid()}/resend-activation", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PostAsync($"/api/users/{deletedId}/resend-activation", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PostAsync($"/api/users/{deactivatedId}/resend-activation", null)).StatusCode);

        // 3. Public resend returns identical generic 200 OK for nonexistent, active, deleted, and deactivated accounts
        var anonClient = customFactory.CreateClient();
        foreach (var email in new[] { "nonexistent_x99@example.com", adminEmail, deletedEmail, deactivatedEmail })
        {
            var r = await anonClient.PostAsJsonAsync("/api/auth/resend-activation", new PublicResendActivationRequest { Email = email });
            Assert.Equal(HttpStatusCode.OK, r.StatusCode);
            var body = await r.Content.ReadFromJsonAsync<PublicResendActivationResponse>();
            Assert.Contains("If an eligible pending account exists", body!.Message);
        }
        Assert.Empty(emailMock.Sent);

        // 4. Concurrent public resend requests for eligible pending account: only 1 email sent due to FOR UPDATE + 5m cooldown
        var gate = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var tasks = Enumerable.Range(0, 3).Select(_ => Task.Run(async () =>
        {
            await gate.Task;
            return await customFactory.CreateClient().PostAsJsonAsync("/api/auth/resend-activation", new PublicResendActivationRequest { Email = pendingEmail });
        })).ToArray();
        gate.SetResult();
        var results = await Task.WhenAll(tasks);
        Assert.All(results, r => Assert.Equal(HttpStatusCode.OK, r.StatusCode));
        Assert.Single(emailMock.Sent);

        // 5. Immediate Admin resend hits 5-minute cooldown -> 429 TooManyRequests
        var cooldownResp = await adminClient.PostAsync($"/api/users/{pendingId}/resend-activation", null);
        Assert.Equal(HttpStatusCode.TooManyRequests, cooldownResp.StatusCode);

        // 6. Backdate token CreatedAt by 10 minutes -> Admin resend succeeds and invalidates old token; new token activates once
        using (var scope = customFactory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await conn.ExecuteAsync(
                "UPDATE UserTokens SET CreatedAt = NOW() - INTERVAL '10 minutes' WHERE UserId = @UserId;",
                new { UserId = pendingId });
        }

        var adminResend = await adminClient.PostAsync($"/api/users/{pendingId}/resend-activation", null);
        Assert.Equal(HttpStatusCode.OK, adminResend.StatusCode);
        var adminPayload = await adminResend.Content.ReadFromJsonAsync<AdminResendActivationResponse>();
        Assert.True(adminPayload!.ActivationEmailSent);
        Assert.Equal(2, emailMock.Sent.Count);

        // Extract raw token from email URL and activate once
        var sentUrl = emailMock.Sent[1].PlainBody;
        var tokenStart = sentUrl.IndexOf("token=", StringComparison.Ordinal) + "token=".Length;
        var rawToken = Uri.UnescapeDataString(sentUrl[tokenStart..].Trim());

        var actResp = await anonClient.PostAsJsonAsync("/api/auth/activate", new { Token = rawToken, NewPassword = "ActivatedPass123!" });
        Assert.Equal(HttpStatusCode.OK, actResp.StatusCode);

        // Reusing token fails
        var reuseResp = await anonClient.PostAsJsonAsync("/api/auth/activate", new { Token = rawToken, NewPassword = "ActivatedPass123!" });
        Assert.Equal(HttpStatusCode.BadRequest, reuseResp.StatusCode);

        // 7. Rolling 24-hour cap (5 tokens) enforced even after cooldown expires; delivery failure does not corrupt DB
        var (capUserId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician", isActive: false);
        using (var scope = customFactory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            for (var i = 0; i < 5; i++)
            {
                await conn.ExecuteAsync("""
                    INSERT INTO UserTokens (UserId, TokenHash, TokenType, ExpiresAt, CreatedAt)
                    VALUES (@UserId, @Hash, 'AccountActivation', NOW() + INTERVAL '20 hours', NOW() - INTERVAL '10 minutes');
                    """,
                    new { UserId = capUserId, Hash = $"dummyhash_{i}_{Guid.NewGuid():N}" });
            }
        }
        var capResp = await adminClient.PostAsync($"/api/users/{capUserId}/resend-activation", null);
        Assert.Equal(HttpStatusCode.TooManyRequests, capResp.StatusCode);

        // 8. Email delivery failure returns ActivationEmailSent = false without rolling back committed token
        var (failUserId, _, _) = await CreateAndLoginUserAsync(adminClient, "Technician", isActive: false);
        emailMock.ShouldThrow = true;
        var failResend = await adminClient.PostAsync($"/api/users/{failUserId}/resend-activation", null);
        Assert.Equal(HttpStatusCode.OK, failResend.StatusCode);
        var failPayload = await failResend.Content.ReadFromJsonAsync<AdminResendActivationResponse>();
        Assert.False(failPayload!.ActivationEmailSent);
    }

    [Fact]
    public async Task ActivationRecovery_MissingFrontendConfig_Returns503()
    {
        using var unconfiguredFactory = _factory.WithWebHostBuilder(builder =>
        {
            builder.ConfigureAppConfiguration((_, cfg) =>
            {
                cfg.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Frontend:BaseUrl"] = "",
                    ["Frontend:ActivationPath"] = "",
                    ["Frontend:ActivationBaseUrl"] = ""
                });
            });
        });

        var client = unconfiguredFactory.CreateClient();
        var resp = await client.PostAsJsonAsync("/api/auth/resend-activation", new PublicResendActivationRequest { Email = "anyone@example.com" });
        Assert.Equal(HttpStatusCode.ServiceUnavailable, resp.StatusCode);
    }
}
