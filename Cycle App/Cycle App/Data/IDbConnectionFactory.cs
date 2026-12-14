using System.Data;
using Npgsql;

namespace Cycle_App.Data;

public interface IDbConnectionFactory
{
    IDbConnection CreateConnection();

    Task<NpgsqlConnection> CreateOpenConnectionAsync(CancellationToken ct = default);
}
