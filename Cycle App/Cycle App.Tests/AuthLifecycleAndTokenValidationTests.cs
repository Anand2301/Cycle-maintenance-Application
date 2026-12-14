using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Claims;
using System.Security.Cryptography;
using Cycle_App.Data;
using CycleMaintenance.Features.Users.CreateUser;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Email;
using Dapper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Logging.Abstractions;
using Npgsql;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class AuthLifecycleAndTokenValidationTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;

    public AuthLifecycleAndTokenValidationTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    private sealed record LoginPayload(string AccessToken);

    private async Task<(Guid UserId, string Email, string Token)> SeedAndLoginAsync(string roleName)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"auth_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
            VALUES ('Auth', @LastName, @Email, @Phone, @Hash, 'Staff', TRUE)
            RETURNING Id;
            """,
            new { LastName = unique, Email = email, Phone = phone, Hash = hash });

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

        using var client = _factory.CreateClient();
        var resp = await client.PostAsJsonAsync("/api/auth/login", new { Login = email, Password = password });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var payload = await resp.Content.ReadFromJsonAsync<LoginPayload>();
        return (userId, email, payload!.AccessToken);
    }

    [Fact]
    public async Task PreIssuedJwt_IsRejectedImmediately_AfterUserDeactivation()
    {
        var (_, _, adminToken) = await SeedAndLoginAsync("Admin");
        var (empId, _, empToken) = await SeedAndLoginAsync("Employee");

        using var empClient = _factory.CreateClient();
        empClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);
        var beforeResp = await empClient.GetAsync("/api/misc/roles");
        Assert.Equal(HttpStatusCode.OK, beforeResp.StatusCode);

        using var adminClient = _factory.CreateClient();
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var delResp = await adminClient.DeleteAsync($"/api/users/{empId}");
        Assert.Equal(HttpStatusCode.NoContent, delResp.StatusCode);

        // Previously issued JWT must now fail with 401 Unauthorized
        var afterResp = await empClient.GetAsync("/api/misc/roles");
        Assert.Equal(HttpStatusCode.Unauthorized, afterResp.StatusCode);
    }

    [Fact]
    public async Task PreIssuedJwt_IsRejected_WhenRolesChangeOrAdminRoleRemoved()
    {
        var (_, _, superAdminToken) = await SeedAndLoginAsync("Admin");
        var (targetAdminId, targetAdminEmail, targetAdminToken) = await SeedAndLoginAsync("Admin");

        using var targetClient = _factory.CreateClient();
        targetClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", targetAdminToken);
        Assert.Equal(HttpStatusCode.OK, (await targetClient.GetAsync("/api/users")).StatusCode);

        Guid employeeRoleId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            employeeRoleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE Name = 'Employee';");
        }

        // Remove Admin role via PUT /api/users/{id}
        using var adminClient = _factory.CreateClient();
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", superAdminToken);
        var updateResp = await adminClient.PutAsJsonAsync($"/api/users/{targetAdminId}", new
        {
            FirstName = "Demoted",
            Email = targetAdminEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            IsActive = true,
            RoleIds = new[] { employeeRoleId }
        });
        Assert.Equal(HttpStatusCode.OK, updateResp.StatusCode);

        // Stale Admin JWT must be rejected with 401 (both on /api/users and /api/misc/roles)
        Assert.Equal(HttpStatusCode.Unauthorized, (await targetClient.GetAsync("/api/users")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await targetClient.GetAsync("/api/misc/roles")).StatusCode);
    }

    [Fact]
    public async Task TokenValidation_FailsClosed_OnDatabaseFailure()
    {
        var failingFactory = new FailingDbConnectionFactory();
        var svc = new TokenUserValidationService(
            failingFactory,
            NullLogger<TokenUserValidationService>.Instance);

        var principal = new ClaimsPrincipal(new ClaimsIdentity(new[]
        {
            new Claim(ClaimTypes.NameIdentifier, Guid.NewGuid().ToString()),
            new Claim(ClaimTypes.Role, "Admin")
        }, "Bearer"));

        var result = await svc.ValidateAsync(principal);
        Assert.Equal(TokenValidationOutcome.Unavailable, result.Outcome);

        // Also verify end-to-end HTTP 503 via WebApplicationFactory override
        var (_, _, token) = await SeedAndLoginAsync("Admin");
        using var brokenApp = _factory.WithWebHostBuilder(b =>
        {
            b.ConfigureServices(services =>
            {
                services.RemoveAll<IDbConnectionFactory>();
                services.AddSingleton<IDbConnectionFactory>(failingFactory);
            });
        });

        using var client = brokenApp.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);
        var resp = await client.GetAsync("/api/users");
        Assert.Equal(HttpStatusCode.ServiceUnavailable, resp.StatusCode);
    }

    [Fact]
    public async Task AccountActivation_SupportsPendingUser_BlocksDeletedExpiredUsed_And_HandlesConcurrency()
    {
        using var client = _factory.CreateClient();
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var activationSvc = scope.ServiceProvider.GetRequiredService<IAccountActivationService>();
        await using var conn = await db.CreateOpenConnectionAsync();

        // 1. Pending user activation + concurrent reuse
        var pendingId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, UserType, IsActive)
            VALUES ('Pending', 'User', @Email, @Phone, 'Staff', FALSE)
            RETURNING Id;
            """,
            new { Email = $"pend_{Guid.NewGuid():N}@example.com", Phone = $"+919{Random.Shared.Next(100000000, 999999999)}" });
        var pendingToken = await activationSvc.CreateActivationTokenAsync(pendingId, CancellationToken.None);

        var t1 = client.PostAsJsonAsync("/api/auth/activate", new { Token = pendingToken, NewPassword = "NewPass123!" });
        var t2 = client.PostAsJsonAsync("/api/auth/activate", new { Token = pendingToken, NewPassword = "NewPass123!" });
        var concurrentResults = await Task.WhenAll(t1, t2);
        var codes = concurrentResults.Select(r => r.StatusCode).OrderBy(c => (int)c).ToArray();
        Assert.Equal(HttpStatusCode.OK, codes[0]);
        Assert.Equal(HttpStatusCode.BadRequest, codes[1]);

        // 2. Used token rejected
        var usedResp = await client.PostAsJsonAsync("/api/auth/activate", new { Token = pendingToken, NewPassword = "NewPass123!" });
        Assert.Equal(HttpStatusCode.BadRequest, usedResp.StatusCode);

        // 3. Expired token rejected
        var expUserId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, Email, PhoneNumber, UserType, IsActive)
            VALUES ('Exp', @Email, @Phone, 'Staff', FALSE)
            RETURNING Id;
            """,
            new { Email = $"exp_{Guid.NewGuid():N}@example.com", Phone = $"+919{Random.Shared.Next(100000000, 999999999)}" });
        var rawExpBytes = RandomNumberGenerator.GetBytes(32);
        var rawExpToken = Convert.ToBase64String(rawExpBytes);
        var expHash = Convert.ToBase64String(SHA256.HashData(rawExpBytes));
        await conn.ExecuteAsync("""
            INSERT INTO UserTokens (UserId, TokenHash, TokenType, ExpiresAt)
            VALUES (@UserId, @TokenHash, 'AccountActivation', NOW() - INTERVAL '1 hour');
            """,
            new { UserId = expUserId, TokenHash = expHash });

        var expResp = await client.PostAsJsonAsync("/api/auth/activate", new { Token = rawExpToken, NewPassword = "NewPass123!" });
        Assert.Equal(HttpStatusCode.BadRequest, expResp.StatusCode);

        // 4. Soft-deleted user cannot activate even with valid unexpired token
        var delUserId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, Email, PhoneNumber, UserType, IsActive, DeletedAt)
            VALUES ('DeletedAct', @Email, @Phone, 'Staff', FALSE, NOW())
            RETURNING Id;
            """,
            new { Email = $"delact_{Guid.NewGuid():N}@example.com", Phone = $"+919{Random.Shared.Next(100000000, 999999999)}" });
        var delToken = await activationSvc.CreateActivationTokenAsync(delUserId, CancellationToken.None);

        var delActResp = await client.PostAsJsonAsync("/api/auth/activate", new { Token = delToken, NewPassword = "NewPass123!" });
        Assert.Equal(HttpStatusCode.BadRequest, delActResp.StatusCode);
    }

    [Fact]
    public async Task Deactivation_RevokesResetTokens_And_BlocksPasswordReset()
    {
        using var client = _factory.CreateClient();
        var (_, _, adminToken) = await SeedAndLoginAsync("Admin");
        var (empId, _, _) = await SeedAndLoginAsync("Employee");

        var (rawResetToken, resetHash) = PasswordResetTokenHelper.GenerateToken();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await conn.ExecuteAsync("""
                INSERT INTO UserTokens (UserId, TokenHash, TokenType, ExpiresAt)
                VALUES (@UserId, @TokenHash, @TokenType, NOW() + INTERVAL '1 hour');
                """,
                new { UserId = empId, TokenHash = resetHash, TokenType = PasswordResetTokenHelper.TokenType });
        }

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var delResp = await client.DeleteAsync($"/api/users/{empId}");
        Assert.Equal(HttpStatusCode.NoContent, delResp.StatusCode);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var usedAt = await conn.QuerySingleAsync<DateTime?>(
                "SELECT UsedAt FROM UserTokens WHERE UserId = @UserId AND TokenHash = @TokenHash;",
                new { UserId = empId, TokenHash = resetHash });
            Assert.NotNull(usedAt);
        }

        var resetResp = await client.PostAsJsonAsync($"/api/auth/reset-password/{rawResetToken}", new
        {
            NewPassword = "ResetPass123!"
        });
        Assert.Equal(HttpStatusCode.BadRequest, resetResp.StatusCode);
    }

    [Fact]
    public async Task ProtectedEndpoint_RejectsValidlySignedJwt_ForMissingUser()
    {
        using var scope = _factory.Services.CreateScope();
        var jwtService = scope.ServiceProvider.GetRequiredService<IJwtService>();
        var missingToken = jwtService.GenerateToken(
            Guid.NewGuid(),
            "missing@example.com",
            "Ghost",
            new[] { "Admin" });

        using var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", missingToken);
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/api/misc/roles")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/api/users")).StatusCode);
    }

    [Fact]
    public async Task TokenValidation_ComparesRolesOrderIndependently()
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var jwtService = scope.ServiceProvider.GetRequiredService<IJwtService>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var email = $"multi_{Guid.NewGuid():N}@example.com";
        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, UserType, IsActive)
            VALUES ('Multi', 'Role', @Email, @Phone, 'Staff', TRUE)
            RETURNING Id;
            """,
            new { Email = email, Phone = $"+919{Random.Shared.Next(100000000, 999999999)}" });

        await conn.ExecuteAsync("""
            INSERT INTO UserRoles (UserId, RoleId)
            SELECT @UserId, Id FROM Roles WHERE Name IN ('Employee', 'Technician');
            """,
            new { UserId = userId });

        // Reversed order + duplicate role in JWT should still validate against {Employee, Technician}
        var reorderedToken = jwtService.GenerateToken(
            userId,
            email,
            "Multi",
            new[] { "Technician", "Employee", "Technician" });

        using var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", reorderedToken);
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/api/misc/roles")).StatusCode);
    }

    [Fact]
    public async Task PasswordReset_EnforcesSingleUse_And_ConcurrentConsumption()
    {
        using var client = _factory.CreateClient();
        var (empId, _, _) = await SeedAndLoginAsync("Employee");
        var (rawResetToken, resetHash) = PasswordResetTokenHelper.GenerateToken();

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            await conn.ExecuteAsync("""
                INSERT INTO UserTokens (UserId, TokenHash, TokenType, ExpiresAt)
                VALUES (@UserId, @TokenHash, @TokenType, NOW() + INTERVAL '1 hour');
                """,
                new { UserId = empId, TokenHash = resetHash, TokenType = PasswordResetTokenHelper.TokenType });
        }

        var t1 = client.PostAsJsonAsync($"/api/auth/reset-password/{rawResetToken}", new { NewPassword = "NewPass123!" });
        var t2 = client.PostAsJsonAsync($"/api/auth/reset-password/{rawResetToken}", new { NewPassword = "NewPass456!" });
        var results = await Task.WhenAll(t1, t2);
        var codes = results.Select(r => r.StatusCode).OrderBy(c => (int)c).ToArray();
        Assert.Equal(HttpStatusCode.OK, codes[0]);
        Assert.Equal(HttpStatusCode.BadRequest, codes[1]);

        var replay = await client.PostAsJsonAsync($"/api/auth/reset-password/{rawResetToken}", new { NewPassword = "NewPass789!" });
        Assert.Equal(HttpStatusCode.BadRequest, replay.StatusCode);
    }

    [Fact]
    public async Task ConcurrentPasswordReset_Versus_AdminDeactivation_MaintainsConsistentState()
    {
        for (var iteration = 0; iteration < 3; iteration++)
        {
            var (_, _, adminToken) = await SeedAndLoginAsync("Admin");
            var (empId, _, _) = await SeedAndLoginAsync("Employee");
            var (rawResetToken, resetHash) = PasswordResetTokenHelper.GenerateToken();

            using (var scope = _factory.Services.CreateScope())
            {
                var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
                await using var conn = await db.CreateOpenConnectionAsync();
                await conn.ExecuteAsync("""
                    INSERT INTO UserTokens (UserId, TokenHash, TokenType, ExpiresAt)
                    VALUES (@UserId, @TokenHash, @TokenType, NOW() + INTERVAL '1 hour');
                    """,
                    new { UserId = empId, TokenHash = resetHash, TokenType = PasswordResetTokenHelper.TokenType });
            }

            using var adminClient = _factory.CreateClient();
            using var anonClient = _factory.CreateClient();
            adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

            var deleteTask = adminClient.DeleteAsync($"/api/users/{empId}");
            var resetTask = anonClient.PostAsJsonAsync($"/api/auth/reset-password/{rawResetToken}", new
            {
                NewPassword = "ConcurrentReset123!"
            });

            await Task.WhenAll(deleteTask, resetTask);

            var delStatus = (await deleteTask).StatusCode;
            var resetStatus = (await resetTask).StatusCode;

            Assert.Equal(HttpStatusCode.NoContent, delStatus);
            Assert.True(resetStatus is HttpStatusCode.OK or HttpStatusCode.BadRequest);

            // Regardless of which won the race, user must now be deactivated, token marked used, and subsequent reset rejected
            using (var scope = _factory.Services.CreateScope())
            {
                var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
                await using var conn = await db.CreateOpenConnectionAsync();
                var state = await conn.QuerySingleAsync<(bool IsActive, DateTime? DeletedAt)>(
                    "SELECT IsActive, DeletedAt FROM Users WHERE Id = @Id;",
                    new { Id = empId });
                Assert.False(state.IsActive);
                Assert.NotNull(state.DeletedAt);

                var usedAt = await conn.QuerySingleAsync<DateTime?>(
                    "SELECT UsedAt FROM UserTokens WHERE UserId = @UserId AND TokenHash = @TokenHash;",
                    new { UserId = empId, TokenHash = resetHash });
                Assert.NotNull(usedAt);
            }

            var afterReset = await anonClient.PostAsJsonAsync($"/api/auth/reset-password/{rawResetToken}", new
            {
                NewPassword = "AfterDeactivation123!"
            });
            Assert.Equal(HttpStatusCode.BadRequest, afterReset.StatusCode);
        }
    }

    [Fact]
    public async Task PendingActivation_EmailDelivery_CommitOrder_FailureHandling_And_ConfigGuards()
    {
        var (_, _, adminToken) = await SeedAndLoginAsync("Admin");
        Guid employeeRoleId;
        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            employeeRoleId = await conn.QuerySingleAsync<Guid>("SELECT Id FROM Roles WHERE Name = 'Employee';");
        }

        // 1. Unconfigured ActivationPath -> 503 ConfigurationError, no user created
        using (var unconfiguredClient = _factory.CreateClient())
        {
            unconfiguredClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
            var unconfEmail = $"unconf_{Guid.NewGuid():N}@example.com";
            var unconfResp = await unconfiguredClient.PostAsJsonAsync("/api/users", new
            {
                FirstName = "Unconf",
                Email = unconfEmail,
                PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
                Password = "ValidPass123!",
                IsActive = false,
                RoleIds = new[] { employeeRoleId }
            });
            Assert.Equal(HttpStatusCode.ServiceUnavailable, unconfResp.StatusCode);
        }

        // 2. Configured ActivationPath with recording email double
        var recorder = new RecordingEmailService();
        using var configuredApp = _factory.WithWebHostBuilder(b =>
        {
            b.UseSetting("Frontend:ActivationPath", "/activate");
            b.ConfigureAppConfiguration((_, cfg) =>
            {
                cfg.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Frontend:ActivationPath"] = "/activate"
                });
            });
            b.ConfigureServices(services =>
            {
                services.RemoveAll<IEmailService>();
                services.AddSingleton<IEmailService>(recorder);
            });
        });

        using var client = configuredApp.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // 2a. Missing email for pending account -> 400, no email sent
        var noEmailResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "NoEmail",
            Email = "",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            IsActive = false,
            RoleIds = new[] { employeeRoleId }
        });
        Assert.Equal(HttpStatusCode.BadRequest, noEmailResp.StatusCode);
        Assert.Empty(recorder.SentEmails);

        // 2b. Invalid role rollback -> 400, no email sent
        var badRoleResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "BadRolePending",
            Email = $"badp_{Guid.NewGuid():N}@example.com",
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            IsActive = false,
            RoleIds = new[] { Guid.NewGuid() }
        });
        Assert.Equal(HttpStatusCode.BadRequest, badRoleResp.StatusCode);
        Assert.Empty(recorder.SentEmails);

        // 2c. Valid pending account -> committed, token created, email sent after commit
        var pendingEmail = $"pend_email_{Guid.NewGuid():N}@example.com";
        var okPendingResp = await client.PostAsJsonAsync("/api/users", new
        {
            FirstName = "PendingUser",
            Email = pendingEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            IsActive = false,
            RoleIds = new[] { employeeRoleId }
        });
        Assert.Equal(HttpStatusCode.OK, okPendingResp.StatusCode);
        var created = await okPendingResp.Content.ReadFromJsonAsync<CreateUserResponse>();
        Assert.NotNull(created);
        Assert.False(created!.IsActive);
        Assert.True(created.ActivationEmailSent);
        Assert.Single(recorder.SentEmails);
        Assert.Equal(pendingEmail, recorder.SentEmails[0].ToEmail);
        Assert.Contains("http://localhost:4200/activate?token=", recorder.SentEmails[0].HtmlBody);

        // Extract raw token from test double URL and activate via /api/auth/activate
        var marker = "http://localhost:4200/activate?token=";
        var start = recorder.SentEmails[0].HtmlBody.IndexOf(marker, StringComparison.Ordinal) + marker.Length;
        var end = recorder.SentEmails[0].HtmlBody.IndexOf('"', start);
        var rawToken = Uri.UnescapeDataString(recorder.SentEmails[0].HtmlBody[start..end]);

        var actResp = await client.PostAsJsonAsync("/api/auth/activate", new
        {
            Token = rawToken,
            NewPassword = "ActivatedPass123!"
        });
        Assert.Equal(HttpStatusCode.OK, actResp.StatusCode);

        // 3. Email delivery failure after commit -> user & token preserved, ActivationEmailSent == false
        var failingRecorder = new RecordingEmailService { ShouldThrow = true };
        using var failingEmailApp = _factory.WithWebHostBuilder(b =>
        {
            b.UseSetting("Frontend:ActivationPath", "/activate");
            b.ConfigureAppConfiguration((_, cfg) =>
            {
                cfg.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Frontend:ActivationPath"] = "/activate"
                });
            });
            b.ConfigureServices(services =>
            {
                services.RemoveAll<IEmailService>();
                services.AddSingleton<IEmailService>(failingRecorder);
            });
        });

        using var failClient = failingEmailApp.CreateClient();
        failClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var failEmail = $"fail_email_{Guid.NewGuid():N}@example.com";
        var failPendingResp = await failClient.PostAsJsonAsync("/api/users", new
        {
            FirstName = "EmailFail",
            Email = failEmail,
            PhoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            Password = "ValidPass123!",
            IsActive = false,
            RoleIds = new[] { employeeRoleId }
        });
        Assert.Equal(HttpStatusCode.OK, failPendingResp.StatusCode);
        var failCreated = await failPendingResp.Content.ReadFromJsonAsync<CreateUserResponse>();
        Assert.NotNull(failCreated);
        Assert.False(failCreated!.IsActive);
        Assert.False(failCreated.ActivationEmailSent);

        using (var scope = _factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var tokenCount = await conn.QuerySingleAsync<int>(
                "SELECT COUNT(*) FROM UserTokens WHERE UserId = @UserId AND TokenType = 'AccountActivation' AND UsedAt IS NULL;",
                new { UserId = failCreated.Id });
            Assert.Equal(1, tokenCount);
        }
    }

    private sealed class RecordingEmailService : IEmailService
    {
        public bool ShouldThrow { get; init; }
        public List<(string ToEmail, string Subject, string HtmlBody)> SentEmails { get; } = new();

        public Task SendEmailAsync(
            string toEmail,
            string subject,
            string htmlBody,
            string? plainTextBody = null,
            CancellationToken ct = default)
        {
            if (ShouldThrow)
            {
                throw new InvalidOperationException("Simulated SMTP outage.");
            }

            SentEmails.Add((toEmail, subject, htmlBody));
            return Task.CompletedTask;
        }

        public Task SendPasswordResetEmailAsync(
            string toEmail,
            string firstName,
            string resetUrl,
            int expirationMinutes,
            CancellationToken ct = default) =>
            Task.CompletedTask;
    }

    private sealed class FailingDbConnectionFactory : IDbConnectionFactory
    {
        public System.Data.IDbConnection CreateConnection() =>
            throw new NpgsqlException("Simulated database unavailability.");

        public Task<NpgsqlConnection> CreateOpenConnectionAsync(CancellationToken ct = default) =>
            throw new NpgsqlException("Simulated database unavailability.");
    }
}
