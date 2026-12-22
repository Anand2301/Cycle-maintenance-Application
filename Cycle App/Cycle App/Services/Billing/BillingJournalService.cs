using System.Data;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;

namespace CycleMaintenance.Services.Billing;

public interface IBillingPostingHook
{
    void BeforeInvoiceIssueCommit(Guid invoiceId);
}

public sealed class NoOpBillingPostingHook : IBillingPostingHook
{
    public void BeforeInvoiceIssueCommit(Guid invoiceId) { }
}

public interface IBillingJournalService
{
    Task<Guid> PostTicketAdvanceAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid advanceId,
        Guid ticketId,
        DateOnly entryDate,
        string paymentMethod,
        decimal amount,
        Guid actorUserId,
        CancellationToken ct);

    Task<Guid> PostInvoiceIssueAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid invoiceId,
        string invoiceNumber,
        DateOnly entryDate,
        decimal serviceRevenue,
        decimal partsRevenue,
        decimal outputTax,
        decimal grandTotal,
        Guid actorUserId,
        CancellationToken ct);

    Task<Guid> PostAdvanceAllocationAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid invoiceId,
        string invoiceNumber,
        DateOnly entryDate,
        decimal appliedAmount,
        Guid actorUserId,
        CancellationToken ct);

    Task<Guid> PostCogsAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid invoiceId,
        string invoiceNumber,
        DateOnly entryDate,
        decimal cogsAmount,
        Guid actorUserId,
        CancellationToken ct);

    Task<Guid> PostInvoicePaymentAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid paymentId,
        string invoiceNumber,
        DateOnly entryDate,
        string paymentMethod,
        decimal amount,
        Guid actorUserId,
        CancellationToken ct);

    Task<Guid> PostTicketPartUseWipAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid usageEventId,
        Guid ticketId,
        DateOnly entryDate,
        decimal costAmount,
        Guid actorUserId,
        CancellationToken ct);

    Task<Guid> PostWipToCogsAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid sourceId,
        string referenceCode,
        DateOnly entryDate,
        decimal cogsAmount,
        Guid actorUserId,
        CancellationToken ct);
}

public sealed class BillingJournalService : IBillingJournalService
{
    public const string CashCode = "1100";
    public const string UpiClearingCode = "1110";
    public const string ReceivableCode = "1150";
    public const string InventoryAssetCode = "1200";
    public const string WipClearingCode = "1250";
    public const string AdvanceLiabilityCode = "2200";
    public const string OutputTaxCode = "2300";
    public const string ServiceRevenueCode = "4100";
    public const string PartsRevenueCode = "4200";
    public const string CogsCode = "5100";

    public Task<Guid> PostTicketAdvanceAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid advanceId,
        Guid ticketId,
        DateOnly entryDate,
        string paymentMethod,
        decimal amount,
        Guid actorUserId,
        CancellationToken ct)
    {
        var debitCode = string.Equals(paymentMethod, "UPI", StringComparison.OrdinalIgnoreCase) ? UpiClearingCode : CashCode;
        var lines = new List<(string Code, decimal Debit, decimal Credit, string Desc)>
        {
            (debitCode, amount, 0m, $"Ticket advance ({paymentMethod}) for ticket {ticketId}"),
            (AdvanceLiabilityCode, 0m, amount, $"Customer advance liability for ticket {ticketId}")
        };
        return InsertBalancedJournalAsync(
            connection, transaction, serviceCenterId,
            $"JE-ADV-{advanceId.ToString("N")[..8].ToUpperInvariant()}",
            entryDate, "TicketAdvance", advanceId,
            $"Advance receipt for ticket {ticketId}",
            lines, actorUserId, ct);
    }

    public Task<Guid> PostInvoiceIssueAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid invoiceId,
        string invoiceNumber,
        DateOnly entryDate,
        decimal serviceRevenue,
        decimal partsRevenue,
        decimal outputTax,
        decimal grandTotal,
        Guid actorUserId,
        CancellationToken ct)
    {
        var lines = new List<(string Code, decimal Debit, decimal Credit, string Desc)>
        {
            (ReceivableCode, grandTotal, 0m, $"Customer receivable for {invoiceNumber}")
        };
        if (serviceRevenue > 0m)
            lines.Add((ServiceRevenueCode, 0m, serviceRevenue, $"Service revenue {invoiceNumber}"));
        if (partsRevenue > 0m)
            lines.Add((PartsRevenueCode, 0m, partsRevenue, $"Parts revenue {invoiceNumber}"));
        if (outputTax > 0m)
            lines.Add((OutputTaxCode, 0m, outputTax, $"Provisional output tax {invoiceNumber}"));

        return InsertBalancedJournalAsync(
            connection, transaction, serviceCenterId,
            $"JE-INV-{invoiceNumber}",
            entryDate, "InvoiceIssue", invoiceId,
            $"Invoice issued {invoiceNumber}",
            lines, actorUserId, ct);
    }

    public Task<Guid> PostAdvanceAllocationAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid invoiceId,
        string invoiceNumber,
        DateOnly entryDate,
        decimal appliedAmount,
        Guid actorUserId,
        CancellationToken ct)
    {
        var lines = new List<(string Code, decimal Debit, decimal Credit, string Desc)>
        {
            (AdvanceLiabilityCode, appliedAmount, 0m, $"Apply customer advance to {invoiceNumber}"),
            (ReceivableCode, 0m, appliedAmount, $"Settle receivable from advance {invoiceNumber}")
        };
        return InsertBalancedJournalAsync(
            connection, transaction, serviceCenterId,
            $"JE-AAL-{invoiceNumber}",
            entryDate, "InvoiceAdvanceAlloc", invoiceId,
            $"Advance allocation for {invoiceNumber}",
            lines, actorUserId, ct);
    }

    public Task<Guid> PostCogsAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid invoiceId,
        string invoiceNumber,
        DateOnly entryDate,
        decimal cogsAmount,
        Guid actorUserId,
        CancellationToken ct)
    {
        var lines = new List<(string Code, decimal Debit, decimal Credit, string Desc)>
        {
            (CogsCode, cogsAmount, 0m, $"Workshop COGS for {invoiceNumber}"),
            (InventoryAssetCode, 0m, cogsAmount, $"Inventory consumed for {invoiceNumber}")
        };
        return InsertBalancedJournalAsync(
            connection, transaction, serviceCenterId,
            $"JE-COG-{invoiceNumber}",
            entryDate, "InvoiceCogs", invoiceId,
            $"COGS for {invoiceNumber}",
            lines, actorUserId, ct);
    }

    public Task<Guid> PostInvoicePaymentAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid paymentId,
        string invoiceNumber,
        DateOnly entryDate,
        string paymentMethod,
        decimal amount,
        Guid actorUserId,
        CancellationToken ct)
    {
        var debitCode = string.Equals(paymentMethod, "UPI", StringComparison.OrdinalIgnoreCase) ? UpiClearingCode : CashCode;
        var lines = new List<(string Code, decimal Debit, decimal Credit, string Desc)>
        {
            (debitCode, amount, 0m, $"Settlement ({paymentMethod}) for {invoiceNumber}"),
            (ReceivableCode, 0m, amount, $"Settle receivable for {invoiceNumber}")
        };
        return InsertBalancedJournalAsync(
            connection, transaction, serviceCenterId,
            $"JE-PAY-{paymentId.ToString("N")[..8].ToUpperInvariant()}",
            entryDate, "InvoicePayment", paymentId,
            $"Payment settlement for {invoiceNumber}",
            lines, actorUserId, ct);
    }

    public Task<Guid> PostTicketPartUseWipAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid usageEventId,
        Guid ticketId,
        DateOnly entryDate,
        decimal costAmount,
        Guid actorUserId,
        CancellationToken ct)
    {
        var lines = new List<(string Code, decimal Debit, decimal Credit, string Desc)>
        {
            (WipClearingCode, costAmount, 0m, $"Job cost WIP clearing for ticket {ticketId}"),
            (InventoryAssetCode, 0m, costAmount, $"Inventory consumption for ticket {ticketId}")
        };
        return InsertBalancedJournalAsync(
            connection, transaction, serviceCenterId,
            $"JE-WIP-{usageEventId.ToString("N")[..8].ToUpperInvariant()}",
            entryDate, "TicketPartUse", usageEventId,
            $"Part usage WIP for ticket {ticketId}",
            lines, actorUserId, ct);
    }

    public Task<Guid> PostWipToCogsAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        Guid sourceId,
        string referenceCode,
        DateOnly entryDate,
        decimal cogsAmount,
        Guid actorUserId,
        CancellationToken ct)
    {
        var lines = new List<(string Code, decimal Debit, decimal Credit, string Desc)>
        {
            (CogsCode, cogsAmount, 0m, $"COGS recognized for {referenceCode}"),
            (WipClearingCode, 0m, cogsAmount, $"Clear job cost WIP for {referenceCode}")
        };
        return InsertBalancedJournalAsync(
            connection, transaction, serviceCenterId,
            $"JE-WCG-{sourceId.ToString("N")[..8].ToUpperInvariant()}",
            entryDate, "WipToCogs", sourceId,
            $"WIP to COGS transfer for {referenceCode}",
            lines, actorUserId, ct);
    }

    private static async Task<Guid> InsertBalancedJournalAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        Guid serviceCenterId,
        string entryNumber,
        DateOnly entryDate,
        string sourceType,
        Guid sourceId,
        string description,
        List<(string Code, decimal Debit, decimal Credit, string Desc)> lines,
        Guid actorUserId,
        CancellationToken ct)
    {
        var totalDebit = PurchaseTaxCalculator.Round2(lines.Sum(l => l.Debit));
        var totalCredit = PurchaseTaxCalculator.Round2(lines.Sum(l => l.Credit));

        if (totalDebit != totalCredit || totalDebit <= 0m)
        {
            throw new InvalidOperationException($"Unbalanced journal {entryNumber}: Debit={totalDebit}, Credit={totalCredit}.");
        }

        var codes = lines.Select(l => l.Code).Distinct().ToArray();
        const string accSql = "SELECT Id, Code FROM public.Accounts WHERE Code = ANY(@Codes) AND IsActive = TRUE;";
        var accounts = (await connection.QueryAsync<(Guid Id, string Code)>(
            new CommandDefinition(accSql, new { Codes = codes }, transaction: transaction, cancellationToken: ct)))
            .ToDictionary(x => x.Code, x => x.Id, StringComparer.OrdinalIgnoreCase);

        foreach (var code in codes)
        {
            if (!accounts.ContainsKey(code))
                throw new InvalidOperationException($"Required system account '{code}' is missing or inactive.");
        }

        const string entrySql = """
            INSERT INTO public.JournalEntries (
                ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId,
                Description, TotalDebit, TotalCredit, Status, CreatedBy
            )
            VALUES (
                @ServiceCenterId, @EntryNumber, @EntryDate, @SourceType, @SourceId,
                @Description, @TotalDebit, @TotalCredit, 'Posted', @CreatedBy
            )
            RETURNING Id;
            """;

        var journalId = await connection.QuerySingleAsync<Guid>(
            new CommandDefinition(
                entrySql,
                new
                {
                    ServiceCenterId = serviceCenterId,
                    EntryNumber = entryNumber,
                    EntryDate = entryDate,
                    SourceType = sourceType,
                    SourceId = sourceId,
                    Description = description,
                    TotalDebit = totalDebit,
                    TotalCredit = totalCredit,
                    CreatedBy = actorUserId
                },
                transaction: transaction,
                cancellationToken: ct));

        const string lineSql = """
            INSERT INTO public.JournalEntryLines (
                JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description
            )
            VALUES (@JournalEntryId, @LineNumber, @AccountId, @DebitAmount, @CreditAmount, @Description);
            """;

        for (var i = 0; i < lines.Count; i++)
        {
            var l = lines[i];
            await connection.ExecuteAsync(
                new CommandDefinition(
                    lineSql,
                    new
                    {
                        JournalEntryId = journalId,
                        LineNumber = i + 1,
                        AccountId = accounts[l.Code],
                        DebitAmount = l.Debit,
                        CreditAmount = l.Credit,
                        Description = l.Desc
                    },
                    transaction: transaction,
                    cancellationToken: ct));
        }

        return journalId;
    }
}
