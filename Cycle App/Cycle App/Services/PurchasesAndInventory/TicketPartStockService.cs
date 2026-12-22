using System.Data;
using System.Security.Cryptography;
using System.Text;
using CycleMaintenance.Services.Billing;
using Dapper;

namespace CycleMaintenance.Services.PurchasesAndInventory;

public sealed record PlannedTicketPartInput(
    Guid? TicketPartId,
    Guid ProductId,
    int Quantity,
    string? Notes = null);

public sealed record TicketPartDto(
    Guid Id,
    Guid TicketId,
    Guid? ServiceCenterId,
    Guid ProductId,
    string ProductName,
    decimal UnitPrice,
    decimal GstRate,
    int Quantity,
    int ReservedQuantity,
    int ConsumedQuantity,
    int ReleasedQuantity,
    string LineStatus,
    string? Notes,
    int PhysicalStock,
    int TotalReservedStock,
    int AvailableStock);

public sealed record TicketPartUsageEventDto(
    Guid Id,
    Guid TicketPartId,
    Guid TicketId,
    Guid ProductId,
    int Quantity,
    Guid InventoryTransactionId,
    decimal? UnitCostSnapshot,
    decimal? TotalCostSnapshot,
    string CostValuationStatus,
    Guid? WipJournalEntryId,
    Guid ConfirmedByUserId,
    DateTimeOffset ConfirmedAt,
    string IdempotencyKey,
    bool IdempotentReplay);

public sealed class TicketPartConflictException : InvalidOperationException
{
    public TicketPartConflictException(string message) : base(message) { }
}

public interface ITicketPartStockService
{
    Task<IReadOnlyList<TicketPartDto>> SyncPlannedPartsAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid ticketId,
        Guid serviceCenterId,
        IReadOnlyList<PlannedTicketPartInput> requestedParts,
        Guid actorUserId,
        CancellationToken ct);

    Task ReleaseAllUnusedOnTerminalAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid ticketId,
        string eventType,
        Guid actorUserId,
        string notes,
        CancellationToken ct);

    Task<TicketPartUsageEventDto> ConfirmPartUseAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid ticketId,
        Guid ticketPartId,
        int quantity,
        string idempotencyKey,
        Guid actorUserId,
        CancellationToken ct);

    Task<IReadOnlyList<TicketPartDto>> GetTicketPartsAsync(
        IDbConnection connection,
        Guid ticketId,
        CancellationToken ct,
        IDbTransaction? transaction = null);
}

public sealed class TicketPartStockService : ITicketPartStockService
{
    private readonly IInventoryValuationService _inventoryValuation;
    private readonly IBillingJournalService _billingJournal;

    public TicketPartStockService(
        IInventoryValuationService inventoryValuation,
        IBillingJournalService billingJournal)
    {
        _inventoryValuation = inventoryValuation;
        _billingJournal = billingJournal;
    }

    public async Task<IReadOnlyList<TicketPartDto>> SyncPlannedPartsAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid ticketId,
        Guid serviceCenterId,
        IReadOnlyList<PlannedTicketPartInput> requestedParts,
        Guid actorUserId,
        CancellationToken ct)
    {
        // Lock existing TicketParts rows for this ticket
        const string existingSql = """
            SELECT Id, TicketId, ServiceCenterId, ProductId, ProductName, UnitPrice, GstRate,
                   Quantity, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, LineStatus, Notes
            FROM public.TicketParts
            WHERE TicketId = @TicketId
            ORDER BY ProductId ASC, Id ASC
            FOR UPDATE;
            """;

        var existingLines = (await connection.QueryAsync<TicketPartDbRow>(
            new CommandDefinition(existingSql, new { TicketId = ticketId }, transaction: transaction, cancellationToken: ct)))
            .ToList();

        // Merge requested lines by ProductId if the same product appears multiple times
        var mergedRequests = new List<PlannedTicketPartInput>();
        foreach (var req in requestedParts)
        {
            if (req.ProductId == Guid.Empty)
                throw new ArgumentException("ProductId is required for each ticket part.");
            if (req.Quantity <= 0)
                throw new ArgumentException("Part quantity must be greater than zero.");

            var existingById = req.TicketPartId.HasValue
                ? mergedRequests.FindIndex(x => x.TicketPartId == req.TicketPartId)
                : mergedRequests.FindIndex(x => x.ProductId == req.ProductId && !x.TicketPartId.HasValue);

            if (existingById >= 0)
            {
                var prev = mergedRequests[existingById];
                mergedRequests[existingById] = prev with { Quantity = prev.Quantity + req.Quantity };
            }
            else
            {
                mergedRequests.Add(req);
            }
        }

        // Collect all involved product IDs and lock ServiceCenterInventory in deterministic order
        var allProductIds = existingLines.Select(x => x.ProductId)
            .Concat(mergedRequests.Select(x => x.ProductId))
            .Distinct()
            .OrderBy(x => x)
            .ToArray();

        if (allProductIds.Length == 0)
            return [];

        const string productsSql = """
            SELECT Id, Name, UnitPrice, GstRate, IsActive
            FROM public.Products
            WHERE Id = ANY(@Ids);
            """;
        var products = (await connection.QueryAsync<ProductLookup>(
            new CommandDefinition(productsSql, new { Ids = allProductIds }, transaction: transaction, cancellationToken: ct)))
            .ToDictionary(p => p.Id);

        foreach (var req in mergedRequests)
        {
            if (!products.TryGetValue(req.ProductId, out var prod))
                throw new ArgumentException($"Product '{req.ProductId}' does not exist.");
        }

        // Ensure inventory rows exist and lock them in deterministic ProductId order
        var invByProduct = new Dictionary<Guid, InventoryLockRow>();
        foreach (var prodId in allProductIds)
        {
            const string initInvSql = """
                INSERT INTO public.ServiceCenterInventory (ServiceCenterId, ProductId, QuantityOnHand, ReservedQuantity, ValuationStatus, UpdatedAt)
                VALUES (@ServiceCenterId, @ProductId, 0, 0, 'NoStock', NOW())
                ON CONFLICT (ServiceCenterId, ProductId) DO NOTHING;
                """;
            await connection.ExecuteAsync(new CommandDefinition(
                initInvSql, new { ServiceCenterId = serviceCenterId, ProductId = prodId }, transaction: transaction, cancellationToken: ct));

            const string lockInvSql = """
                SELECT Id, ProductId, QuantityOnHand, ReservedQuantity
                FROM public.ServiceCenterInventory
                WHERE ServiceCenterId = @ServiceCenterId AND ProductId = @ProductId
                FOR UPDATE;
                """;
            var inv = await connection.QuerySingleAsync<InventoryLockRow>(
                new CommandDefinition(lockInvSql, new { ServiceCenterId = serviceCenterId, ProductId = prodId }, transaction: transaction, cancellationToken: ct));
            invByProduct[prodId] = inv;
        }

        // Match requested lines to existing lines (preferring TicketPartId, else ProductId)
        var matchedExistingIds = new HashSet<Guid>();
        var plannedOps = new List<(TicketPartDbRow? Existing, PlannedTicketPartInput? Requested)>();

        foreach (var req in mergedRequests)
        {
            TicketPartDbRow? match = null;
            if (req.TicketPartId.HasValue)
            {
                match = existingLines.FirstOrDefault(e => e.Id == req.TicketPartId.Value && !matchedExistingIds.Contains(e.Id));
            }
            match ??= existingLines.FirstOrDefault(e => e.ProductId == req.ProductId && !matchedExistingIds.Contains(e.Id));

            if (match is not null)
                matchedExistingIds.Add(match.Id);

            plannedOps.Add((match, req));
        }

        foreach (var existing in existingLines)
        {
            if (!matchedExistingIds.Contains(existing.Id))
                plannedOps.Add((existing, null)); // Removed from ticket
        }

        // Validate per-product net reservation delta and consumed invariants before mutating
        var deltaByProduct = new Dictionary<Guid, int>();
        foreach (var (existing, req) in plannedOps)
        {
            if (existing is null && req is not null)
            {
                var prod = products[req.ProductId];
                if (!prod.IsActive)
                    throw new ArgumentException($"Product '{prod.Name}' is inactive and cannot be reserved.");

                deltaByProduct[req.ProductId] = deltaByProduct.GetValueOrDefault(req.ProductId) + req.Quantity;
            }
            else if (existing is not null && req is not null)
            {
                if (req.Quantity < existing.ConsumedQuantity)
                    throw new TicketPartConflictException(
                        $"Cannot reduce '{existing.ProductName}' below already confirmed consumed quantity ({existing.ConsumedQuantity}).");

                var newReserved = req.Quantity - existing.ConsumedQuantity;
                var delta = newReserved - existing.ReservedQuantity;
                if (delta > 0 && !products[req.ProductId].IsActive)
                    throw new ArgumentException($"Product '{existing.ProductName}' is inactive and cannot increase reservation.");

                deltaByProduct[req.ProductId] = deltaByProduct.GetValueOrDefault(req.ProductId) + delta;
            }
            else if (existing is not null && req is null)
            {
                if (existing.ConsumedQuantity > 0 && existing.ReservedQuantity == 0)
                    continue; // Already used, keep historical line; cannot remove consumed part

                if (existing.ConsumedQuantity > 0)
                    throw new TicketPartConflictException(
                        $"Cannot remove '{existing.ProductName}' because {existing.ConsumedQuantity} unit(s) have already been confirmed used.");

                deltaByProduct[existing.ProductId] = deltaByProduct.GetValueOrDefault(existing.ProductId) - existing.ReservedQuantity;
            }
        }

        foreach (var (prodId, netDelta) in deltaByProduct)
        {
            if (netDelta > 0)
            {
                var inv = invByProduct[prodId];
                var available = inv.QuantityOnHand - inv.ReservedQuantity;
                if (available < netDelta)
                {
                    var prodName = products[prodId].Name;
                    throw new InsufficientStockException(
                        $"Insufficient available stock for '{prodName}'. Requested additional: {netDelta}, available: {available} (on hand: {inv.QuantityOnHand}, reserved: {inv.ReservedQuantity}).");
                }
            }
        }

        // Apply inventory reservation deltas
        foreach (var (prodId, netDelta) in deltaByProduct.OrderBy(kv => kv.Key))
        {
            if (netDelta == 0) continue;
            var inv = invByProduct[prodId];
            await connection.ExecuteAsync(new CommandDefinition("""
                UPDATE public.ServiceCenterInventory
                SET ReservedQuantity = ReservedQuantity + @Delta,
                    UpdatedAt = NOW()
                WHERE Id = @Id;
                """, new { Delta = netDelta, inv.Id }, transaction: transaction, cancellationToken: ct));
        }

        // Apply TicketParts inserts/updates and reservation events
        foreach (var (existing, req) in plannedOps)
        {
            if (existing is null && req is not null)
            {
                var prod = products[req.ProductId];
                var total = PurchaseTaxCalculator.Round2(prod.UnitPrice * req.Quantity);
                var newId = await connection.QuerySingleAsync<Guid>(new CommandDefinition("""
                    INSERT INTO public.TicketParts (
                        TicketId, ServiceCenterId, ProductId, ProductName, UnitPrice, GstRate,
                        Quantity, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, LineStatus,
                        TotalPrice, Notes, CreatedByUserId, UpdatedByUserId, UpdatedAt
                    )
                    VALUES (
                        @TicketId, @ServiceCenterId, @ProductId, @ProductName, @UnitPrice, @GstRate,
                        @Quantity, @Quantity, 0, 0, 'Reserved',
                        @TotalPrice, @Notes, @ActorUserId, @ActorUserId, NOW()
                    )
                    RETURNING Id;
                    """,
                    new
                    {
                        TicketId = ticketId,
                        ServiceCenterId = serviceCenterId,
                        ProductId = prod.Id,
                        ProductName = prod.Name,
                        prod.UnitPrice,
                        prod.GstRate,
                        req.Quantity,
                        TotalPrice = total,
                        Notes = string.IsNullOrWhiteSpace(req.Notes) ? null : req.Notes.Trim(),
                        ActorUserId = actorUserId
                    }, transaction: transaction, cancellationToken: ct));

                await InsertReservationEventAsync(connection, transaction, newId, ticketId, serviceCenterId, prod.Id,
                    "Reserved", req.Quantity, req.Quantity, actorUserId, "Reserved on ticket save", ct);
            }
            else if (existing is not null && req is not null)
            {
                var newReserved = req.Quantity - existing.ConsumedQuantity;
                var delta = newReserved - existing.ReservedQuantity;
                if (delta == 0 && req.Notes == existing.Notes)
                    continue;

                var releasedAdd = delta < 0 ? Math.Abs(delta) : 0;
                var newStatus = ComputeLineStatus(newReserved, existing.ConsumedQuantity, existing.ReleasedQuantity + releasedAdd);
                var newTotal = PurchaseTaxCalculator.Round2(existing.UnitPrice * req.Quantity);

                await connection.ExecuteAsync(new CommandDefinition("""
                    UPDATE public.TicketParts
                    SET Quantity = @Quantity,
                        ReservedQuantity = @ReservedQuantity,
                        ReleasedQuantity = ReleasedQuantity + @ReleasedAdd,
                        LineStatus = @LineStatus,
                        TotalPrice = @TotalPrice,
                        Notes = @Notes,
                        UpdatedByUserId = @ActorUserId,
                        UpdatedAt = NOW()
                    WHERE Id = @Id;
                    """,
                    new
                    {
                        existing.Id,
                        req.Quantity,
                        ReservedQuantity = newReserved,
                        ReleasedAdd = releasedAdd,
                        LineStatus = newStatus,
                        TotalPrice = newTotal,
                        Notes = string.IsNullOrWhiteSpace(req.Notes) ? existing.Notes : req.Notes.Trim(),
                        ActorUserId = actorUserId
                    }, transaction: transaction, cancellationToken: ct));

                if (delta != 0)
                {
                    await InsertReservationEventAsync(connection, transaction, existing.Id, ticketId, serviceCenterId, existing.ProductId,
                        delta > 0 ? "AdjustedUp" : "ReleasedManual", delta, newReserved, actorUserId,
                        delta > 0 ? "Increased reservation on ticket save" : "Released unused reservation on ticket save", ct);
                }
            }
            else if (existing is not null && req is null && existing.ReservedQuantity > 0)
            {
                var releaseQty = existing.ReservedQuantity;
                await connection.ExecuteAsync(new CommandDefinition("""
                    UPDATE public.TicketParts
                    SET Quantity = ConsumedQuantity,
                        ReservedQuantity = 0,
                        ReleasedQuantity = ReleasedQuantity + @ReleaseQty,
                        LineStatus = CASE WHEN ConsumedQuantity > 0 THEN 'Used' ELSE 'Released' END,
                        TotalPrice = UnitPrice * ConsumedQuantity,
                        UpdatedByUserId = @ActorUserId,
                        UpdatedAt = NOW()
                    WHERE Id = @Id;
                    """, new { existing.Id, ReleaseQty = releaseQty, ActorUserId = actorUserId }, transaction: transaction, cancellationToken: ct));

                await InsertReservationEventAsync(connection, transaction, existing.Id, ticketId, serviceCenterId, existing.ProductId,
                    "ReleasedManual", -releaseQty, 0, actorUserId, "Removed unused line on ticket save", ct);
            }
        }

        // Flag reconciliation conflict if an already-issued invoice exists and ticket parts changed
        await FlagIssuedInvoiceConflictIfNeededAsync(connection, transaction, ticketId, ct);

        return await GetTicketPartsAsync(connection, ticketId, ct, transaction);
    }

    public async Task ReleaseAllUnusedOnTerminalAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid ticketId,
        string eventType,
        Guid actorUserId,
        string notes,
        CancellationToken ct)
    {
        const string linesSql = """
            SELECT Id, TicketId, ServiceCenterId, ProductId, ProductName, UnitPrice, GstRate,
                   Quantity, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, LineStatus, Notes
            FROM public.TicketParts
            WHERE TicketId = @TicketId AND ReservedQuantity > 0
            ORDER BY ProductId ASC, Id ASC
            FOR UPDATE;
            """;

        var lines = (await connection.QueryAsync<TicketPartDbRow>(
            new CommandDefinition(linesSql, new { TicketId = ticketId }, transaction: transaction, cancellationToken: ct)))
            .ToList();

        if (lines.Count == 0)
            return;

        foreach (var prodGroup in lines.GroupBy(l => (l.ServiceCenterId!.Value, l.ProductId)).OrderBy(g => g.Key.ProductId))
        {
            var totalRelease = prodGroup.Sum(l => l.ReservedQuantity);
            await connection.ExecuteAsync(new CommandDefinition("""
                SELECT Id FROM public.ServiceCenterInventory
                WHERE ServiceCenterId = @ServiceCenterId AND ProductId = @ProductId
                FOR UPDATE;
                """, new { ServiceCenterId = prodGroup.Key.Item1, prodGroup.Key.ProductId }, transaction: transaction, cancellationToken: ct));

            await connection.ExecuteAsync(new CommandDefinition("""
                UPDATE public.ServiceCenterInventory
                SET ReservedQuantity = GREATEST(0, ReservedQuantity - @ReleaseQty),
                    UpdatedAt = NOW()
                WHERE ServiceCenterId = @ServiceCenterId AND ProductId = @ProductId;
                """, new { ReleaseQty = totalRelease, ServiceCenterId = prodGroup.Key.Item1, prodGroup.Key.ProductId }, transaction: transaction, cancellationToken: ct));
        }

        foreach (var line in lines)
        {
            var releaseQty = line.ReservedQuantity;
            var newStatus = line.ConsumedQuantity > 0
                ? "Used"
                : (eventType == "ReleasedOnCancel" ? "Cancelled" : "Released");

            await connection.ExecuteAsync(new CommandDefinition("""
                UPDATE public.TicketParts
                SET ReservedQuantity = 0,
                    ReleasedQuantity = ReleasedQuantity + @ReleaseQty,
                    LineStatus = @LineStatus,
                    UpdatedByUserId = @ActorUserId,
                    UpdatedAt = NOW()
                WHERE Id = @Id;
                """, new { line.Id, ReleaseQty = releaseQty, LineStatus = newStatus, ActorUserId = actorUserId }, transaction: transaction, cancellationToken: ct));

            await InsertReservationEventAsync(connection, transaction, line.Id, ticketId, line.ServiceCenterId!.Value, line.ProductId,
                eventType, -releaseQty, 0, actorUserId, notes, ct);
        }

        await FlagIssuedInvoiceConflictIfNeededAsync(connection, transaction, ticketId, ct);
    }

    public async Task<TicketPartUsageEventDto> ConfirmPartUseAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid ticketId,
        Guid ticketPartId,
        int quantity,
        string idempotencyKey,
        Guid actorUserId,
        CancellationToken ct)
    {
        if (quantity <= 0)
            throw new ArgumentException("Confirmed quantity must be greater than zero.");
        if (string.IsNullOrWhiteSpace(idempotencyKey))
            throw new ArgumentException("IdempotencyKey is required.");

        var normalizedKey = idempotencyKey.Trim();
        var requestHash = ComputeSha256($"{ticketId}:{ticketPartId}:{quantity}");

        const string existingEventSql = """
            SELECT Id, TicketPartId, TicketId, ProductId, Quantity, InventoryTransactionId,
                   UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId,
                   ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
            FROM public.TicketPartUsageEvents
            WHERE TicketPartId = @TicketPartId AND IdempotencyKey = @Key
            FOR UPDATE;
            """;

        var replay = await connection.QuerySingleOrDefaultAsync<UsageEventDbRow>(
            new CommandDefinition(existingEventSql, new { TicketPartId = ticketPartId, Key = normalizedKey }, transaction: transaction, cancellationToken: ct));

        if (replay is not null)
        {
            if (!string.Equals(replay.RequestHash, requestHash, StringComparison.OrdinalIgnoreCase))
                throw new TicketPartConflictException("IdempotencyKey was already used with a different confirmation quantity.");

            return new TicketPartUsageEventDto(
                replay.Id, replay.TicketPartId, replay.TicketId, replay.ProductId, replay.Quantity,
                replay.InventoryTransactionId, replay.UnitCostSnapshot, replay.TotalCostSnapshot,
                replay.CostValuationStatus, replay.WipJournalEntryId, replay.ConfirmedByUserId,
                replay.ConfirmedAt, replay.IdempotencyKey, true);
        }

        const string lockLineSql = """
            SELECT Id, TicketId, ServiceCenterId, ProductId, ProductName, UnitPrice, GstRate,
                   Quantity, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, LineStatus, Notes
            FROM public.TicketParts
            WHERE Id = @Id AND TicketId = @TicketId
            FOR UPDATE;
            """;

        var line = await connection.QuerySingleOrDefaultAsync<TicketPartDbRow>(
            new CommandDefinition(lockLineSql, new { Id = ticketPartId, TicketId = ticketId }, transaction: transaction, cancellationToken: ct))
            ?? throw new KeyNotFoundException("Ticket part line not found.");

        if (line.ReservedQuantity < quantity)
        {
            throw new TicketPartConflictException(
                $"Cannot confirm {quantity} unit(s) of '{line.ProductName}'. Remaining reserved quantity: {line.ReservedQuantity}.");
        }

        var centerId = line.ServiceCenterId!.Value;

        // Lock ServiceCenterInventory before modifying ReservedQuantity & physical QuantityOnHand
        const string lockInvSql = """
            SELECT Id, ProductId, QuantityOnHand, ReservedQuantity
            FROM public.ServiceCenterInventory
            WHERE ServiceCenterId = @ServiceCenterId AND ProductId = @ProductId
            FOR UPDATE;
            """;
        var inv = await connection.QuerySingleOrDefaultAsync<InventoryLockRow>(
            new CommandDefinition(lockInvSql, new { ServiceCenterId = centerId, line.ProductId }, transaction: transaction, cancellationToken: ct))
            ?? throw new InsufficientStockException($"No inventory record found for '{line.ProductName}'.");

        if (inv.ReservedQuantity < quantity || inv.QuantityOnHand < quantity)
        {
            throw new InsufficientStockException(
                $"Insufficient reserved/physical stock for '{line.ProductName}'. Physical: {inv.QuantityOnHand}, Reserved: {inv.ReservedQuantity}, Requested: {quantity}.");
        }

        // Release the consumed portion from ReservedQuantity first so ReservedQuantity <= QuantityOnHand invariant holds
        await connection.ExecuteAsync(new CommandDefinition("""
            UPDATE public.ServiceCenterInventory
            SET ReservedQuantity = ReservedQuantity - @Qty,
                UpdatedAt = NOW()
            WHERE Id = @Id;
            """, new { Qty = quantity, inv.Id }, transaction: transaction, cancellationToken: ct));

        var refNo = $"USE-{ticketId.ToString("N")[..8].ToUpperInvariant()}";
        var consumeResult = await _inventoryValuation.ConsumeStockAsync(
            connection, transaction, centerId, line.ProductId, quantity, ticketId, ticketPartId, refNo, actorUserId, ct);

        const string txSql = """
            SELECT Id, UnitCost, TotalCost
            FROM public.InventoryTransactions
            WHERE ServiceCenterId = @CenterId AND ProductId = @ProductId AND TicketPartId = @TicketPartId
            ORDER BY CreatedAt DESC, Id DESC
            LIMIT 1;
            """;
        var txRow = await connection.QuerySingleAsync<(Guid Id, decimal? UnitCost, decimal? TotalCost)>(
            new CommandDefinition(txSql, new { CenterId = centerId, line.ProductId, TicketPartId = ticketPartId }, transaction: transaction, cancellationToken: ct));

        var valStatus = string.Equals(consumeResult.ValuationStatus, "Unknown", StringComparison.OrdinalIgnoreCase) || !txRow.TotalCost.HasValue
            ? "Unknown"
            : "Known";

        var usageEventId = Guid.NewGuid();
        Guid? wipJournalId = null;
        if (valStatus == "Known" && txRow.TotalCost.HasValue && txRow.TotalCost.Value > 0m)
        {
            var entryDate = DateOnly.FromDateTime(DateTime.UtcNow);
            wipJournalId = await _billingJournal.PostTicketPartUseWipAsync(
                connection, transaction, centerId, usageEventId, ticketId, entryDate, txRow.TotalCost.Value, actorUserId, ct);
        }

        var confirmedAt = DateTimeOffset.UtcNow;
        await connection.ExecuteAsync(new CommandDefinition("""
            INSERT INTO public.TicketPartUsageEvents (
                Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity,
                InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus,
                WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
            )
            VALUES (
                @Id, @TicketPartId, @TicketId, @ServiceCenterId, @ProductId, @Quantity,
                @InventoryTransactionId, @UnitCostSnapshot, @TotalCostSnapshot, @CostValuationStatus,
                @WipJournalEntryId, @ConfirmedByUserId, @ConfirmedAt, @IdempotencyKey, @RequestHash
            );
            """,
            new
            {
                Id = usageEventId,
                TicketPartId = ticketPartId,
                TicketId = ticketId,
                ServiceCenterId = centerId,
                line.ProductId,
                Quantity = quantity,
                InventoryTransactionId = txRow.Id,
                UnitCostSnapshot = txRow.UnitCost,
                TotalCostSnapshot = txRow.TotalCost,
                CostValuationStatus = valStatus,
                WipJournalEntryId = wipJournalId,
                ConfirmedByUserId = actorUserId,
                ConfirmedAt = confirmedAt,
                IdempotencyKey = normalizedKey,
                RequestHash = requestHash
            }, transaction: transaction, cancellationToken: ct));

        var newReserved = line.ReservedQuantity - quantity;
        var newConsumed = line.ConsumedQuantity + quantity;
        var newStatus = ComputeLineStatus(newReserved, newConsumed, line.ReleasedQuantity);

        await connection.ExecuteAsync(new CommandDefinition("""
            UPDATE public.TicketParts
            SET ReservedQuantity = @ReservedQuantity,
                ConsumedQuantity = @ConsumedQuantity,
                LineStatus = @LineStatus,
                InventoryTransactionId = COALESCE(InventoryTransactionId, @TxId),
                UpdatedByUserId = @ActorUserId,
                UpdatedAt = NOW()
            WHERE Id = @Id;
            """,
            new
            {
                line.Id,
                ReservedQuantity = newReserved,
                ConsumedQuantity = newConsumed,
                LineStatus = newStatus,
                TxId = txRow.Id,
                ActorUserId = actorUserId
            }, transaction: transaction, cancellationToken: ct));

        // Reconcile with any early-issued TicketConsumption invoice for this ticket
        await ReconcilePostIssueUsageAsync(
            connection, transaction, ticketId, ticketPartId, centerId, line.ProductId,
            usageEventId, quantity, txRow.UnitCost, txRow.TotalCost, valStatus, actorUserId, ct);

        return new TicketPartUsageEventDto(
            usageEventId, ticketPartId, ticketId, line.ProductId, quantity, txRow.Id,
            txRow.UnitCost, txRow.TotalCost, valStatus, wipJournalId, actorUserId,
            confirmedAt, normalizedKey, false);
    }

    public async Task<IReadOnlyList<TicketPartDto>> GetTicketPartsAsync(
        IDbConnection connection,
        Guid ticketId,
        CancellationToken ct,
        IDbTransaction? transaction = null)
    {
        const string sql = """
            SELECT
                tp.Id,
                tp.TicketId,
                tp.ServiceCenterId,
                tp.ProductId,
                tp.ProductName,
                tp.UnitPrice,
                tp.GstRate,
                tp.Quantity,
                tp.ReservedQuantity,
                tp.ConsumedQuantity,
                tp.ReleasedQuantity,
                tp.LineStatus,
                tp.Notes,
                COALESCE(sci.QuantityOnHand, 0) AS PhysicalStock,
                COALESCE(sci.ReservedQuantity, 0) AS TotalReservedStock,
                GREATEST(0, COALESCE(sci.QuantityOnHand, 0) - COALESCE(sci.ReservedQuantity, 0)) AS AvailableStock
            FROM public.TicketParts tp
            LEFT JOIN public.ServiceCenterInventory sci
                ON sci.ServiceCenterId = tp.ServiceCenterId AND sci.ProductId = tp.ProductId
            WHERE tp.TicketId = @TicketId
            ORDER BY tp.CreatedAt ASC, tp.Id ASC;
            """;

        var rows = await connection.QueryAsync<TicketPartDto>(
            new CommandDefinition(sql, new { TicketId = ticketId }, transaction: transaction, cancellationToken: ct));
        return rows.ToList();
    }

    private async Task ReconcilePostIssueUsageAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid ticketId,
        Guid ticketPartId,
        Guid serviceCenterId,
        Guid productId,
        Guid usageEventId,
        int quantity,
        decimal? unitCost,
        decimal? totalCost,
        string valStatus,
        Guid actorUserId,
        CancellationToken ct)
    {
        const string invSql = """
            SELECT Id, InvoiceNumber
            FROM public.Invoices
            WHERE TicketId = @TicketId
              AND StockHandlingMode = 'TicketConsumption'
              AND InvoiceStatus IN ('Issued', 'PartiallyPaid', 'Paid')
              AND InvoiceStatus <> 'Cancelled'
            FOR UPDATE;
            """;

        var inv = await connection.QuerySingleOrDefaultAsync<(Guid Id, string InvoiceNumber)>(
            new CommandDefinition(invSql, new { TicketId = ticketId }, transaction: transaction, cancellationToken: ct));

        if (inv.Id == Guid.Empty)
            return;

        const string itemSql = """
            SELECT ii.Id,
                   (ii.Quantity - COALESCE((SELECT SUM(l.MatchedQuantity) FROM public.InvoiceItemConsumptionLinks l WHERE l.InvoiceItemId = ii.Id), 0))::int AS PendingQty
            FROM public.InvoiceItems ii
            WHERE ii.InvoiceId = @InvoiceId
              AND ii.ItemType = 'Part'
              AND (ii.TicketPartId = @TicketPartId OR (ii.TicketPartId IS NULL AND ii.ProductId = @ProductId))
              AND ii.Quantity > COALESCE((SELECT SUM(l.MatchedQuantity) FROM public.InvoiceItemConsumptionLinks l WHERE l.InvoiceItemId = ii.Id), 0)
            ORDER BY ii.Id ASC
            LIMIT 1;
            """;

        var item = await connection.QuerySingleOrDefaultAsync<(Guid Id, int PendingQty)>(
            new CommandDefinition(itemSql, new { InvoiceId = inv.Id, TicketPartId = ticketPartId, ProductId = productId }, transaction: transaction, cancellationToken: ct));

        if (item.Id == Guid.Empty)
        {
            await connection.ExecuteAsync(new CommandDefinition("""
                UPDATE public.Invoices
                SET HasReconciliationConflict = TRUE,
                    ReconciliationConflictNote = COALESCE(ReconciliationConflictNote, '') || ' Additional usage confirmed after invoice issuance without matching pending quantity.'
                WHERE Id = @InvoiceId;
                """, new { InvoiceId = inv.Id }, transaction: transaction, cancellationToken: ct));
            return;
        }

        var matchedQty = Math.Min(quantity, item.PendingQty);
        decimal? matchedCost = unitCost.HasValue ? PurchaseTaxCalculator.Round2(unitCost.Value * matchedQty) : null;
        var linkId = Guid.NewGuid();
        Guid? cogsJournalId = null;

        if (valStatus == "Known" && matchedCost.HasValue && matchedCost.Value > 0m)
        {
            cogsJournalId = await _billingJournal.PostWipToCogsAsync(
                connection, transaction, serviceCenterId, linkId, inv.InvoiceNumber,
                DateOnly.FromDateTime(DateTime.UtcNow), matchedCost.Value, actorUserId, ct);
        }

        await connection.ExecuteAsync(new CommandDefinition("""
            INSERT INTO public.InvoiceItemConsumptionLinks (
                Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity,
                UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId
            )
            VALUES (
                @Id, @InvoiceId, @InvoiceItemId, @TicketPartUsageEventId, @MatchedQuantity,
                @UnitCostSnapshot, @MatchedCostAmount, @CostValuationStatus, @CogsJournalEntryId
            );
            """,
            new
            {
                Id = linkId,
                InvoiceId = inv.Id,
                InvoiceItemId = item.Id,
                TicketPartUsageEventId = usageEventId,
                MatchedQuantity = matchedQty,
                UnitCostSnapshot = unitCost,
                MatchedCostAmount = matchedCost,
                CostValuationStatus = valStatus,
                CogsJournalEntryId = cogsJournalId
            }, transaction: transaction, cancellationToken: ct));

        await connection.ExecuteAsync(new CommandDefinition("""
            UPDATE public.Invoices
            SET HasPendingPartConsumption = EXISTS (
                SELECT 1
                FROM public.InvoiceItems ii
                WHERE ii.InvoiceId = @InvoiceId
                  AND ii.ItemType = 'Part'
                  AND ii.Quantity > COALESCE((SELECT SUM(l.MatchedQuantity) FROM public.InvoiceItemConsumptionLinks l WHERE l.InvoiceItemId = ii.Id), 0)
            ),
            HasReconciliationConflict = CASE
                WHEN @UnmatchedQty > 0 THEN TRUE
                ELSE HasReconciliationConflict
            END,
            ReconciliationConflictNote = CASE
                WHEN @UnmatchedQty > 0 THEN COALESCE(ReconciliationConflictNote, '') || ' Confirmed quantity exceeded early-issued invoice quantity.'
                ELSE ReconciliationConflictNote
            END
            WHERE Id = @InvoiceId;
            """, new { InvoiceId = inv.Id, UnmatchedQty = quantity - matchedQty }, transaction: transaction, cancellationToken: ct));
    }

    private static async Task FlagIssuedInvoiceConflictIfNeededAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid ticketId,
        CancellationToken ct)
    {
        const string sql = """
            SELECT i.Id
            FROM public.Invoices i
            WHERE i.TicketId = @TicketId
              AND i.StockHandlingMode = 'TicketConsumption'
              AND i.InvoiceStatus IN ('Issued', 'PartiallyPaid', 'Paid')
              AND i.InvoiceStatus <> 'Cancelled';
            """;
        var issuedId = await connection.QuerySingleOrDefaultAsync<Guid?>(
            new CommandDefinition(sql, new { TicketId = ticketId }, transaction: transaction, cancellationToken: ct));

        if (!issuedId.HasValue) return;

        // Check if any issued part line still has PendingConsumptionQuantity > remaining ReservedQuantity
        const string mismatchSql = """
            SELECT EXISTS (
                SELECT 1
                FROM public.InvoiceItems ii
                LEFT JOIN public.TicketParts tp ON tp.Id = ii.TicketPartId
                WHERE ii.InvoiceId = @InvoiceId
                  AND ii.ItemType = 'Part'
                  AND (ii.Quantity - COALESCE((SELECT SUM(l.MatchedQuantity) FROM public.InvoiceItemConsumptionLinks l WHERE l.InvoiceItemId = ii.Id), 0)) > COALESCE(tp.ReservedQuantity, 0)
            );
            """;
        var hasMismatch = await connection.QuerySingleAsync<bool>(
            new CommandDefinition(mismatchSql, new { InvoiceId = issuedId.Value }, transaction: transaction, cancellationToken: ct));

        if (hasMismatch)
        {
            await connection.ExecuteAsync(new CommandDefinition("""
                UPDATE public.Invoices
                SET HasReconciliationConflict = TRUE,
                    ReconciliationConflictNote = COALESCE(ReconciliationConflictNote, '') || ' Reserved ticket parts were reduced/released after early invoice issuance.'
                WHERE Id = @InvoiceId;
                """, new { InvoiceId = issuedId.Value }, transaction: transaction, cancellationToken: ct));
        }
    }

    private static async Task InsertReservationEventAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid ticketPartId,
        Guid ticketId,
        Guid serviceCenterId,
        Guid productId,
        string eventType,
        int quantityDelta,
        int reservedAfter,
        Guid actorUserId,
        string? notes,
        CancellationToken ct)
    {
        await connection.ExecuteAsync(new CommandDefinition("""
            INSERT INTO public.TicketPartReservationEvents (
                TicketPartId, TicketId, ServiceCenterId, ProductId,
                EventType, QuantityDelta, ReservedAfter, ActorUserId, Notes
            )
            VALUES (
                @TicketPartId, @TicketId, @ServiceCenterId, @ProductId,
                @EventType, @QuantityDelta, @ReservedAfter, @ActorUserId, @Notes
            );
            """,
            new
            {
                TicketPartId = ticketPartId,
                TicketId = ticketId,
                ServiceCenterId = serviceCenterId,
                ProductId = productId,
                EventType = eventType,
                QuantityDelta = quantityDelta,
                ReservedAfter = reservedAfter,
                ActorUserId = actorUserId,
                Notes = notes
            }, transaction: transaction, cancellationToken: ct));
    }

    private static string ComputeLineStatus(int reserved, int consumed, int released)
    {
        if (reserved > 0 && consumed > 0) return "PartiallyUsed";
        if (reserved > 0) return "Reserved";
        if (consumed > 0) return "Used";
        if (released > 0) return "Released";
        return "Planned";
    }

    private static string ComputeSha256(string input)
    {
        var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(input));
        return Convert.ToHexStringLower(bytes);
    }

    private sealed class TicketPartDbRow
    {
        public Guid Id { get; set; }
        public Guid TicketId { get; set; }
        public Guid? ServiceCenterId { get; set; }
        public Guid ProductId { get; set; }
        public string ProductName { get; set; } = string.Empty;
        public decimal UnitPrice { get; set; }
        public decimal GstRate { get; set; }
        public int Quantity { get; set; }
        public int ReservedQuantity { get; set; }
        public int ConsumedQuantity { get; set; }
        public int ReleasedQuantity { get; set; }
        public string LineStatus { get; set; } = "Planned";
        public string? Notes { get; set; }
    }

    private sealed class ProductLookup
    {
        public Guid Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public decimal UnitPrice { get; set; }
        public decimal GstRate { get; set; }
        public bool IsActive { get; set; }
    }

    private sealed class InventoryLockRow
    {
        public Guid Id { get; set; }
        public Guid ProductId { get; set; }
        public int QuantityOnHand { get; set; }
        public int ReservedQuantity { get; set; }
    }

    private sealed class UsageEventDbRow
    {
        public Guid Id { get; set; }
        public Guid TicketPartId { get; set; }
        public Guid TicketId { get; set; }
        public Guid ProductId { get; set; }
        public int Quantity { get; set; }
        public Guid InventoryTransactionId { get; set; }
        public decimal? UnitCostSnapshot { get; set; }
        public decimal? TotalCostSnapshot { get; set; }
        public string CostValuationStatus { get; set; } = "Unknown";
        public Guid? WipJournalEntryId { get; set; }
        public Guid ConfirmedByUserId { get; set; }
        public DateTimeOffset ConfirmedAt { get; set; }
        public string IdempotencyKey { get; set; } = string.Empty;
        public string RequestHash { get; set; } = string.Empty;
    }
}
