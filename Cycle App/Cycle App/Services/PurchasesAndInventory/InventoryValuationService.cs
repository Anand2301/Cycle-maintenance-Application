using System.Data;
using Dapper;

namespace CycleMaintenance.Services.PurchasesAndInventory;

public interface IInventoryValuationService
{
    Task<InventoryUpdateResult> RecordPurchaseReceiptAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid productId,
        int quantity,
        decimal totalInventoryCost,
        decimal unitInventoryCost,
        Guid purchaseId,
        Guid purchaseItemId,
        string referenceNumber,
        Guid actorUserId,
        CancellationToken ct);

    Task<InventoryUpdateResult> ConsumeStockAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid productId,
        int quantity,
        Guid? ticketId,
        Guid? ticketPartId,
        string? referenceNumber,
        Guid actorUserId,
        CancellationToken ct);
}

public sealed record InventoryUpdateResult(
    int QuantityOnHand,
    decimal? AverageUnitCost,
    decimal? TotalInventoryValue,
    string ValuationStatus);

public sealed class InsufficientStockException : InvalidOperationException
{
    public InsufficientStockException(string message) : base(message) { }
}

public sealed class InventoryValuationService : IInventoryValuationService
{
    public async Task<InventoryUpdateResult> RecordPurchaseReceiptAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid productId,
        int quantity,
        decimal totalInventoryCost,
        decimal unitInventoryCost,
        Guid purchaseId,
        Guid purchaseItemId,
        string referenceNumber,
        Guid actorUserId,
        CancellationToken ct)
    {
        if (quantity <= 0)
            throw new ArgumentOutOfRangeException(nameof(quantity), "Receipt quantity must be greater than zero.");

        var state = await LockOrInitializeInventoryAsync(connection, transaction, serviceCenterId, productId, ct);

        const string insertTxSql = """
            INSERT INTO public.InventoryTransactions (
                ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
                ReferenceNumber, AllowNegativeOverride, Notes, CreatedByUserId,
                UnitCost, TotalCost, PurchaseId, PurchaseItemId
            )
            VALUES (
                @ServiceCenterId, @ProductId, 'Received', @QuantityChange, 0,
                @ReferenceNumber, FALSE, @Notes, @ActorUserId,
                @UnitCost, @TotalCost, @PurchaseId, @PurchaseItemId
            )
            RETURNING QuantityAfter;
            """;

        var newQty = await connection.QuerySingleAsync<int>(
            new CommandDefinition(
                insertTxSql,
                new
                {
                    ServiceCenterId = serviceCenterId,
                    ProductId = productId,
                    QuantityChange = quantity,
                    ReferenceNumber = referenceNumber,
                    Notes = $"Purchase receipt {referenceNumber}",
                    ActorUserId = actorUserId,
                    UnitCost = unitInventoryCost,
                    TotalCost = totalInventoryCost,
                    PurchaseId = purchaseId,
                    PurchaseItemId = purchaseItemId
                },
                transaction: transaction,
                cancellationToken: ct));

        decimal? newValue;
        decimal? newAvg;
        string newStatus;

        if (string.Equals(state.ValuationStatus, "Unknown", StringComparison.OrdinalIgnoreCase))
        {
            // Existing stock lacks reliable cost: preserve Unknown status rather than inventing zero costs.
            newValue = null;
            newAvg = null;
            newStatus = "Unknown";
        }
        else
        {
            var existingValue = state.TotalInventoryValue ?? 0.00m;
            newValue = PurchaseTaxCalculator.Round2(existingValue + totalInventoryCost);
            newAvg = newQty > 0 ? PurchaseTaxCalculator.Round4(newValue.Value / newQty) : null;
            newStatus = newQty > 0 ? "Known" : "NoStock";
        }

        const string updateValSql = """
            UPDATE public.ServiceCenterInventory
            SET AverageUnitCost = @AverageUnitCost,
                TotalInventoryValue = @TotalInventoryValue,
                ValuationStatus = @ValuationStatus,
                UpdatedAt = NOW()
            WHERE Id = @Id;
            """;

        await connection.ExecuteAsync(
            new CommandDefinition(
                updateValSql,
                new
                {
                    state.Id,
                    AverageUnitCost = newAvg,
                    TotalInventoryValue = newValue,
                    ValuationStatus = newStatus
                },
                transaction: transaction,
                cancellationToken: ct));

        return new InventoryUpdateResult(newQty, newAvg, newValue, newStatus);
    }

    public async Task<InventoryUpdateResult> ConsumeStockAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid productId,
        int quantity,
        Guid? ticketId,
        Guid? ticketPartId,
        string? referenceNumber,
        Guid actorUserId,
        CancellationToken ct)
    {
        if (quantity <= 0)
            throw new ArgumentOutOfRangeException(nameof(quantity), "Consumption quantity must be greater than zero.");

        var state = await LockOrInitializeInventoryAsync(connection, transaction, serviceCenterId, productId, ct);

        if (state.QuantityOnHand < quantity)
        {
            throw new InsufficientStockException(
                $"Insufficient stock for product {productId} at service centre {serviceCenterId}. Available: {state.QuantityOnHand}, requested: {quantity}.");
        }

        decimal? txUnitCost = state.AverageUnitCost;
        decimal? txTotalCost = txUnitCost.HasValue
            ? PurchaseTaxCalculator.Round2(txUnitCost.Value * quantity)
            : null;

        const string insertTxSql = """
            INSERT INTO public.InventoryTransactions (
                ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
                TicketId, TicketPartId, ReferenceNumber, AllowNegativeOverride, Notes,
                CreatedByUserId, UnitCost, TotalCost
            )
            VALUES (
                @ServiceCenterId, @ProductId, 'ConsumedInTicket', @QuantityChange, 0,
                @TicketId, @TicketPartId, @ReferenceNumber, FALSE, @Notes,
                @ActorUserId, @UnitCost, @TotalCost
            )
            RETURNING QuantityAfter;
            """;

        var newQty = await connection.QuerySingleAsync<int>(
            new CommandDefinition(
                insertTxSql,
                new
                {
                    ServiceCenterId = serviceCenterId,
                    ProductId = productId,
                    QuantityChange = -quantity,
                    TicketId = ticketId,
                    TicketPartId = ticketPartId,
                    ReferenceNumber = referenceNumber,
                    Notes = ticketId.HasValue ? $"Consumed in ticket {ticketId}" : "Workshop consumption",
                    ActorUserId = actorUserId,
                    UnitCost = txUnitCost,
                    TotalCost = txTotalCost
                },
                transaction: transaction,
                cancellationToken: ct));

        decimal? newValue;
        decimal? newAvg;
        string newStatus;

        if (newQty == 0)
        {
            newValue = 0.00m;
            newAvg = null;
            newStatus = "NoStock";
        }
        else if (string.Equals(state.ValuationStatus, "Unknown", StringComparison.OrdinalIgnoreCase))
        {
            newValue = null;
            newAvg = null;
            newStatus = "Unknown";
        }
        else
        {
            var existingValue = state.TotalInventoryValue ?? 0.00m;
            var deducted = txTotalCost ?? 0.00m;
            newValue = Math.Max(0.00m, PurchaseTaxCalculator.Round2(existingValue - deducted));
            newAvg = PurchaseTaxCalculator.Round4(newValue.Value / newQty);
            newStatus = "Known";
        }

        const string updateValSql = """
            UPDATE public.ServiceCenterInventory
            SET AverageUnitCost = @AverageUnitCost,
                TotalInventoryValue = @TotalInventoryValue,
                ValuationStatus = @ValuationStatus,
                UpdatedAt = NOW()
            WHERE Id = @Id;
            """;

        await connection.ExecuteAsync(
            new CommandDefinition(
                updateValSql,
                new
                {
                    state.Id,
                    AverageUnitCost = newAvg,
                    TotalInventoryValue = newValue,
                    ValuationStatus = newStatus
                },
                transaction: transaction,
                cancellationToken: ct));

        return new InventoryUpdateResult(newQty, newAvg, newValue, newStatus);
    }

    private static async Task<InventoryRow> LockOrInitializeInventoryAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid productId,
        CancellationToken ct)
    {
        const string selectSql = """
            SELECT Id, QuantityOnHand, AverageUnitCost, TotalInventoryValue, ValuationStatus
            FROM public.ServiceCenterInventory
            WHERE ServiceCenterId = @ServiceCenterId AND ProductId = @ProductId
            FOR UPDATE;
            """;

        var row = await connection.QuerySingleOrDefaultAsync<InventoryRow>(
            new CommandDefinition(selectSql, new { ServiceCenterId = serviceCenterId, ProductId = productId }, transaction: transaction, cancellationToken: ct));

        if (row is not null)
            return row;

        const string initSql = """
            INSERT INTO public.ServiceCenterInventory (ServiceCenterId, ProductId, QuantityOnHand, ValuationStatus, UpdatedAt)
            VALUES (@ServiceCenterId, @ProductId, 0, 'NoStock', NOW())
            ON CONFLICT (ServiceCenterId, ProductId) DO NOTHING;
            """;

        await connection.ExecuteAsync(
            new CommandDefinition(initSql, new { ServiceCenterId = serviceCenterId, ProductId = productId }, transaction: transaction, cancellationToken: ct));

        return await connection.QuerySingleAsync<InventoryRow>(
            new CommandDefinition(selectSql, new { ServiceCenterId = serviceCenterId, ProductId = productId }, transaction: transaction, cancellationToken: ct));
    }

    private sealed class InventoryRow
    {
        public Guid Id { get; set; }
        public int QuantityOnHand { get; set; }
        public decimal? AverageUnitCost { get; set; }
        public decimal? TotalInventoryValue { get; set; }
        public string ValuationStatus { get; set; } = "NoStock";
    }
}
