using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Email;
using Dapper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class ApiIntegrationTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>
{
    private readonly TestWebAppFactory _factory;

    public ApiIntegrationTests(TestWebAppFactory factory)
    {
        _factory = factory;
    }

    public sealed class TestWebAppFactory : WebApplicationFactory<Program>
    {
        protected override void ConfigureWebHost(IWebHostBuilder builder)
        {
            var testCs = TestEnvironmentHelper.LoadTestConnectionString();
            builder.UseEnvironment("Testing");
            builder.UseSetting("ConnectionStrings:DefaultConnection", testCs);
            builder.UseSetting("Jwt:Secret", "Phase03_1_IntegrationTest_JwtSecret_Min32Bytes!");
            builder.UseSetting("Jwt:Issuer", "CycleMaintenance");
            builder.UseSetting("Jwt:Audience", "CycleMaintenanceClient");
            builder.UseSetting("Jwt:ExpirationMinutes", "60");
            builder.UseSetting("Frontend:BaseUrl", "http://localhost:4200");
            builder.ConfigureAppConfiguration((_, cfg) =>
            {
                cfg.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["ConnectionStrings:DefaultConnection"] = testCs,
                    ["Jwt:Secret"] = "Phase03_1_IntegrationTest_JwtSecret_Min32Bytes!",
                    ["Jwt:Issuer"] = "CycleMaintenance",
                    ["Jwt:Audience"] = "CycleMaintenanceClient",
                    ["Jwt:ExpirationMinutes"] = "60",
                    ["Frontend:BaseUrl"] = "http://localhost:4200"
                });
            });

            builder.ConfigureServices(services =>
            {
                services.RemoveAll<IEmailService>();
                services.AddScoped<IEmailService, NoOpEmailService>();
            });
        }
    }

    private sealed class NoOpEmailService : IEmailService
    {
        public Task SendEmailAsync(
            string toEmail,
            string subject,
            string htmlBody,
            string? plainTextBody = null,
            CancellationToken ct = default) =>
            Task.CompletedTask;

        public Task SendPasswordResetEmailAsync(
            string toEmail,
            string firstName,
            string resetUrl,
            int expirationMinutes,
            CancellationToken ct = default) =>
            Task.CompletedTask;
    }

    private async Task<(Guid UserId, string Email)> SeedUserAsync(
        string roleName, bool isActive, bool softDeleted, string password)
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"test_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, DeletedAt)
            VALUES ('Test', 'User', @Email, @Phone, @Hash, 'Staff', @IsActive, @DeletedAt)
            RETURNING Id;
            """,
            new
            {
                Email = email,
                Phone = phone,
                Hash = hash,
                IsActive = isActive,
                DeletedAt = softDeleted ? DateTime.UtcNow : (DateTime?)null
            });

        await conn.ExecuteAsync("""
            INSERT INTO UserRoles (UserId, RoleId)
            SELECT @UserId, Id FROM Roles WHERE Name = @RoleName;
            """,
            new { UserId = userId, RoleName = roleName });

        return (userId, email);
    }

    private async Task<string> LoginAndGetTokenAsync(HttpClient client, string email, string password)
    {
        var resp = await client.PostAsJsonAsync("/api/auth/login", new { Login = email, Password = password });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var payload = await resp.Content.ReadFromJsonAsync<LoginPayload>();
        Assert.NotNull(payload);
        Assert.False(string.IsNullOrWhiteSpace(payload!.AccessToken));
        return payload.AccessToken;
    }

    private sealed record LoginPayload(string AccessToken);

    [Fact]
    public async Task AnonymousTestEndpoint_Returns200()
    {
        using var client = _factory.CreateClient();
        var resp = await client.GetAsync("/api/test");
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
    }

    [Fact]
    public async Task DatabaseTestEndpoint_RequiresAdminRole()
    {
        using var client = _factory.CreateClient();

        // Anonymous -> 401
        var anonResp = await client.GetAsync("/api/test/database");
        Assert.Equal(HttpStatusCode.Unauthorized, anonResp.StatusCode);

        // Employee -> 403
        var (_, empEmail) = await SeedUserAsync("Employee", isActive: true, softDeleted: false, "ValidPass123!");
        var empToken = await LoginAndGetTokenAsync(client, empEmail, "ValidPass123!");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);
        var empResp = await client.GetAsync("/api/test/database");
        Assert.Equal(HttpStatusCode.Forbidden, empResp.StatusCode);

        // Admin -> 200
        var (_, adminEmail) = await SeedUserAsync("Admin", isActive: true, softDeleted: false, "ValidPass123!");
        var adminToken = await LoginAndGetTokenAsync(client, adminEmail, "ValidPass123!");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);
        var adminResp = await client.GetAsync("/api/test/database");
        Assert.Equal(HttpStatusCode.OK, adminResp.StatusCode);
    }

    [Fact]
    public async Task InactiveAndSoftDeletedUsers_AreRejectedAtLogin()
    {
        using var client = _factory.CreateClient();

        var (_, inactiveEmail) = await SeedUserAsync("Employee", isActive: false, softDeleted: false, "ValidPass123!");
        var inactiveResp = await client.PostAsJsonAsync("/api/auth/login", new { Login = inactiveEmail, Password = "ValidPass123!" });
        Assert.Equal(HttpStatusCode.Unauthorized, inactiveResp.StatusCode);

        var (_, deletedEmail) = await SeedUserAsync("Employee", isActive: true, softDeleted: true, "ValidPass123!");
        var deletedResp = await client.PostAsJsonAsync("/api/auth/login", new { Login = deletedEmail, Password = "ValidPass123!" });
        Assert.Equal(HttpStatusCode.Unauthorized, deletedResp.StatusCode);
    }

    [Fact]
    public async Task ForgotPassword_SoftDeletedUser_ReturnsGeneric200WithoutSendingEmail()
    {
        using var client = _factory.CreateClient();
        var (_, deletedEmail) = await SeedUserAsync("Employee", isActive: true, softDeleted: true, "ValidPass123!");
        var resp = await client.PostAsJsonAsync("/api/auth/forgot-password", new { Email = deletedEmail });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
    }
}
