using Npgsql;

namespace CycleMaintenance.Services.Authentication;

public interface IAccountActivationService
{
    Task<string> CreateActivationTokenAsync(
        Guid userId,
        CancellationToken ct);

    Task<string> CreateActivationTokenAsync(
        NpgsqlConnection connection,
        NpgsqlTransaction transaction,
        Guid userId,
        CancellationToken ct);
}
