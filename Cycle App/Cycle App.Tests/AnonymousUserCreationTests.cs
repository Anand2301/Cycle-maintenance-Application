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
            builder.UseSetting("Frontend:ActivationPath", "/auth/activate");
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
                    ["Frontend:ActivationPath"] = "/auth/activate",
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
    public async Task Production_WithOptInFlag_StillRejectsAnonymousCreateUserWith401_AndAllowsAuthorizedAdminCreation()
    {
        await using var factory = CreateFactory("Production", allowAnonymousUserCreation: true);
        using var anonClient = factory.CreateClient();
        var employeeRoleId = await GetRoleIdAsync(factory, "Employee");

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"anon_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string rawPassword = "AnonUser@1234";

        var payload = new
        {
            firstName = "AdminCreated",
            lastName = "Technician",
            email,
            phoneNumber = phone,
            password = rawPassword,
            isActive = false,
            roleIds = new[] { employeeRoleId }
        };

        // Unauthenticated POST /api/users must remain 401 Unauthorized even when opt-in config is set
        var anonResponse = await anonClient.PostAsJsonAsync("/api/users", payload);
        Assert.Equal(HttpStatusCode.Unauthorized, anonResponse.StatusCode);

        // Authorized Admin creates pending onboarding user, password is hashed, duplicate rejected with 409
        var adminEmail = $"adm_{unique}@example.com";
        var adminPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        var adminRoleId = await GetRoleIdAsync(factory, "Admin");
        using (var scope = factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var adminId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
                VALUES ('Admin', 'Actor', @Email, @Phone, @Hash, 'Staff', TRUE)
                RETURNING Id;
                """, new { Email = adminEmail, Phone = adminPhone, Hash = hasher.HashPassword("AdminPass@1234") });
            await conn.ExecuteAsync("INSERT INTO UserRoles (Id, UserId, RoleId, CreatedAt) VALUES (gen_random_uuid(), @UserId, @RoleId, NOW());",
                new { UserId = adminId, RoleId = adminRoleId });
        }

        var loginResp = await anonClient.PostAsJsonAsync("/api/auth/login", new { Login = adminEmail, Password = "AdminPass@1234" });
        Assert.Equal(HttpStatusCode.OK, loginResp.StatusCode);
        var loginBody = await loginResp.Content.ReadFromJsonAsync<CycleMaintenance.Features.Authentication.Login.LoginResponse>();

        using var adminClient = factory.CreateClient();
        adminClient.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", loginBody!.AccessToken);

        var response = await adminClient.PostAsJsonAsync("/api/users", payload);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);

        var created = await response.Content.ReadFromJsonAsync<CreateUserResponse>();
        Assert.NotNull(created);
        Assert.NotEqual(Guid.Empty, created!.Id);
        Assert.Equal(email, created.Email);
        Assert.False(created.IsActive);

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

        var dupResponse = await adminClient.PostAsJsonAsync("/api/users", payload);
        Assert.Equal(HttpStatusCode.Conflict, dupResponse.StatusCode);
    }

    [Fact]
    public async Task Production_NonAdminUser_IsRejectedWith403_And_OtherEndpointsRemain401()
    {
        await using var factory = CreateFactory("Production", allowAnonymousUserCreation: true);
        using var anonClient = factory.CreateClient();
        var employeeRoleId = await GetRoleIdAsync(factory, "Employee");

        var unique = Guid.NewGuid().ToString("N")[..8];
        var techEmail = $"tech_{unique}@example.com";
        var techPhone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        using (var scope = factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
            var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
            await using var conn = await db.CreateOpenConnectionAsync();
            var techId = await conn.QuerySingleAsync<Guid>("""
                INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive)
                VALUES ('Tech', 'Actor', @Email, @Phone, @Hash, 'Staff', TRUE)
                RETURNING Id;
                """, new { Email = techEmail, Phone = techPhone, Hash = hasher.HashPassword("TechPass@1234") });
            await conn.ExecuteAsync("INSERT INTO UserRoles (Id, UserId, RoleId, CreatedAt) VALUES (gen_random_uuid(), @UserId, @RoleId, NOW());",
                new { UserId = techId, RoleId = employeeRoleId });
        }

        var loginResp = await anonClient.PostAsJsonAsync("/api/auth/login", new { Login = techEmail, Password = "TechPass@1234" });
        Assert.Equal(HttpStatusCode.OK, loginResp.StatusCode);
        var loginBody = await loginResp.Content.ReadFromJsonAsync<CycleMaintenance.Features.Authentication.Login.LoginResponse>();

        using var techClient = factory.CreateClient();
        techClient.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", loginBody!.AccessToken);

        var forbiddenResp = await techClient.PostAsJsonAsync("/api/users", new
        {
            firstName = "Escalate",
            lastName = "Attempt",
            email = $"priv_{unique}@example.com",
            phoneNumber = $"+919{Random.Shared.Next(100000000, 999999999)}",
            password = "AnonUser@1234",
            isActive = true,
            roleIds = new[] { employeeRoleId }
        });
        Assert.Equal(HttpStatusCode.Forbidden, forbiddenResp.StatusCode);

        // Other protected endpoints remain 401 without JWT
        var getUsersResp = await anonClient.GetAsync("/api/users");
        Assert.Equal(HttpStatusCode.Unauthorized, getUsersResp.StatusCode);
    }

    [Fact]
    public async Task Production_AdminBootstrapHeader_DoesNotBypassJwtAuthorization()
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

        using var wrongReq = new HttpRequestMessage(HttpMethod.Post, "/api/users")
        {
            Content = JsonContent.Create(payload)
        };
        wrongReq.Headers.Add("X-Bootstrap-Secret", "wrong-secret");
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.SendAsync(wrongReq)).StatusCode);

        using var validReq = new HttpRequestMessage(HttpMethod.Post, "/api/users")
        {
            Content = JsonContent.Create(payload)
        };
        validReq.Headers.Add("X-Bootstrap-Secret", bootstrapSecret);
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.SendAsync(validReq)).StatusCode);
    }
}
