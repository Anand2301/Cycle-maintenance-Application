using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Hosting;

namespace Cycle_App.Tests;

internal static class TestEnvironmentHelper
{
    public static string LoadTestConnectionString()
    {
        var fromEnv = Environment.GetEnvironmentVariable("CYCLE_TEST_CONNECTION_STRING");
        if (!string.IsNullOrWhiteSpace(fromEnv))
        {
            return fromEnv.Trim();
        }

        var path = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),
            ".config",
            "cycle-maintenance-local",
            "test-connection.txt");

        if (File.Exists(path))
        {
            var content = File.ReadAllText(path).Trim();
            if (!string.IsNullOrWhiteSpace(content))
            {
                return content;
            }
        }

        throw new InvalidOperationException(
            "Test connection string not configured. Never fall back to DefaultConnection.");
    }

    public static IHostEnvironment CreateHostEnvironment(string environmentName) =>
        new TestHostEnvironment { EnvironmentName = environmentName };

    private sealed class TestHostEnvironment : IHostEnvironment
    {
        public string EnvironmentName { get; set; } = Environments.Development;
        public string ApplicationName { get; set; } = "Cycle App.Tests";
        public string ContentRootPath { get; set; } = Directory.GetCurrentDirectory();
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
    }
}
