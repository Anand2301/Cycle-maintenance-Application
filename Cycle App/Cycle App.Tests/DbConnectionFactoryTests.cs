using Cycle_App.Data;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Npgsql;

namespace Cycle_App.Tests;

public class DbConnectionFactoryTests
{
    private static IConfiguration BuildConfig(string? connStr)
    {
        var dict = new Dictionary<string, string?>();
        if (connStr is not null)
        {
            dict["ConnectionStrings:DefaultConnection"] = connStr;
        }

        return new ConfigurationBuilder().AddInMemoryCollection(dict).Build();
    }

    [Fact]
    public void ValidLocalDevConfiguration_Succeeds()
    {
        var config = BuildConfig("Host=127.0.0.1;Port=5435;Database=cycle_maintenance_dev;Username=cycle_app_runtime;Password=dummy;");
        var factory = new DbConnectionFactory(config, TestEnvironmentHelper.CreateHostEnvironment(Environments.Development));
        using var conn = factory.CreateConnection();
        Assert.NotNull(conn);
    }

    [Fact]
    public void MissingDatabaseConfiguration_Throws()
    {
        var config = BuildConfig(null);
        Assert.Throws<InvalidOperationException>(() =>
            new DbConnectionFactory(config, TestEnvironmentHelper.CreateHostEnvironment(Environments.Development)));
    }

    [Fact]
    public void LegacyNeondbTarget_Rejected()
    {
        var config = BuildConfig("Host=127.0.0.1;Port=5435;Database=neondb;Username=u;Password=p;");
        Assert.Throws<InvalidOperationException>(() =>
            new DbConnectionFactory(config, TestEnvironmentHelper.CreateHostEnvironment(Environments.Development)));
    }

    [Fact]
    public void RemoteNeonDatabaseTarget_Rejected()
    {
        var config = BuildConfig("Host=ep-proud-dust-bddo1hc6.c-8.us-east-2.aws.neon.tech;Port=5432;Database=cycle-maintenance;Username=u;Password=p;");
        Assert.Throws<InvalidOperationException>(() =>
            new DbConnectionFactory(config, TestEnvironmentHelper.CreateHostEnvironment(Environments.Development)));
    }

    [Fact]
    public void TestingEnvironment_RejectsDevelopmentDatabase()
    {
        var config = BuildConfig("Host=127.0.0.1;Port=5435;Database=cycle_maintenance_dev;Username=cycle_app_runtime;Password=p;");
        Assert.Throws<InvalidOperationException>(() =>
            new DbConnectionFactory(config, TestEnvironmentHelper.CreateHostEnvironment("Testing")));
    }

    [Fact]
    public async Task LocalTestDatabaseConnection_Succeeds()
    {
        var cs = TestEnvironmentHelper.LoadTestConnectionString();
        var config = BuildConfig(cs);
        var factory = new DbConnectionFactory(config, TestEnvironmentHelper.CreateHostEnvironment("Testing"));
        await using var conn = await factory.CreateOpenConnectionAsync();
        Assert.Equal(System.Data.ConnectionState.Open, conn.State);
    }

    [Fact]
    public async Task InvalidPortConnection_FailsCleanly()
    {
        var config = BuildConfig("Host=127.0.0.1;Port=59999;Database=cycle_maintenance_test;Username=u;Password=p;Timeout=1;");
        var factory = new DbConnectionFactory(config, TestEnvironmentHelper.CreateHostEnvironment("Testing"));
        await Assert.ThrowsAnyAsync<NpgsqlException>(() => factory.CreateOpenConnectionAsync());
    }
}
