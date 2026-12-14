using System.Data;
using Dapper;
using Npgsql;

namespace Cycle_App.Data;

public class DbConnectionFactory : IDbConnectionFactory
{
    static DbConnectionFactory()
    {
        SqlMapper.AddTypeHandler(new DateOnlyTypeHandler());
    }

    private sealed class DateOnlyTypeHandler : SqlMapper.TypeHandler<DateOnly>
    {
        public override void SetValue(IDbDataParameter parameter, DateOnly value)
        {
            parameter.DbType = DbType.Date;
            parameter.Value = value.ToDateTime(TimeOnly.MinValue);
        }

        public override DateOnly Parse(object value) => value switch
        {
            DateOnly d => d,
            DateTime dt => DateOnly.FromDateTime(dt),
            _ => DateOnly.FromDateTime(Convert.ToDateTime(value))
        };
    }

    private const string LegacyDatabaseName = "neondb";
    private const string ApprovedDevDatabaseName = "cycle_maintenance_dev";
    private const string ApprovedTestDatabaseName = "cycle_maintenance_test";

    private readonly string _connectionString;

    public DbConnectionFactory(IConfiguration configuration, IHostEnvironment environment)
    {
        var raw = configuration.GetConnectionString("DefaultConnection");
        if (string.IsNullOrWhiteSpace(raw))
        {
            throw new InvalidOperationException("DefaultConnection is not configured.");
        }

        ValidateConnectionTarget(raw, environment);
        _connectionString = raw;
    }

    public IDbConnection CreateConnection()
    {
        return new NpgsqlConnection(_connectionString);
    }

    public async Task<NpgsqlConnection> CreateOpenConnectionAsync(CancellationToken ct = default)
    {
        var connection = new NpgsqlConnection(_connectionString);
        try
        {
            await connection.OpenAsync(ct);
            return connection;
        }
        catch
        {
            await connection.DisposeAsync();
            throw;
        }
    }

    public static void ValidateConnectionTarget(string connectionString, IHostEnvironment environment)
    {
        var builder = new NpgsqlConnectionStringBuilder(connectionString);
        var host = (builder.Host ?? string.Empty).Trim();
        var database = (builder.Database ?? string.Empty).Trim();

        if (string.Equals(database, LegacyDatabaseName, StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException(
                "Legacy database 'neondb' is prohibited. Configure the canonical database target.");
        }

        if (environment.IsDevelopment() || environment.IsEnvironment("Testing"))
        {
            if (host.Contains("neon.tech", StringComparison.OrdinalIgnoreCase) ||
                (!string.Equals(host, "127.0.0.1", StringComparison.OrdinalIgnoreCase) &&
                 !string.Equals(host, "localhost", StringComparison.OrdinalIgnoreCase)))
            {
                throw new InvalidOperationException(
                    "Remote or Neon database hosts are prohibited in Development/Testing environments.");
            }

            if (environment.IsEnvironment("Testing") &&
                !string.Equals(database, ApprovedTestDatabaseName, StringComparison.OrdinalIgnoreCase))
            {
                throw new InvalidOperationException(
                    $"Testing environment must target '{ApprovedTestDatabaseName}'.");
            }

            if (environment.IsDevelopment() &&
                !string.Equals(database, ApprovedDevDatabaseName, StringComparison.OrdinalIgnoreCase))
            {
                throw new InvalidOperationException(
                    $"Development environment must target '{ApprovedDevDatabaseName}'.");
            }
        }
    }
}
