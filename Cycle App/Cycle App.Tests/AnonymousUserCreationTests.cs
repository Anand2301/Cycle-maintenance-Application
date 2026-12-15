using System.Net;
using System.Net.Http.Json;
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

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class AnonymousUserCreationTests
{
    private static WebApplicationFactory<Program> CreateFactory(
        string environment,
        bool allowAnonymousUserCreation,
        bool adminBootstrapEnabled = false,
        string? adminBootstrapSecret = null)
    {
        return new WebApplicationFactory<Program>().WithWebHostBuilder(builder =>
        {
            var testCs = TestEnvironmentHelper.LoadTestConnectionString();
            builder.UseEnvironment(environment);
            builder.UseSetting("ConnectionStrings:DefaultConnection", testCs);
            builder.UseSetting("Jwt:Secret", "Phase07_AnonUserTest_JwtSecret_Min32Bytes!");
            builder.UseSetting("Jwt:Issuer", "CycleMaintenance");
            builder.UseSetting("Jwt:Audience", "CycleMaintenanceClient");
            builder.UseSetting("Jwt:ExpirationMinutes", "60");
            builder.UseSetting("Frontend:BaseUrl", "http://localhost:4200");
            builder.UseSetting("DevelopmentAuth:AllowAnonymousUserCreation", allowAnonymousUserCreation ? "true" : "false");
            builder.UseSetting("AdminBootstrap:Enabled", adminBootstrapEnabled ? "true" : "false");
            if (adminBootstrapSecret is not null)
            {
                builder.UseSetting("AdminBootstrap:Secret", adminBootstrapSecret);
            }

            builder.ConfigureAppConfiguration((_, cfg) =>
            {
                var dict = new Dictionary<string, string?>
                {
                    ["ConnectionStrings:DefaultConnection"] = testCs,
                    ["Jwt:Secret"] = "Phase07_AnonUserTest_JwtSecret_Min32Bytes!",
                    ["Jwt:Issuer"] = "CycleMaintenance",
                    ["Jwt:Audience"] = "CycleMaintenanceClient",
                    ["Jwt:ExpirationMinutes"] = "60",
                    ["Frontend:BaseUrl"] = "http://localhost:4200",
                    ["DevelopmentAuth:AllowAnonymousUserCreation"] = allowAnonymousUserCreation ? "true" : "false",
                    ["AdminBootstrap:Enabled"] = adminBootstrapEnabled ? "true" : "false"
                };
                if (adminBootstrapSecret is not null)
                {
                    dict["AdminBootstrap:Secret"] = adminBootstrapSecret;
                }
                cfg.AddInMemoryCollection(dict);
            });

            builder.ConfigureServices(services =>
            {
                services.RemoveAll<IEmailService>();
                services.AddScoped<IEmailService, NoOpEmailService>();
            });
        });
    }

    private sealed class NoOpEmailService : IEmailService
    {
        public Task SendEmailAsync(
            string toEmail,
            string subject,
            string htmlBody,
            string? plainTextBody = null,
            CancellationToken cancellationToken = default) => Task.CompletedTask;

        public Task SendPasswordResetEmailAsync(
            string toEmail,
            string firstName,
            string resetUrl,
            int expirationMinutes,
            CancellationToken cancellationToken = default) => Task.CompletedTask;
    }

    private static async Task<Guid> GetRoleIdAsync(WebApplicationFactory<Program> factory, string roleName)
    {
        using var scope = factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();
        return await conn.QuerySingleAsync<Guid>(
            "SELECT Id FROM Roles WHERE Name = @RoleName AND IsActive = TRUE;",
            new { RoleName = roleName });
    }

    [Fact]
    public async Task Production_WithoutOptIn_RejectsAnonymousCreateUserWith401()
    {
        await using var factory = CreateFactory("Production", allowAnonymousUserCreation: false);
        using var client = factory.CreateClient();

        var resp = await client.PostAsJsonAsync("/api/users", new
        {
            firstName = "Blocked",
            lastName = "Anon",
            email = "blocked@example.com",
            phoneNumber = "+919876543210",
            password = "AnonUser@1234",
            isActive = true,
            roleIds = new[] { Guid.NewGuid() }
        });

        Assert.Equal(HttpStatusCode.Unauthorized, resp.StatusCode);
    }

    [Fact]
    public async Task Production_WithOptInAndLoopback_AllowsEmployeeCreation_HashesPassword_And_RejectsDuplicates()
    {
        await using var factory = CreateFactory("Production", allowAnonymousUserCreation: true);
        using var client = factory.CreateClient();
        var employeeRoleId = await GetRoleIdAsync(factory, "Employee");

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"anon_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string rawPassword = "AnonUser@1234";

        var payload = new
        {
            firstName = "Anon",
            lastName = "Technician",
            email,
            phoneNumber = phone,
            password = rawPassword,
            isActive = true,
            roleIds = new[] { employeeRoleId }
        };

        var response = await client.PostAsJsonAsync("/api/users", payload);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);

        var created = await response.Content.ReadFromJsonAsync<CreateUserResponse>();
        Assert.NotNull(created);
        Assert.NotEqual(Guid.Empty, created!.Id);
        Assert.Equal(email, created.Email);

        using (var scope = factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var storedHash = await conn.QuerySingleAsync<string>(
                "SELECT PasswordHash FROM Users WHERE Id = @Id;",
                new { created.Id });
            Assert.NotEqual(rawPassword, storedHash);
            Assert.True(hasher.VerifyPassword(rawPassword, storedHash));
        }

        var dupResponse = await client.PostAsJsonAsync("/api/users", payload);
        Assert.Equal(HttpStatusCode.Conflict, dupResponse.StatusCode);
    }

    [Fact]
    public async Task Production_WithOptIn_RejectsAdminRoleWith403_NonLoopbackHostWith403_And_KeepsOtherEndpoints401()
    {
        await using var factory = CreateFactory("Production", allowAnonymousUserCreation: true);
        using var client = factory.CreateClient();
        var adminRoleId = await GetRoleIdAsync(factory, "Admin");
        var employeeRoleId = await GetRoleIdAsync(factory, "Employee");

        var unique = Guid.NewGuid().ToString("N")[..8];
        var adminResp = await client.PostAsJsonAsync("/api/users", new
        {
            firstName = "Escalate",
            lastName = "Attempt",
            email = $"priv_{unique}@example.com",
            phoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            password = "AnonUser@1234",
            isActive = true,
            roleIds = new[] { adminRoleId }
        });
        Assert.Equal(HttpStatusCode.Forbidden, adminResp.StatusCode);

        // Non-loopback Host header rejected with 403
        using var nonLoopbackReq = new HttpRequestMessage(HttpMethod.Post, "/api/users")
        {
            Content = JsonContent.Create(new
            {
                firstName = "Remote",
                lastName = "Host",
                email = $"remote_{unique}@example.com",
                phoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
                password = "AnonUser@1234",
                isActive = true,
                roleIds = new[] { employeeRoleId }
            })
        };
        nonLoopbackReq.Headers.Host = "example.com";
        var nonLoopbackResp = await client.SendAsync(nonLoopbackReq);
        Assert.Equal(HttpStatusCode.Forbidden, nonLoopbackResp.StatusCode);

        // Invalid payload -> 400
        var invalidResp = await client.PostAsJsonAsync("/api/users", new
        {
            firstName = "",
            phoneNumber = "",
            password = "123"
        });
        Assert.Equal(HttpStatusCode.BadRequest, invalidResp.StatusCode);

        // Other protected endpoints remain 401 without JWT
        var getUsersResp = await client.GetAsync("/api/users");
        Assert.Equal(HttpStatusCode.Unauthorized, getUsersResp.StatusCode);
    }

    [Fact]
    public async Task Production_AdminBootstrap_RejectsInvalidSecretWith403_And_RejectsExistingAdminWith409()
    {
        const string bootstrapSecret = "OneTime_AdminBootstrap_Secret_AtLeast32Bytes!";
        await using var factory = CreateFactory(
            "Production",
            allowAnonymousUserCreation: true,
            adminBootstrapEnabled: true,
            adminBootstrapSecret: bootstrapSecret);
        using var client = factory.CreateClient();
        var adminRoleId = await GetRoleIdAsync(factory, "Admin");

        var unique = Guid.NewGuid().ToString("N")[..8];
        var payload = new
        {
            firstName = "Bootstrap",
            lastName = "Admin",
            email = $"boot_{unique}@example.com",
            phoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            password = "BootAdmin@1234",
            isActive = true,
            roleIds = new[] { adminRoleId }
        };

        // Wrong secret -> 403
        using var wrongReq = new HttpRequestMessage(HttpMethod.Post, "/api/users")
        {
            Content = JsonContent.Create(payload)
        };
        wrongReq.Headers.Add("X-Bootstrap-Secret", "wrong-secret");
        var wrongResp = await client.SendAsync(wrongReq);
        Assert.Equal(HttpStatusCode.Forbidden, wrongResp.StatusCode);

        // Valid secret when an Admin already exists in cycle_maintenance_test -> 409 Conflict
        using var validReq = new HttpRequestMessage(HttpMethod.Post, "/api/users")
        {
            Content = JsonContent.Create(payload)
        };
        validReq.Headers.Add("X-Bootstrap-Secret", bootstrapSecret);
        var conflictResp = await client.SendAsync(validReq);
        Assert.Equal(HttpStatusCode.Conflict, conflictResp.StatusCode);
    }
}
