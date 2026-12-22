using System.Data;
using Dapper;

namespace CycleMaintenance.Services.PurchasesAndInventory;

public interface IPurchasePostingHook
{
    void BeforeJournalInsert(Guid purchaseId);
}

public sealed class NoOpPurchasePostingHook : IPurchasePostingHook
{
    public void BeforeJournalInsert(Guid purchaseId) { }
}

public interface IJournalPostingService
{
    Task<Guid> PostPurchaseJournalAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        PurchaseJournalRequest request,
        CancellationToken ct);
}

public sealed record PurchaseJournalRequest(
    Guid ServiceCenterId,
    Guid PurchaseId,
    string PurchaseNumber,
    DateOnly EntryDate,
    string PaymentMethod,
    decimal InventoryDebitAmount,
    decimal RecoverableTaxAmount,
    decimal ProvisionalTaxAmount,
    decimal PaidTotalAmount,
    Guid ActorUserId);

public sealed class JournalPostingService : IJournalPostingService
{
    public const string CashAccountCode = "1100";
    public const string UpiClearingAccountCode = "1110";
    public const string InventoryAssetAccountCode = "1200";
    public const string RecoverableTaxAccountCode = "1300";
    public const string ProvisionalTaxAccountCode = "1310";

    public async Task<Guid> PostPurchaseJournalAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        PurchaseJournalRequest request,
        CancellationToken ct)
    {
        if (request.PaidTotalAmount <= 0m)
            throw new InvalidOperationException("Purchase journal total must be greater than zero.");

        var lines = new List<(string AccountCode, decimal Debit, decimal Credit, string Description)>();

        if (request.InventoryDebitAmount > 0m)
        {
            lines.Add((InventoryAssetAccountCode, request.InventoryDebitAmount, 0m, $"Inventory receipt {request.PurchaseNumber}"));
        }

        if (request.RecoverableTaxAmount > 0m)
        {
            lines.Add((RecoverableTaxAccountCode, request.RecoverableTaxAmount, 0m, $"Recoverable purchase tax {request.PurchaseNumber}"));
        }

        if (request.ProvisionalTaxAmount > 0m)
        {
            lines.Add((ProvisionalTaxAccountCode, request.ProvisionalTaxAmount, 0m, $"Provisional purchase tax tracking {request.PurchaseNumber}"));
        }

        var creditCode = string.Equals(request.PaymentMethod, "UPI", StringComparison.OrdinalIgnoreCase)
            ? UpiClearingAccountCode
            : CashAccountCode;

        lines.Add((creditCode, 0m, request.PaidTotalAmount, $"Full payment ({request.PaymentMethod}) for {request.PurchaseNumber}"));

        var totalDebit = lines.Sum(l => l.Debit);
        var totalCredit = lines.Sum(l => l.Credit);

        if (totalDebit != totalCredit || totalDebit <= 0m)
        {
            throw new InvalidOperationException($"Unbalanced journal entry for purchase {request.PurchaseNumber}: Debit={totalDebit}, Credit={totalCredit}.");
        }

        var codes = lines.Select(l => l.AccountCode).Distinct().ToArray();
        const string accountSql = """
            SELECT Id, Code
            FROM public.Accounts
            WHERE Code = ANY(@Codes) AND IsActive = TRUE;
            """;

        var accounts = (await connection.QueryAsync<AccountLookup>(
            new CommandDefinition(accountSql, new { Codes = codes }, transaction: transaction, cancellationToken: ct)))
            .ToDictionary(a => a.Code, a => a.Id, StringComparer.OrdinalIgnoreCase);

        foreach (var code in codes)
        {
            if (!accounts.ContainsKey(code))
                throw new InvalidOperationException($"Required system account '{code}' is missing or inactive.");
        }

        var entryNumber = $"JE-PUR-{request.PurchaseNumber}";
        const string insertEntrySql = """
            INSERT INTO public.JournalEntries (
                ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId,
                Description, TotalDebit, TotalCredit, Status, CreatedBy
            )
            VALUES (
                @ServiceCenterId, @EntryNumber, @EntryDate, 'PurchasePost', @SourceId,
                @Description, @TotalDebit, @TotalCredit, 'Posted', @CreatedBy
            )
            RETURNING Id;
            """;

        var journalEntryId = await connection.QuerySingleAsync<Guid>(
            new CommandDefinition(
                insertEntrySql,
                new
                {
                    request.ServiceCenterId,
                    EntryNumber = entryNumber,
                    EntryDate = request.EntryDate,
                    SourceId = request.PurchaseId,
                    Description = $"Purchase posting {request.PurchaseNumber}",
                    TotalDebit = totalDebit,
                    TotalCredit = totalCredit,
                    CreatedBy = request.ActorUserId
                },
                transaction: transaction,
                cancellationToken: ct));

        const string insertLineSql = """
            INSERT INTO public.JournalEntryLines (
                JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description
            )
            VALUES (
                @JournalEntryId, @LineNumber, @AccountId, @DebitAmount, @CreditAmount, @Description
            );
            """;

        for (var i = 0; i < lines.Count; i++)
        {
            var line = lines[i];
            await connection.ExecuteAsync(
                new CommandDefinition(
                    insertLineSql,
                    new
                    {
                        JournalEntryId = journalEntryId,
                        LineNumber = i + 1,
                        AccountId = accounts[line.AccountCode],
                        DebitAmount = line.Debit,
                        CreditAmount = line.Credit,
                        line.Description
                    },
                    transaction: transaction,
                    cancellationToken: ct));
        }

        return journalEntryId;
    }

    private sealed class AccountLookup
    {
        public Guid Id { get; set; }
        public string Code { get; set; } = string.Empty;
    }
}
