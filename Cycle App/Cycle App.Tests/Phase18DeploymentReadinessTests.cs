using System.Net;
using System.Text.Json;
using Cycle_App.Configuration;
using Cycle_App.Data;
using CycleMaintenance.Services.Email;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Npgsql;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase18DeploymentReadinessTests
{
    private const string TestJwtSecret = "Phase18_DeploymentReadiness_JwtSecret_Min32Bytes!";

    private sealed class NoOpEmailService : IEmailService
    {
        public Task SendEmailAsync(string toEmail, string subject, string htmlBody, string? plainTextBody = null, CancellationToken cancellationToken = default) => Task.CompletedTask;
        public Task SendPasswordResetEmailAsync(string toEmail, string firstName, string resetUrl, int expirationMinutes, CancellationToken cancellationToken = default) => Task.CompletedTask;
    }

    private sealed class FailingDbConnectionFactory : IDbConnectionFactory
    {
        public System.Data.IDbConnection CreateConnection() => throw new NpgsqlException("Simulated database outage");
        public Task<NpgsqlConnection> CreateOpenConnectionAsync(CancellationToken ct = default) => throw new NpgsqlException("Simulated database outage");
    }

    private static WebApplicationFactory<Program> CreateFactory(
        string environment,
        Dictionary<string, string?>? extraConfig = null,
        bool simulateDbOutage = false)
    {
        return new WebApplicationFactory<Program>().WithWebHostBuilder(builder =>
        {
            var testCs = TestEnvironmentHelper.LoadTestConnectionString();
            var settings = new Dictionary<string, string?>
            {
                ["ConnectionStrings:DefaultConnection"] = testCs,
                ["Jwt:Secret"] = TestJwtSecret,
                ["Jwt:Issuer"] = "CycleMaintenance",
                ["Jwt:Audience"] = "CycleMaintenanceClient",
                ["Jwt:ExpirationMinutes"] = "60",
                ["Frontend:BaseUrl"] = "https://freewheeldashboard.netlify.app"
            };
            if (extraConfig is not null)
            {
                foreach (var kv in extraConfig) settings[kv.Key] = kv.Value;
            }

            builder.UseEnvironment(environment);
            foreach (var kv in settings)
            {
                if (kv.Value is not null) builder.UseSetting(kv.Key, kv.Value);
            }

            builder.ConfigureAppConfiguration((_, cfg) => cfg.AddInMemoryCollection(settings));
            builder.ConfigureServices(services =>
            {
                services.RemoveAll<IEmailService>();
                services.AddScoped<IEmailService, NoOpEmailService>();
                if (simulateDbOutage)
                {
                    services.RemoveAll<IDbConnectionFactory>();
                    services.AddSingleton<IDbConnectionFactory, FailingDbConnectionFactory>();
                }
            });
        });
    }

    [Theory]
    [InlineData("10000", null, null, "http://0.0.0.0:10000")]
    [InlineData("8080", null, null, "http://0.0.0.0:8080")]
    [InlineData(null, null, null, null)]
    [InlineData("10000", "http://localhost:5277", null, null)]
    [InlineData("10000", null, "5277", null)]
    public void ResolveRuntimeListenUrl_HandlesValidAndExplicitPrecedence(
        string? port, string? urls, string? httpPorts, string? expected)
    {
        Assert.Equal(expected, RuntimeDeploymentExtensions.ResolveRuntimeListenUrl(port, urls, httpPorts));
    }

    [Theory]
    [InlineData("0")]
    [InlineData("-1")]
    [InlineData("65536")]
    [InlineData("notaport")]
    public void ResolveRuntimeListenUrl_RejectsInvalidPort(string port)
    {
        Assert.Throws<InvalidOperationException>(() =>
            RuntimeDeploymentExtensions.ResolveRuntimeListenUrl(port, null, null));
    }

    [Fact]
    public void ResolveCorsAllowedOrigins_EnforcesHttpsAndNoWildcardsInProduction()
    {
        var prodEnv = TestEnvironmentHelper.CreateHostEnvironment("Production");

        var validCfg = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["Cors:AllowedOrigins:0"] = "https://freewheeldashboard.netlify.app/"
            }).Build();
        Assert.Equal(["https://freewheeldashboard.netlify.app"], RuntimeDeploymentExtensions.ResolveCorsAllowedOrigins(validCfg, prodEnv));

        foreach (var bad in new[] { "*", "https://*.netlify.app", "http://localhost:4200", "https://example.com/api", "not-a-url" })
        {
            var badCfg = new ConfigurationBuilder()
                .AddInMemoryCollection(new Dictionary<string, string?> { ["Cors:AllowedOrigins:0"] = bad })
                .Build();
            Assert.Throws<InvalidOperationException>(() => RuntimeDeploymentExtensions.ResolveCorsAllowedOrigins(badCfg, prodEnv));
        }

        // Omitted Cors:AllowedOrigins in Production with HTTP Frontend:BaseUrl must NOT fall back to localhost
        var httpFallbackCfg = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?> { ["Frontend:BaseUrl"] = "http://localhost:4200" })
            .Build();
        Assert.Empty(RuntimeDeploymentExtensions.ResolveCorsAllowedOrigins(httpFallbackCfg, prodEnv));
    }

    [Fact]
    public void TryConfigureTrustedForwardedHeaders_RejectsBlanketTrustAndInvalidCidrs()
    {
        var disabledCfg = new ConfigurationBuilder().Build();
        Assert.False(RuntimeDeploymentExtensions.TryConfigureTrustedForwardedHeaders(new ForwardedHeadersOptions(), disabledCfg));

        var emptyTrustCfg = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?> { ["ForwardedHeaders:Enabled"] = "true" })
            .Build();
        Assert.Throws<InvalidOperationException>(() =>
            RuntimeDeploymentExtensions.TryConfigureTrustedForwardedHeaders(new ForwardedHeadersOptions(), emptyTrustCfg));

        var badCidrCfg = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["ForwardedHeaders:Enabled"] = "true",
                ["ForwardedHeaders:KnownNetworks:0"] = "not-a-cidr"
            }).Build();
        Assert.Throws<InvalidOperationException>(() =>
            RuntimeDeploymentExtensions.TryConfigureTrustedForwardedHeaders(new ForwardedHeadersOptions(), badCidrCfg));

        var validCfg = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["ForwardedHeaders:Enabled"] = "true",
                ["ForwardedHeaders:ForwardLimit"] = "1",
                ["ForwardedHeaders:KnownProxies:0"] = "10.0.0.1",
                ["ForwardedHeaders:KnownNetworks:0"] = "10.0.0.0/24"
            }).Build();
        var opts = new ForwardedHeadersOptions();
        Assert.True(RuntimeDeploymentExtensions.TryConfigureTrustedForwardedHeaders(opts, validCfg));
        Assert.Contains(IPAddress.Parse("10.0.0.1"), opts.KnownProxies);
        Assert.Contains(System.Net.IPNetwork.Parse("10.0.0.0/24"), opts.KnownIPNetworks);
    }

    [Fact]
    public async Task HealthEndpoints_LiveAndReady_ReturnMinimalSafePayloads()
    {
        await using var factory = CreateFactory("Production");
        using var client = factory.CreateClient();

        var live = await client.GetAsync("/health/live");
        Assert.Equal(HttpStatusCode.OK, live.StatusCode);
        using (var doc = JsonDocument.Parse(await live.Content.ReadAsStringAsync()))
        {
            Assert.Equal("live", doc.RootElement.GetProperty("status").GetString());
            Assert.Single(doc.RootElement.EnumerateObject());
        }

        var ready = await client.GetAsync("/health/ready");
        Assert.Equal(HttpStatusCode.OK, ready.StatusCode);
        using (var doc = JsonDocument.Parse(await ready.Content.ReadAsStringAsync()))
        {
            Assert.Equal("ready", doc.RootElement.GetProperty("status").GetString());
            Assert.Single(doc.RootElement.EnumerateObject());
        }
    }

    [Fact]
    public async Task HealthReady_Returns503WithoutLeakingDetails_WhenDatabaseUnavailable()
    {
        await using var factory = CreateFactory("Production", simulateDbOutage: true);
        using var client = factory.CreateClient();

        var live = await client.GetAsync("/health/live");
        Assert.Equal(HttpStatusCode.OK, live.StatusCode);

        var ready = await client.GetAsync("/health/ready");
        Assert.Equal(HttpStatusCode.ServiceUnavailable, ready.StatusCode);
        var body = await ready.Content.ReadAsStringAsync();
        Assert.DoesNotContain("Simulated", body, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("Exception", body, StringComparison.OrdinalIgnoreCase);
        using var doc = JsonDocument.Parse(body);
        Assert.Equal("unavailable", doc.RootElement.GetProperty("status").GetString());
        Assert.Single(doc.RootElement.EnumerateObject());
    }

    [Fact]
    public async Task ProductionCorsPreflight_AllowsConfiguredHttpsOriginAndRejectsOthers()
    {
        await using var factory = CreateFactory("Production", new Dictionary<string, string?>
        {
            ["Cors:AllowedOrigins:0"] = "https://freewheeldashboard.netlify.app"
        });
        using var client = factory.CreateClient();

        var allowed = new HttpRequestMessage(HttpMethod.Options, "/api/auth/login");
        allowed.Headers.Add("Origin", "https://freewheeldashboard.netlify.app");
        allowed.Headers.Add("Access-Control-Request-Method", "POST");
        allowed.Headers.Add("Access-Control-Request-Headers", "Authorization, Content-Type");
        var allowedResp = await client.SendAsync(allowed);
        Assert.True(allowedResp.Headers.TryGetValues("Access-Control-Allow-Origin", out var values));
        Assert.Equal("https://freewheeldashboard.netlify.app", values.Single());

        foreach (var deniedOrigin in new[] { "http://localhost:4200", "https://evil.example.com" })
        {
            var denied = new HttpRequestMessage(HttpMethod.Options, "/api/auth/login");
            denied.Headers.Add("Origin", deniedOrigin);
            denied.Headers.Add("Access-Control-Request-Method", "POST");
            var deniedResp = await client.SendAsync(denied);
            Assert.False(deniedResp.Headers.Contains("Access-Control-Allow-Origin"), $"Origin {deniedOrigin} should not be allowed.");
        }
    }
}
