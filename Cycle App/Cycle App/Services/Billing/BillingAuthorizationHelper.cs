using System.Data;
using CycleMaintenance.Features.Billing.CreateInvoice;
using CycleMaintenance.Services.Authentication;
using Dapper;

namespace CycleMaintenance.Services.Billing;

public static class BillingAuthorizationHelper
{
    public static async Task<string?> ValidateTechnicianPricingAndDiscountsAsync(
        IDbConnection conn,
        IDbTransaction tx,
        IEnumerable<CreateInvoiceEndpoint.ItemRequest> items,
        CancellationToken ct)
    {
        foreach (var item in items)
        {
            if (item.DiscountAmount != 0m)
                return "Only Admin or Manager can apply or modify invoice discounts.";

            if (item.UnitPrice < 0m || item.Quantity <= 0)
                return "Invalid item quantity or unit price.";

            if (string.Equals(item.ItemType?.Trim(), "Part", StringComparison.OrdinalIgnoreCase) && item.ProductId.HasValue)
            {
                var dbPrice = await conn.QuerySingleOrDefaultAsync<decimal?>(new CommandDefinition(
                    "SELECT UnitPrice FROM public.Products WHERE Id = @Id AND IsActive = TRUE;",
                    new { Id = item.ProductId.Value }, transaction: tx, cancellationToken: ct));

                if (!dbPrice.HasValue)
                    return "Referenced catalogue part not found.";

                if (decimal.Round(item.UnitPrice, 2, MidpointRounding.AwayFromZero) != decimal.Round(dbPrice.Value, 2, MidpointRounding.AwayFromZero))
                    return "Technicians cannot override catalogue part unit prices.";
            }
            else if (string.Equals(item.ItemType?.Trim(), "Service", StringComparison.OrdinalIgnoreCase) && item.ServiceId.HasValue)
            {
                var dbPrice = await conn.QuerySingleOrDefaultAsync<decimal?>(new CommandDefinition(
                    "SELECT BasePrice FROM public.Services WHERE Id = @Id AND IsActive = TRUE;",
                    new { Id = item.ServiceId.Value }, transaction: tx, cancellationToken: ct));

                if (!dbPrice.HasValue)
                    return "Referenced catalogue service not found.";

                if (decimal.Round(item.UnitPrice, 2, MidpointRounding.AwayFromZero) != decimal.Round(dbPrice.Value, 2, MidpointRounding.AwayFromZero))
                    return "Technicians cannot override catalogue service prices.";
            }
        }

        return null;
    }

    public static async Task<bool> VerifyDiscountApprovalForTechnicianIssueAsync(
        IDbConnection conn,
        IDbTransaction tx,
        Guid invoiceId,
        decimal invoiceDiscountAmount,
        Guid? approvedByUserId,
        string? approvedSnapshotHash,
        CancellationToken ct)
    {
        var dbLines = (await conn.QueryAsync<(string ItemType, Guid? ProductId, Guid? ServiceId, string Description, int Quantity, decimal UnitPrice, decimal DiscountAmount, decimal GstRate)>(
            new CommandDefinition("""
                SELECT ItemType, ProductId, ServiceId, Description, Quantity, UnitPrice, DiscountAmount, GstRate
                FROM public.InvoiceItems
                WHERE InvoiceId = @InvoiceId
                ORDER BY Id ASC;
                """, new { InvoiceId = invoiceId }, transaction: tx, cancellationToken: ct))).ToList();

        var hasAnyDiscount = invoiceDiscountAmount > 0m || dbLines.Any(l => l.DiscountAmount > 0m);
        if (!hasAnyDiscount)
            return true;

        if (!approvedByUserId.HasValue || string.IsNullOrWhiteSpace(approvedSnapshotHash))
            return false;

        var approverValid = await conn.QuerySingleAsync<int>(new CommandDefinition("""
            SELECT COUNT(*)
            FROM public.Users u
            INNER JOIN public.UserRoles ur ON ur.UserId = u.Id
            INNER JOIN public.Roles r ON r.Id = ur.RoleId
            WHERE u.Id = @UserId
              AND u.IsActive = TRUE
              AND u.DeletedAt IS NULL
              AND r.IsActive = TRUE
              AND r.Name IN ('Admin', 'Manager');
            """, new { UserId = approvedByUserId.Value }, transaction: tx, cancellationToken: ct));

        if (approverValid == 0)
            return false;

        var currentHash = WorkshopScopeHelper.ComputeInvoiceSnapshotHash(dbLines);
        return string.Equals(currentHash, approvedSnapshotHash, StringComparison.OrdinalIgnoreCase);
    }
}
