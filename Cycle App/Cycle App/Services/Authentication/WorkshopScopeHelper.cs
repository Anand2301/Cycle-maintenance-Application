using System.Data;
using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using Dapper;

namespace CycleMaintenance.Services.Authentication;

public static class WorkshopScopeHelper
{
    public static async Task<bool> UserHasServiceCenterAsync(
        IDbConnection conn,
        IDbTransaction? tx,
        Guid userId,
        Guid serviceCenterId,
        CancellationToken ct)
    {
        if (userId == Guid.Empty || serviceCenterId == Guid.Empty)
            return false;

        var count = await conn.QuerySingleAsync<int>(new CommandDefinition("""
            SELECT COUNT(*)
            FROM public.UserServiceCenters
            WHERE UserId = @UserId AND ServiceCenterId = @ServiceCenterId;
            """, new { UserId = userId, ServiceCenterId = serviceCenterId }, transaction: tx, cancellationToken: ct));

        return count > 0;
    }

    public static async Task<IReadOnlyList<Guid>> GetUserServiceCenterIdsAsync(
        IDbConnection conn,
        IDbTransaction? tx,
        Guid userId,
        CancellationToken ct)
    {
        if (userId == Guid.Empty)
            return Array.Empty<Guid>();

        return (await conn.QueryAsync<Guid>(new CommandDefinition("""
            SELECT ServiceCenterId
            FROM public.UserServiceCenters
            WHERE UserId = @UserId;
            """, new { UserId = userId }, transaction: tx, cancellationToken: ct))).ToList();
    }

    public static async Task<bool> CanAccessTicketForBillingAsync(
        IDbConnection conn,
        IDbTransaction? tx,
        ICurrentUserService currentUser,
        Guid serviceCenterId,
        Guid? assigneeId,
        CancellationToken ct)
    {
        if (currentUser.IsAdmin)
            return true;

        if (currentUser.IsManager)
            return await UserHasServiceCenterAsync(conn, tx, currentUser.UserId, serviceCenterId, ct);

        if (currentUser.IsPureTechnician)
        {
            if (assigneeId != currentUser.UserId)
                return false;

            return await UserHasServiceCenterAsync(conn, tx, currentUser.UserId, serviceCenterId, ct);
        }

        return false;
    }

    public static string ComputeInvoiceSnapshotHash(
        IEnumerable<(string ItemType, Guid? ProductId, Guid? ServiceId, string Description, int Quantity, decimal UnitPrice, decimal DiscountAmount, decimal GstRate)> lines)
    {
        var sb = new StringBuilder();
        foreach (var l in lines)
        {
            sb.Append(l.ItemType.Trim().ToUpperInvariant()).Append('|')
              .Append(l.ProductId?.ToString("N") ?? "-").Append('|')
              .Append(l.ServiceId?.ToString("N") ?? "-").Append('|')
              .Append(l.Description.Trim()).Append('|')
              .Append(l.Quantity.ToString(CultureInfo.InvariantCulture)).Append('|')
              .Append(l.UnitPrice.ToString("0.00", CultureInfo.InvariantCulture)).Append('|')
              .Append(l.DiscountAmount.ToString("0.00", CultureInfo.InvariantCulture)).Append('|')
              .Append(l.GstRate.ToString("0.00", CultureInfo.InvariantCulture)).Append('\n');
        }

        var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(sb.ToString()));
        return Convert.ToHexString(bytes).ToLowerInvariant();
    }
}
