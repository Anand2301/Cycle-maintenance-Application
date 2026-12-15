using System.Net;
using System.Text.Json;
using CycleMaintenance.Services.Email;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class ProductionHardeningTests
{
    private static WebApplicationFactory<Program> CreateFactory(string environment, string jwtSecret = "Phase06B_HardeningTest_JwtSecret_Min32Bytes!")
    {
        return new WebApplicationFactory<Program>().WithWebHostBuilder(builder =>
        {
            var testCs = TestEnvironmentHelper.LoadTestConnectionString();
            builder.UseEnvironment(environment);
            builder.UseSetting("ConnectionStrings:DefaultConnection", testCs);
            builder.UseSetting("Jwt:Secret", jwtSecret);
            builder.UseSetting("Jwt:Issuer", "CycleMaintenance");
            builder.UseSetting("Jwt:Audience", "CycleMaintenanceClient");
            builder.UseSetting("Jwt:ExpirationMinutes", "60");
            builder.UseSetting("Frontend:BaseUrl", "http://localhost:4200");
            builder.ConfigureAppConfiguration((_, cfg) =>
            {
                cfg.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["ConnectionStrings:DefaultConnection"] = testCs,
                    ["Jwt:Secret"] = jwtSecret,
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

    [Theory]
    [InlineData("Production")]
    [InlineData("Staging")]
    public async Task NonDevelopment_ExposesHealth_And_BlocksSwaggerAndTestRoutes(string environment)
    {
        await using var factory = CreateFactory(environment);
        using var client = factory.CreateClient();

        var healthResponse = await client.GetAsync("/health");
        Assert.Equal(HttpStatusCode.OK, healthResponse.StatusCode);

        var healthJson = await healthResponse.Content.ReadAsStringAsync();
        using var doc = JsonDocument.Parse(healthJson);
        Assert.Equal("healthy", doc.RootElement.GetProperty("status").GetString());
        Assert.Single(doc.RootElement.EnumerateObject());

        foreach (var blockedPath in new[]
        {
            "/swagger/v1/swagger.json",
            "/swagger/index.html",
            "/api/test",
            "/api/test/database",
            "/api/test/authenticated",
            "/api/test/password-hash"
        })
        {
            var response = await client.GetAsync(blockedPath);
            Assert.True(
                response.StatusCode == HttpStatusCode.NotFound,
                $"Expected 404 for {blockedPath} in {environment}, got {(int)response.StatusCode} ({response.StatusCode})");
        }
    }

    [Fact]
    public async Task Testing_ExposesHealth_Swagger_And_TestRoutes()
    {
        await using var factory = CreateFactory("Testing");
        using var client = factory.CreateClient();

        var healthResponse = await client.GetAsync("/health");
        Assert.Equal(HttpStatusCode.OK, healthResponse.StatusCode);

        var swaggerResponse = await client.GetAsync("/swagger/index.html");
        Assert.Equal(HttpStatusCode.OK, swaggerResponse.StatusCode);

        var testResponse = await client.GetAsync("/api/test");
        Assert.Equal(HttpStatusCode.OK, testResponse.StatusCode);
    }

    [Fact]
    public void Production_FailsClosed_WhenJwtSecretMissing()
    {
        using var factory = CreateFactory("Production", jwtSecret: "");
        var ex = Assert.Throws<InvalidOperationException>(() => factory.CreateClient());
        Assert.Contains("JWT Secret", ex.Message, StringComparison.OrdinalIgnoreCase);
    }
}
