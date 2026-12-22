using System.Text.Json;
using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using CycleMaintenance.Services.Billing;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Billing.IssueInvoice;

public class IssueInvoiceEndpoint : Endpoint<IssueInvoiceEndpoint.Request, IssueInvoiceEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly IInventoryValuationService _inventoryValuation;
    private readonly IBillingJournalService _billingJournal;
    private readonly IBillingPostingHook _hook;

    public IssueInvoiceEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser,
        IInventoryValuationService inventoryValuation,
        IBillingJournalService billingJournal,
        IBillingPostingHook hook)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
        _inventoryValuation = inventoryValuation;
        _billingJournal = billingJournal;
        _hook = hook;
    }

    public override void Configure()
    {
        Post("/api/invoices/{id}/issue");
        Roles("Admin", "Manager", "Technician");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid invoice ID.", "id", ErrorCodes.InvalidInputFormat, "Invalid ID.", ct);
            return;
        }

        var idempotencyKey = string.IsNullOrWhiteSpace(req.IdempotencyKey) ? null : req.IdempotencyKey.Trim();

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionAsync(ct);

        const string lockSql = """
            SELECT i.Id, i.TicketId, i.ServiceCenterId, i.InvoiceNumber, i.InvoiceStatus, i.PaymentStatus,
                   i.GrandTotal, i.AdvanceAppliedAmount, i.PaidAmount, i.DueAmount, i.HasUnknownCost,
                   i.IssuedAt, i.JournalEntryId, i.IdempotencyKey, i.StockHandlingMode,
                   i.DiscountAmount, i.DiscountApprovedByUserId, i.DiscountApprovedSnapshotHash, t.AssigneeId
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE i.Id = @Id
            FOR UPDATE OF i;
            """;

        var inv = await connection.QuerySingleOrDefaultAsync<InvoiceRow>(
            new CommandDefinition(lockSql, new { Id = id }, transaction: transaction, cancellationToken: ct));

        if (inv is null)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Invoice not found.", ct: ct);
            return;
        }

        if (!await WorkshopScopeHelper.CanAccessTicketForBillingAsync(connection, transaction, _currentUser, inv.ServiceCenterId, inv.AssigneeId, ct))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "You do not have permission to issue this invoice.", ct: ct);
            return;
        }

        if (!_currentUser.IsAdmin && !_currentUser.IsManager)
        {
            var discountOk = await BillingAuthorizationHelper.VerifyDiscountApprovalForTechnicianIssueAsync(
                connection, transaction, inv.Id, inv.DiscountAmount, inv.DiscountApprovedByUserId, inv.DiscountApprovedSnapshotHash, ct);
            if (!discountOk)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Discounted invoice requires valid Admin or Manager approval of the exact snapshot.", ct: ct);
                return;
            }
        }

        if (!string.Equals(inv.InvoiceStatus, "Draft", StringComparison.OrdinalIgnoreCase))
        {
            if (idempotencyKey is not null && string.Equals(inv.IdempotencyKey, idempotencyKey, StringComparison.Ordinal))
            {
                await transaction.CommitAsync(ct);
                await Send.OkAsync(new Response
                {
                    InvoiceId = inv.Id,
                    InvoiceNumber = inv.InvoiceNumber,
                    InvoiceStatus = inv.InvoiceStatus,
                    PaymentStatus = inv.PaymentStatus,
                    GrandTotal = inv.GrandTotal,
                    AdvanceAppliedAmount = inv.AdvanceAppliedAmount,
                    PaidAmount = inv.PaidAmount,
                    DueAmount = inv.DueAmount,
                    HasUnknownCost = inv.HasUnknownCost,
                    IssuedAt = inv.IssuedAt ?? DateTimeOffset.UtcNow,
                    IdempotentReplay = true
                }, ct);
                return;
            }

            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, "Invoice has already been issued or cancelled.", ct: ct);
            return;
        }

        // Lock ticket and verify not Cancelled
        const string ticketSql = """
            SELECT t.Id, t.TicketNumber, s.Name AS StatusName
            FROM public.Tickets t
            INNER JOIN public.Statuses s ON s.Id = t.StatusId
            WHERE t.Id = @TicketId AND t.DeletedAt IS NULL
            FOR UPDATE OF t;
            """;
        var ticket = await connection.QuerySingleOrDefaultAsync<(Guid Id, string? TicketNumber, string StatusName)>(
            new CommandDefinition(ticketSql, new { inv.TicketId }, transaction: transaction, cancellationToken: ct));

        if (ticket.Id == Guid.Empty || string.Equals(ticket.StatusName, "Cancelled", StringComparison.OrdinalIgnoreCase))
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Associated ticket is missing or cancelled.", ct: ct);
            return;
        }

        // Generate atomic sequential invoice number from existing ServiceCenterInvoiceSequences
        var officialNumber = await connection.QuerySingleAsync<string>(
            new CommandDefinition("SELECT public.generate_service_center_invoice_number(@CenterId);", new { CenterId = inv.ServiceCenterId }, transaction: transaction, cancellationToken: ct));

        // Load invoice items ordered deterministically for lock ordering
        const string itemsSql = """
            SELECT Id, ItemType, Quantity, TaxableValue, CgstAmount, SgstAmount, IgstAmount,
                   ProductId, TicketPartId, InventoryTransactionId
            FROM public.InvoiceItems
            WHERE InvoiceId = @InvoiceId
            ORDER BY ProductId ASC NULLS LAST, Id ASC;
            """;
        var items = (await connection.QueryAsync<InvoiceItemRow>(
            new CommandDefinition(itemsSql, new { InvoiceId = inv.Id }, transaction: transaction, cancellationToken: ct))).ToList();

        if (items.Count == 0)
        {
            await transaction.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Cannot issue an invoice with no line items.", ct: ct);
            return;
        }

        decimal serviceRevenue = 0m;
        decimal partsRevenue = 0m;
        decimal totalTax = 0m;
        decimal knownCogs = 0m;
        bool hasUnknownCost = false;
        int totalPendingQty = 0;
        var isTicketConsumption = string.Equals(inv.StockHandlingMode, "TicketConsumption", StringComparison.OrdinalIgnoreCase);
        var pendingLinks = new List<(Guid InvoiceItemId, Guid UsageEventId, int MatchedQty, decimal? UnitCost, decimal? MatchedCost, string ValStatus)>();

        foreach (var item in items)
        {
            var lineTax = item.CgstAmount + item.SgstAmount + item.IgstAmount;
            totalTax += lineTax;

            if (string.Equals(item.ItemType, "Part", StringComparison.OrdinalIgnoreCase))
            {
                partsRevenue += item.TaxableValue;

                if (isTicketConsumption)
                {
                    if (!item.TicketPartId.HasValue)
                    {
                        await transaction.RollbackAsync(ct);
                        await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "TicketConsumption invoice part item must reference TicketPartId.", "items", ErrorCodes.ValidationError, "Missing TicketPartId.", ct);
                        return;
                    }

                    var tp = await connection.QuerySingleOrDefaultAsync<(int ReservedQuantity, int ConsumedQuantity)>(new CommandDefinition("""
                        SELECT ReservedQuantity, ConsumedQuantity
                        FROM public.TicketParts
                        WHERE Id = @TicketPartId AND TicketId = @TicketId
                        FOR UPDATE;
                        """, new { item.TicketPartId, inv.TicketId }, transaction: transaction, cancellationToken: ct));

                    if (item.Quantity > tp.ReservedQuantity + tp.ConsumedQuantity)
                    {
                        await transaction.RollbackAsync(ct);
                        await this.SendErrorAsync(
                            StatusCodes.Status409Conflict,
                            ErrorCodes.Conflict,
                            $"Invoice part quantity ({item.Quantity}) exceeds authoritative ticket reserved + consumed quantity ({tp.ReservedQuantity + tp.ConsumedQuantity}).",
                            "items",
                            ErrorCodes.Conflict,
                            "Ticket part quantity mismatch.",
                            ct);
                        return;
                    }

                    // Match any already-confirmed usage events not yet linked to an invoice item
                    var unlinkedEvents = (await connection.QueryAsync<(Guid Id, int Quantity, decimal? UnitCostSnapshot, decimal? TotalCostSnapshot, string CostValuationStatus)>(new CommandDefinition("""
                        SELECT e.Id, e.Quantity, e.UnitCostSnapshot, e.TotalCostSnapshot, e.CostValuationStatus
                        FROM public.TicketPartUsageEvents e
                        WHERE e.TicketPartId = @TicketPartId
                          AND NOT EXISTS (SELECT 1 FROM public.InvoiceItemConsumptionLinks l WHERE l.TicketPartUsageEventId = e.Id)
                        ORDER BY e.ConfirmedAt ASC, e.Id ASC
                        FOR UPDATE OF e;
                        """, new { item.TicketPartId }, transaction: transaction, cancellationToken: ct))).ToList();

                    int remainingToMatch = item.Quantity;
                    int matchedQty = 0;
                    decimal lineKnownCost = 0m;
                    bool lineUnknown = false;

                    foreach (var ev in unlinkedEvents)
                    {
                        if (remainingToMatch <= 0) break;
                        if (ev.Quantity > remainingToMatch) continue;

                        remainingToMatch -= ev.Quantity;
                        matchedQty += ev.Quantity;
                        if (string.Equals(ev.CostValuationStatus, "Unknown", StringComparison.OrdinalIgnoreCase) || !ev.TotalCostSnapshot.HasValue)
                        {
                            lineUnknown = true;
                            hasUnknownCost = true;
                        }
                        else
                        {
                            lineKnownCost += ev.TotalCostSnapshot.Value;
                            knownCogs += ev.TotalCostSnapshot.Value;
                        }

                        pendingLinks.Add((item.Id, ev.Id, ev.Quantity, ev.UnitCostSnapshot, ev.TotalCostSnapshot, ev.CostValuationStatus));
                    }

                    var pendingQty = item.Quantity - matchedQty;
                    totalPendingQty += pendingQty;

                    decimal? avgUnit = matchedQty > 0 && !lineUnknown ? PurchaseTaxCalculator.Round4(lineKnownCost / matchedQty) : null;
                    decimal? totalSnap = pendingQty == 0 && !lineUnknown && matchedQty > 0 ? lineKnownCost : null;
                    string? valStatus = pendingQty > 0 ? null : (lineUnknown ? "Unknown" : "Known");

                    await connection.ExecuteAsync(new CommandDefinition("""
                        UPDATE public.InvoiceItems
                        SET PendingConsumptionQuantity = @PendingQty,
                            UnitCostSnapshot = @UnitCost,
                            TotalCostSnapshot = @TotalCost,
                            CostValuationStatus = @Status
                        WHERE Id = @Id;
                        """,
                        new { item.Id, PendingQty = pendingQty, UnitCost = avgUnit, TotalCost = totalSnap, Status = valStatus },
                        transaction: transaction, cancellationToken: ct));
                }
                else if (item.ProductId.HasValue)
                {
                    if (item.InventoryTransactionId.HasValue)
                    {
                        // Reuse existing stock movement without double-deduction
                        const string txCostSql = """
                            SELECT UnitCost, TotalCost
                            FROM public.InventoryTransactions
                            WHERE Id = @TxId;
                            """;
                        var existingTx = await connection.QuerySingleOrDefaultAsync<(decimal? UnitCost, decimal? TotalCost)>(
                            new CommandDefinition(txCostSql, new { TxId = item.InventoryTransactionId.Value }, transaction: transaction, cancellationToken: ct));

                        var status = existingTx.TotalCost.HasValue ? "Known" : "Unknown";
                        if (status == "Unknown") hasUnknownCost = true;
                        else knownCogs += existingTx.TotalCost!.Value;

                        await connection.ExecuteAsync(new CommandDefinition("""
                            UPDATE public.InvoiceItems
                            SET UnitCostSnapshot = @UnitCost,
                                TotalCostSnapshot = @TotalCost,
                                CostValuationStatus = @Status
                            WHERE Id = @Id;
                            """,
                            new { item.Id, existingTx.UnitCost, existingTx.TotalCost, Status = status },
                            transaction: transaction, cancellationToken: ct));
                    }
                    else
                    {
                        try
                        {
                            var consumed = await _inventoryValuation.ConsumeStockAsync(
                                connection,
                                transaction,
                                inv.ServiceCenterId,
                                item.ProductId.Value,
                                item.Quantity,
                                inv.TicketId,
                                item.TicketPartId,
                                officialNumber,
                                _currentUser.UserId,
                                ct);

                            const string latestTxSql = """
                                SELECT Id, UnitCost, TotalCost
                                FROM public.InventoryTransactions
                                WHERE ServiceCenterId = @CenterId AND ProductId = @ProductId AND ReferenceNumber = @Ref
                                ORDER BY CreatedAt DESC, Id DESC
                                LIMIT 1;
                                """;
                            var txRow = await connection.QuerySingleAsync<(Guid Id, decimal? UnitCost, decimal? TotalCost)>(
                                new CommandDefinition(latestTxSql, new { CenterId = inv.ServiceCenterId, ProductId = item.ProductId.Value, Ref = officialNumber }, transaction: transaction, cancellationToken: ct));

                            var valStatus = string.Equals(consumed.ValuationStatus, "Unknown", StringComparison.OrdinalIgnoreCase) || !txRow.TotalCost.HasValue
                                ? "Unknown"
                                : "Known";

                            if (valStatus == "Unknown") hasUnknownCost = true;
                            else knownCogs += txRow.TotalCost!.Value;

                            await connection.ExecuteAsync(new CommandDefinition("""
                                UPDATE public.InvoiceItems
                                SET InventoryTransactionId = @TxId,
                                    UnitCostSnapshot = @UnitCost,
                                    TotalCostSnapshot = @TotalCost,
                                    CostValuationStatus = @Status
                                WHERE Id = @Id;
                                """,
                                new { item.Id, TxId = txRow.Id, txRow.UnitCost, txRow.TotalCost, Status = valStatus },
                                transaction: transaction, cancellationToken: ct));
                        }
                        catch (InsufficientStockException ex)
                        {
                            await transaction.RollbackAsync(ct);
                            await this.SendErrorAsync(StatusCodes.Status409Conflict, ErrorCodes.Conflict, ex.Message, "items", ErrorCodes.Conflict, "Insufficient stock.", ct);
                            return;
                        }
                    }
                }
            }
            else
            {
                serviceRevenue += item.TaxableValue;
            }
        }

        // Apply available advances recorded against this ticket
        const string advancesSql = """
            SELECT Id, PaymentMethod, Amount, AppliedAmount, PaymentReference
            FROM public.TicketAdvances
            WHERE TicketId = @TicketId AND AppliedAmount < Amount
            ORDER BY ReceivedAt ASC, Id ASC
            FOR UPDATE;
            """;
        var advances = (await connection.QueryAsync<AdvanceRow>(
            new CommandDefinition(advancesSql, new { inv.TicketId }, transaction: transaction, cancellationToken: ct))).ToList();

        decimal remainingToCover = inv.GrandTotal;
        decimal totalAdvanceApplied = 0m;
        var appliedAdvancesList = new List<(Guid AdvanceId, string Method, decimal Applied, string? Ref)>();

        foreach (var adv in advances)
        {
            if (remainingToCover <= 0m) break;
            var available = adv.Amount - adv.AppliedAmount;
            var take = Math.Min(available, remainingToCover);
            if (take > 0m)
            {
                await connection.ExecuteAsync(new CommandDefinition(
                    "UPDATE public.TicketAdvances SET AppliedAmount = AppliedAmount + @Take WHERE Id = @Id;",
                    new { Take = take, adv.Id }, transaction: transaction, cancellationToken: ct));

                totalAdvanceApplied += take;
                remainingToCover -= take;
                appliedAdvancesList.Add((adv.Id, adv.PaymentMethod, take, adv.PaymentReference));
            }
        }

        var todayIst = DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.UtcNow, "Asia/Kolkata"));

        // Post Issue Journal
        var issueJournalId = await _billingJournal.PostInvoiceIssueAsync(
            connection, transaction, inv.ServiceCenterId, inv.Id, officialNumber,
            todayIst, serviceRevenue, partsRevenue, totalTax, inv.GrandTotal, _currentUser.UserId, ct);

        Guid? cogsJournalId = null;
        if (knownCogs > 0m)
        {
            cogsJournalId = isTicketConsumption
                ? await _billingJournal.PostWipToCogsAsync(
                    connection, transaction, inv.ServiceCenterId, inv.Id, officialNumber,
                    todayIst, knownCogs, _currentUser.UserId, ct)
                : await _billingJournal.PostCogsAsync(
                    connection, transaction, inv.ServiceCenterId, inv.Id, officialNumber,
                    todayIst, knownCogs, _currentUser.UserId, ct);
        }

        foreach (var link in pendingLinks)
        {
            await connection.ExecuteAsync(new CommandDefinition("""
                INSERT INTO public.InvoiceItemConsumptionLinks (
                    InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity,
                    UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId
                )
                VALUES (
                    @InvoiceId, @InvoiceItemId, @UsageEventId, @MatchedQty,
                    @UnitCost, @MatchedCost, @ValStatus, @CogsJournalId
                );
                """,
                new
                {
                    InvoiceId = inv.Id,
                    link.InvoiceItemId,
                    link.UsageEventId,
                    link.MatchedQty,
                    link.UnitCost,
                    link.MatchedCost,
                    link.ValStatus,
                    CogsJournalId = cogsJournalId
                }, transaction: transaction, cancellationToken: ct));
        }

        Guid? allocJournalId = null;
        if (totalAdvanceApplied > 0m)
        {
            allocJournalId = await _billingJournal.PostAdvanceAllocationAsync(
                connection, transaction, inv.ServiceCenterId, inv.Id, officialNumber,
                todayIst, totalAdvanceApplied, _currentUser.UserId, ct);
        }

        _hook.BeforeInvoiceIssueCommit(inv.Id);

        // Transition Draft -> Issued (trigger sets IsLocked = TRUE, IssuedAt = NOW())
        const string issueSql = """
            UPDATE public.Invoices
            SET InvoiceNumber = @OfficialNumber,
                InvoiceStatus = 'Issued',
                AdvanceAppliedAmount = @AdvanceApplied,
                JournalEntryId = @JournalEntryId,
                CogsJournalEntryId = @CogsJournalEntryId,
                HasUnknownCost = @HasUnknownCost,
                HasPendingPartConsumption = @HasPendingPartConsumption,
                IdempotencyKey = COALESCE(@IdempotencyKey, IdempotencyKey),
                UpdatedBy = @ActorId
            WHERE Id = @Id;
            """;

        await connection.ExecuteAsync(new CommandDefinition(
            issueSql,
            new
            {
                inv.Id,
                OfficialNumber = officialNumber,
                AdvanceApplied = totalAdvanceApplied,
                JournalEntryId = issueJournalId,
                CogsJournalEntryId = cogsJournalId,
                HasUnknownCost = hasUnknownCost,
                HasPendingPartConsumption = totalPendingQty > 0,
                IdempotencyKey = idempotencyKey,
                ActorId = _currentUser.UserId
            },
            transaction: transaction, cancellationToken: ct));

        // Record Payment rows for applied advances and recalculate financials
        foreach (var applied in appliedAdvancesList)
        {
            await connection.ExecuteAsync(new CommandDefinition("""
                INSERT INTO public.Payments (
                    InvoiceId, ServiceCenterId, PaymentMethod, TransactionReference,
                    Amount, PaymentStatus, PaidAt, RecordedByUserId, Notes, JournalEntryId
                )
                VALUES (
                    @InvoiceId, @CenterId, @Method, @Ref,
                    @Amount, 'Completed', NOW(), @ActorId, @Notes, @JournalId
                );
                """,
                new
                {
                    InvoiceId = inv.Id,
                    CenterId = inv.ServiceCenterId,
                    Method = applied.Method,
                    Ref = applied.Ref,
                    Amount = applied.Applied,
                    ActorId = _currentUser.UserId,
                    Notes = $"Advance applied ({applied.AdvanceId})",
                    JournalId = allocJournalId
                },
                transaction: transaction, cancellationToken: ct));
        }

        if (appliedAdvancesList.Count > 0)
        {
            await connection.ExecuteAsync(new CommandDefinition(
                "SELECT public.recalculate_invoice_financials(@InvoiceId);",
                new { InvoiceId = inv.Id }, transaction: transaction, cancellationToken: ct));
        }

        const string finalStateSql = """
            SELECT InvoiceStatus, PaymentStatus, PaidAmount, DueAmount, IssuedAt
            FROM public.Invoices
            WHERE Id = @Id;
            """;
        var finalState = await connection.QuerySingleAsync<(string InvoiceStatus, string PaymentStatus, decimal PaidAmount, decimal DueAmount, DateTimeOffset IssuedAt)>(
            new CommandDefinition(finalStateSql, new { inv.Id }, transaction: transaction, cancellationToken: ct));

        await connection.ExecuteAsync(new CommandDefinition("""
            INSERT INTO public.AuditLogs (TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues)
            VALUES ('Invoices', @RecordId, 'STATUS_CHANGE', @ActorId, @OldValues::jsonb, @NewValues::jsonb);
            """,
            new
            {
                RecordId = inv.Id,
                ActorId = _currentUser.UserId,
                OldValues = JsonSerializer.Serialize(new { InvoiceStatus = "Draft" }),
                NewValues = JsonSerializer.Serialize(new
                {
                    OfficialNumber = officialNumber,
                    finalState.InvoiceStatus,
                    inv.GrandTotal,
                    AdvanceApplied = totalAdvanceApplied,
                    HasUnknownCost = hasUnknownCost
                })
            },
            transaction: transaction, cancellationToken: ct));

        await transaction.CommitAsync(ct);

        await Send.OkAsync(new Response
        {
            InvoiceId = inv.Id,
            InvoiceNumber = officialNumber,
            InvoiceStatus = finalState.InvoiceStatus,
            PaymentStatus = finalState.PaymentStatus,
            GrandTotal = inv.GrandTotal,
            AdvanceAppliedAmount = totalAdvanceApplied,
            PaidAmount = finalState.PaidAmount,
            DueAmount = finalState.DueAmount,
            HasUnknownCost = hasUnknownCost,
            IssuedAt = finalState.IssuedAt,
            IdempotentReplay = false
        }, ct);
    }

    public class Request
    {
        public string? IdempotencyKey { get; set; }
    }

    public new class Response
    {
        public Guid InvoiceId { get; set; }
        public string InvoiceNumber { get; set; } = string.Empty;
        public string InvoiceStatus { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
        public decimal GrandTotal { get; set; }
        public decimal AdvanceAppliedAmount { get; set; }
        public decimal PaidAmount { get; set; }
        public decimal DueAmount { get; set; }
        public bool HasUnknownCost { get; set; }
        public DateTimeOffset IssuedAt { get; set; }
        public bool IdempotentReplay { get; set; }
    }

    private sealed class InvoiceRow
    {
        public Guid Id { get; set; }
        public Guid TicketId { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string InvoiceNumber { get; set; } = string.Empty;
        public string InvoiceStatus { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
        public decimal GrandTotal { get; set; }
        public decimal AdvanceAppliedAmount { get; set; }
        public decimal PaidAmount { get; set; }
        public decimal DueAmount { get; set; }
        public bool HasUnknownCost { get; set; }
        public DateTimeOffset? IssuedAt { get; set; }
        public string? IdempotencyKey { get; set; }
        public string StockHandlingMode { get; set; } = "LegacyInvoiceDeduction";
        public decimal DiscountAmount { get; set; }
        public Guid? DiscountApprovedByUserId { get; set; }
        public string? DiscountApprovedSnapshotHash { get; set; }
        public Guid? AssigneeId { get; set; }
    }

    private sealed class InvoiceItemRow
    {
        public Guid Id { get; set; }
        public string ItemType { get; set; } = string.Empty;
        public int Quantity { get; set; }
        public decimal TaxableValue { get; set; }
        public decimal CgstAmount { get; set; }
        public decimal SgstAmount { get; set; }
        public decimal IgstAmount { get; set; }
        public Guid? ProductId { get; set; }
        public Guid? TicketPartId { get; set; }
        public Guid? InventoryTransactionId { get; set; }
    }

    private sealed class AdvanceRow
    {
        public Guid Id { get; set; }
        public string PaymentMethod { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public decimal AppliedAmount { get; set; }
        public string? PaymentReference { get; set; }
    }
}
