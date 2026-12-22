using System.Data;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;

namespace CycleMaintenance.Services.Accounts;

public sealed record CompletenessStatus(
    bool HasUnknownCost,
    int UnknownStockCount,
    int UnknownInvoiceCount,
    bool HasRecordedExpenses,
    bool ProfitBlocked,
    IReadOnlyList<string> Warnings);

public sealed record AccountsDashboardDto(
    DateOnly FromDate,
    DateOnly ToDate,
    string Period,
    DateTimeOffset AsOfUtc,
    Guid? ServiceCenterId,
    decimal RecordedSalesExclTax,
    decimal RecordedPurchases,
    decimal RecordedExpenses,
    decimal? KnownStockValue,
    decimal OutstandingReceivable,
    decimal InputTaxRecorded,
    decimal OutputTaxProvisional,
    decimal? GrossRecordedProfit,
    decimal? NetRecordedProfit,
    CompletenessStatus Completeness);

public sealed record LedgerEntryRow(
    Guid JournalEntryId,
    string EntryNumber,
    DateOnly EntryDate,
    string SourceType,
    Guid SourceId,
    string AccountCode,
    string AccountName,
    decimal DebitAmount,
    decimal CreditAmount,
    decimal RunningBalance,
    string? Description);

public sealed record LedgerReportDto(
    DateOnly FromDate,
    DateOnly ToDate,
    DateTimeOffset AsOfUtc,
    decimal OpeningBalance,
    decimal ClosingBalance,
    int TotalCount,
    IReadOnlyList<LedgerEntryRow> Items,
    CompletenessStatus Completeness);

public sealed record TrialBalanceRow(
    Guid AccountId,
    string Code,
    string Name,
    string AccountType,
    string NormalBalance,
    decimal OpeningDebit,
    decimal OpeningCredit,
    decimal PeriodDebit,
    decimal PeriodCredit,
    decimal ClosingDebit,
    decimal ClosingCredit);

public sealed record TrialBalanceDto(
    DateOnly FromDate,
    DateOnly ToDate,
    DateTimeOffset AsOfUtc,
    IReadOnlyList<TrialBalanceRow> Rows,
    decimal TotalClosingDebit,
    decimal TotalClosingCredit,
    bool IsBalanced,
    int HeaderLineDiscrepancyCount,
    CompletenessStatus Completeness);

public sealed record ProfitLossDto(
    DateOnly FromDate,
    DateOnly ToDate,
    DateTimeOffset AsOfUtc,
    decimal ServiceRevenue,
    decimal PartsRevenue,
    decimal TotalRevenue,
    decimal? RecordedCogs,
    decimal TotalOperatingExpenses,
    IReadOnlyList<(string Code, string Name, decimal Amount)> ExpenseBreakdown,
    decimal? GrossProfit,
    decimal? NetProfit,
    bool AuthoritativeProfitAvailable,
    CompletenessStatus Completeness);

public sealed record BalanceSheetLine(string Code, string Name, decimal Amount);

public sealed record BalanceSheetDto(
    DateOnly AsOfDate,
    DateTimeOffset AsOfUtc,
    IReadOnlyList<BalanceSheetLine> Assets,
    IReadOnlyList<BalanceSheetLine> Liabilities,
    IReadOnlyList<BalanceSheetLine> Equity,
    decimal TotalAssets,
    decimal TotalLiabilities,
    decimal TotalEquity,
    bool IsBalanced,
    bool TotalsAuthoritative,
    string BasisCaveat,
    CompletenessStatus Completeness);

public sealed record CashFlowMovement(string Category, string Description, decimal Inflow, decimal Outflow);

public sealed record CashFlowDto(
    DateOnly FromDate,
    DateOnly ToDate,
    DateTimeOffset AsOfUtc,
    decimal OpeningCashAndUpi,
    decimal ClosingCashAndUpi,
    decimal NetMovement,
    IReadOnlyList<CashFlowMovement> Movements,
    CompletenessStatus Completeness);

public sealed class AccountsReportingService
{
    public async Task<CompletenessStatus> GetCompletenessAsync(
        IDbConnection conn,
        IDbTransaction? tx,
        Guid? serviceCenterId,
        DateOnly fromDate,
        DateOnly toDate,
        CancellationToken ct)
    {
        const string sql = """
            SELECT
                (SELECT COUNT(*) FROM public.ServiceCenterInventory
                 WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId) AND ValuationStatus = 'Unknown') AS UnknownStockCount,
                (SELECT COUNT(*) FROM public.Invoices
                 WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId)
                   AND InvoiceStatus NOT IN ('Draft', 'Cancelled')
                   AND COALESCE(IssuedAt::date, CreatedAt::date) BETWEEN @FromDate AND @ToDate
                   AND HasUnknownCost = TRUE) AS UnknownInvoiceCount,
                (SELECT EXISTS (
                    SELECT 1 FROM public.Expenses
                    WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId)
                      AND ExpenseDate BETWEEN @FromDate AND @ToDate
                )) AS HasRecordedExpenses;
            """;

        var row = await conn.QuerySingleAsync<(int UnknownStockCount, int UnknownInvoiceCount, bool HasRecordedExpenses)>(
            new CommandDefinition(sql, new { CenterId = serviceCenterId, FromDate = fromDate, ToDate = toDate }, transaction: tx, cancellationToken: ct));

        var hasUnknown = row.UnknownStockCount > 0 || row.UnknownInvoiceCount > 0;
        var warnings = new List<string>();
        if (row.UnknownStockCount > 0)
            warnings.Add($"{row.UnknownStockCount} inventory SKU(s) have Unknown historical valuation.");
        if (row.UnknownInvoiceCount > 0)
            warnings.Add($"{row.UnknownInvoiceCount} issued invoice(s) in period have Unknown part cost; authoritative profit is blocked.");
        if (!row.HasRecordedExpenses)
            warnings.Add("No operating expenses recorded in selected period; net profit may be incomplete.");
        warnings.Add("Opening balances, GST registration/ITC eligibility, and period locking remain unconfirmed (recorded-only basis).");

        return new CompletenessStatus(
            hasUnknown,
            row.UnknownStockCount,
            row.UnknownInvoiceCount,
            row.HasRecordedExpenses,
            hasUnknown,
            warnings);
    }

    public async Task<AccountsDashboardDto> GetDashboardAsync(
        IDbConnection conn,
        Guid? serviceCenterId,
        DateOnly fromDate,
        DateOnly toDate,
        string period,
        CancellationToken ct)
    {
        await using var tx = ((System.Data.Common.DbConnection)conn).BeginTransaction(IsolationLevel.RepeatableRead);
        var completeness = await GetCompletenessAsync(conn, tx, serviceCenterId, fromDate, toDate, ct);

        const string sql = """
            SELECT
                COALESCE(SUM(CASE WHEN a.Code IN ('4100','4200') THEN (jl.CreditAmount - jl.DebitAmount) ELSE 0 END), 0) AS SalesExclTax,
                COALESCE(SUM(CASE WHEN a.Code = '5100' THEN (jl.DebitAmount - jl.CreditAmount) ELSE 0 END), 0) AS Cogs,
                COALESCE(SUM(CASE WHEN a.Code IN ('5200','5210','5220','5230','5290') THEN (jl.DebitAmount - jl.CreditAmount) ELSE 0 END), 0) AS Expenses,
                COALESCE(SUM(CASE WHEN a.Code IN ('1300','1310') THEN (jl.DebitAmount - jl.CreditAmount) ELSE 0 END), 0) AS InputTax,
                COALESCE(SUM(CASE WHEN a.Code = '2300' THEN (jl.CreditAmount - jl.DebitAmount) ELSE 0 END), 0) AS OutputTax
            FROM public.JournalEntryLines jl
            INNER JOIN public.JournalEntries je ON je.Id = jl.JournalEntryId
            INNER JOIN public.Accounts a ON a.Id = jl.AccountId
            WHERE (@CenterId IS NULL OR je.ServiceCenterId = @CenterId)
              AND je.EntryDate BETWEEN @FromDate AND @ToDate;

            SELECT COALESCE(SUM(GrandTotal), 0)
            FROM public.Purchases
            WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId)
              AND Status = 'Posted'
              AND PurchaseDate BETWEEN @FromDate AND @ToDate;

            SELECT COALESCE(SUM(COALESCE(TotalInventoryValue, 0)), 0)
            FROM public.ServiceCenterInventory
            WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId);

            SELECT COALESCE(SUM(DueAmount), 0)
            FROM public.Invoices
            WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId)
              AND InvoiceStatus NOT IN ('Draft', 'Cancelled');
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(
            sql, new { CenterId = serviceCenterId, FromDate = fromDate, ToDate = toDate }, transaction: tx, cancellationToken: ct));

        var je = await multi.ReadSingleAsync<(decimal SalesExclTax, decimal Cogs, decimal Expenses, decimal InputTax, decimal OutputTax)>();
        var purchasesTotal = await multi.ReadSingleAsync<decimal>();
        var knownStock = await multi.ReadSingleAsync<decimal>();
        var outstandingReceivable = await multi.ReadSingleAsync<decimal>();

        await tx.CommitAsync(ct);

        decimal? grossProfit = completeness.ProfitBlocked ? null : PurchaseTaxCalculator.Round2(je.SalesExclTax - je.Cogs);
        decimal? netProfit = completeness.ProfitBlocked ? null : PurchaseTaxCalculator.Round2(je.SalesExclTax - je.Cogs - je.Expenses);

        return new AccountsDashboardDto(
            fromDate, toDate, period, DateTimeOffset.UtcNow, serviceCenterId,
            je.SalesExclTax, purchasesTotal, je.Expenses,
            completeness.UnknownStockCount > 0 ? null : knownStock,
            outstandingReceivable, je.InputTax, je.OutputTax,
            grossProfit, netProfit, completeness);
    }

    public async Task<TrialBalanceDto> GetTrialBalanceAsync(
        IDbConnection conn,
        Guid? serviceCenterId,
        DateOnly fromDate,
        DateOnly toDate,
        CancellationToken ct)
    {
        await using var tx = ((System.Data.Common.DbConnection)conn).BeginTransaction(IsolationLevel.RepeatableRead);
        var completeness = await GetCompletenessAsync(conn, tx, serviceCenterId, fromDate, toDate, ct);

        const string sql = """
            SELECT
                a.Id AS AccountId,
                a.Code,
                a.Name,
                a.AccountType,
                a.NormalBalance,
                COALESCE(SUM(CASE WHEN je.Id IS NOT NULL AND je.EntryDate < @FromDate THEN jl.DebitAmount ELSE 0 END), 0) AS OpeningDebit,
                COALESCE(SUM(CASE WHEN je.Id IS NOT NULL AND je.EntryDate < @FromDate THEN jl.CreditAmount ELSE 0 END), 0) AS OpeningCredit,
                COALESCE(SUM(CASE WHEN je.Id IS NOT NULL AND je.EntryDate BETWEEN @FromDate AND @ToDate THEN jl.DebitAmount ELSE 0 END), 0) AS PeriodDebit,
                COALESCE(SUM(CASE WHEN je.Id IS NOT NULL AND je.EntryDate BETWEEN @FromDate AND @ToDate THEN jl.CreditAmount ELSE 0 END), 0) AS PeriodCredit
            FROM public.Accounts a
            LEFT JOIN public.JournalEntryLines jl ON jl.AccountId = a.Id
            LEFT JOIN public.JournalEntries je ON je.Id = jl.JournalEntryId
                AND (@CenterId IS NULL OR je.ServiceCenterId = @CenterId)
                AND je.EntryDate <= @ToDate
            WHERE a.IsActive = TRUE
            GROUP BY a.Id, a.Code, a.Name, a.AccountType, a.NormalBalance
            ORDER BY a.Code ASC;

            SELECT COUNT(*)
            FROM public.JournalEntries je
            WHERE (@CenterId IS NULL OR je.ServiceCenterId = @CenterId)
              AND (
                  je.TotalDebit <> (SELECT COALESCE(SUM(DebitAmount), 0) FROM public.JournalEntryLines WHERE JournalEntryId = je.Id)
                  OR je.TotalCredit <> (SELECT COALESCE(SUM(CreditAmount), 0) FROM public.JournalEntryLines WHERE JournalEntryId = je.Id)
              );
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(
            sql, new { CenterId = serviceCenterId, FromDate = fromDate, ToDate = toDate }, transaction: tx, cancellationToken: ct));

        var raw = (await multi.ReadAsync<TrialRaw>()).ToList();
        var discrepancies = await multi.ReadSingleAsync<int>();
        await tx.CommitAsync(ct);

        var rows = raw.Select(r =>
        {
            var net = (r.OpeningDebit + r.PeriodDebit) - (r.OpeningCredit + r.PeriodCredit);
            var closingDebit = net > 0m ? net : 0.00m;
            var closingCredit = net < 0m ? -net : 0.00m;
            return new TrialBalanceRow(
                r.AccountId, r.Code, r.Name, r.AccountType, r.NormalBalance,
                r.OpeningDebit, r.OpeningCredit, r.PeriodDebit, r.PeriodCredit,
                closingDebit, closingCredit);
        }).ToList();

        var totalDebit = PurchaseTaxCalculator.Round2(rows.Sum(x => x.ClosingDebit));
        var totalCredit = PurchaseTaxCalculator.Round2(rows.Sum(x => x.ClosingCredit));

        return new TrialBalanceDto(
            fromDate, toDate, DateTimeOffset.UtcNow, rows,
            totalDebit, totalCredit, totalDebit == totalCredit && discrepancies == 0,
            discrepancies, completeness);
    }

    public async Task<ProfitLossDto> GetProfitLossAsync(
        IDbConnection conn,
        Guid? serviceCenterId,
        DateOnly fromDate,
        DateOnly toDate,
        CancellationToken ct)
    {
        await using var tx = ((System.Data.Common.DbConnection)conn).BeginTransaction(IsolationLevel.RepeatableRead);
        var completeness = await GetCompletenessAsync(conn, tx, serviceCenterId, fromDate, toDate, ct);

        const string sql = """
            SELECT a.Code, a.Name, a.AccountType,
                   COALESCE(SUM(CASE WHEN je.Id IS NOT NULL THEN jl.DebitAmount ELSE 0 END), 0) AS Debit,
                   COALESCE(SUM(CASE WHEN je.Id IS NOT NULL THEN jl.CreditAmount ELSE 0 END), 0) AS Credit
            FROM public.Accounts a
            LEFT JOIN public.JournalEntryLines jl ON jl.AccountId = a.Id
            LEFT JOIN public.JournalEntries je ON je.Id = jl.JournalEntryId
                AND (@CenterId IS NULL OR je.ServiceCenterId = @CenterId)
                AND je.EntryDate BETWEEN @FromDate AND @ToDate
            WHERE a.AccountType IN ('Income', 'Expense')
            GROUP BY a.Code, a.Name, a.AccountType
            ORDER BY a.Code ASC;
            """;

        var rows = (await conn.QueryAsync<(string Code, string Name, string AccountType, decimal Debit, decimal Credit)>(
            new CommandDefinition(sql, new { CenterId = serviceCenterId, FromDate = fromDate, ToDate = toDate }, transaction: tx, cancellationToken: ct))).ToList();
        await tx.CommitAsync(ct);

        var serviceRev = rows.Where(r => r.Code == "4100").Sum(r => r.Credit - r.Debit);
        var partsRev = rows.Where(r => r.Code == "4200").Sum(r => r.Credit - r.Debit);
        var totalRev = PurchaseTaxCalculator.Round2(serviceRev + partsRev);
        var cogs = PurchaseTaxCalculator.Round2(rows.Where(r => r.Code == "5100").Sum(r => r.Debit - r.Credit));
        var expenseBreakdown = rows
            .Where(r => r.AccountType == "Expense" && r.Code != "5100")
            .Select(r => (r.Code, r.Name, Amount: PurchaseTaxCalculator.Round2(r.Debit - r.Credit)))
            .Where(x => x.Amount != 0m)
            .ToList();
        var totalExp = PurchaseTaxCalculator.Round2(expenseBreakdown.Sum(x => x.Amount));

        decimal? recordedCogs = completeness.ProfitBlocked ? null : cogs;
        decimal? gross = completeness.ProfitBlocked ? null : PurchaseTaxCalculator.Round2(totalRev - cogs);
        decimal? net = completeness.ProfitBlocked ? null : PurchaseTaxCalculator.Round2(totalRev - cogs - totalExp);

        return new ProfitLossDto(
            fromDate, toDate, DateTimeOffset.UtcNow,
            serviceRev, partsRev, totalRev, recordedCogs, totalExp,
            expenseBreakdown, gross, net, !completeness.ProfitBlocked, completeness);
    }

    public async Task<BalanceSheetDto> GetBalanceSheetAsync(
        IDbConnection conn,
        Guid? serviceCenterId,
        DateOnly asOfDate,
        CancellationToken ct)
    {
        await using var tx = ((System.Data.Common.DbConnection)conn).BeginTransaction(IsolationLevel.RepeatableRead);
        var completeness = await GetCompletenessAsync(conn, tx, serviceCenterId, new DateOnly(2000, 1, 1), asOfDate, ct);

        const string sql = """
            SELECT a.Code, a.Name, a.AccountType,
                   COALESCE(SUM(CASE WHEN je.Id IS NOT NULL THEN jl.DebitAmount ELSE 0 END), 0) AS Debit,
                   COALESCE(SUM(CASE WHEN je.Id IS NOT NULL THEN jl.CreditAmount ELSE 0 END), 0) AS Credit
            FROM public.Accounts a
            LEFT JOIN public.JournalEntryLines jl ON jl.AccountId = a.Id
            LEFT JOIN public.JournalEntries je ON je.Id = jl.JournalEntryId
                AND (@CenterId IS NULL OR je.ServiceCenterId = @CenterId)
                AND je.EntryDate <= @AsOfDate
            WHERE a.IsActive = TRUE
            GROUP BY a.Code, a.Name, a.AccountType
            ORDER BY a.Code ASC;
            """;

        var rows = (await conn.QueryAsync<(string Code, string Name, string AccountType, decimal Debit, decimal Credit)>(
            new CommandDefinition(sql, new { CenterId = serviceCenterId, AsOfDate = asOfDate }, transaction: tx, cancellationToken: ct))).ToList();
        await tx.CommitAsync(ct);

        var assets = rows.Where(r => r.AccountType == "Asset")
            .Select(r => new BalanceSheetLine(r.Code, r.Name, PurchaseTaxCalculator.Round2(r.Debit - r.Credit)))
            .Where(l => l.Amount != 0m).ToList();

        var liabilities = rows.Where(r => r.AccountType == "Liability")
            .Select(r => new BalanceSheetLine(r.Code, r.Name, PurchaseTaxCalculator.Round2(r.Credit - r.Debit)))
            .Where(l => l.Amount != 0m).ToList();

        var equity = rows.Where(r => r.AccountType == "Equity")
            .Select(r => new BalanceSheetLine(r.Code, r.Name, PurchaseTaxCalculator.Round2(r.Credit - r.Debit)))
            .Where(l => l.Amount != 0m).ToList();

        var income = rows.Where(r => r.AccountType == "Income").Sum(r => r.Credit - r.Debit);
        var expense = rows.Where(r => r.AccountType == "Expense").Sum(r => r.Debit - r.Credit);
        var accumulatedEarnings = PurchaseTaxCalculator.Round2(income - expense);
        if (accumulatedEarnings != 0m)
        {
            equity.Add(new BalanceSheetLine("3900", "Recorded Accumulated Earnings", accumulatedEarnings));
        }

        var totalAssets = PurchaseTaxCalculator.Round2(assets.Sum(a => a.Amount));
        var totalLiabilities = PurchaseTaxCalculator.Round2(liabilities.Sum(l => l.Amount));
        var totalEquity = PurchaseTaxCalculator.Round2(equity.Sum(e => e.Amount));

        return new BalanceSheetDto(
            asOfDate, DateTimeOffset.UtcNow, assets, liabilities, equity,
            totalAssets, totalLiabilities, totalEquity,
            totalAssets == PurchaseTaxCalculator.Round2(totalLiabilities + totalEquity),
            !completeness.ProfitBlocked,
            "Recorded-only balance sheet (opening balances unconfirmed; UPI clearing is not bank balance).",
            completeness);
    }

    public async Task<CashFlowDto> GetCashFlowAsync(
        IDbConnection conn,
        Guid? serviceCenterId,
        DateOnly fromDate,
        DateOnly toDate,
        CancellationToken ct)
    {
        await using var tx = ((System.Data.Common.DbConnection)conn).BeginTransaction(IsolationLevel.RepeatableRead);
        var completeness = await GetCompletenessAsync(conn, tx, serviceCenterId, fromDate, toDate, ct);

        const string sql = """
            SELECT COALESCE(SUM(jl.DebitAmount - jl.CreditAmount), 0)
            FROM public.JournalEntryLines jl
            INNER JOIN public.JournalEntries je ON je.Id = jl.JournalEntryId
            INNER JOIN public.Accounts a ON a.Id = jl.AccountId
            WHERE a.Code IN ('1100', '1110')
              AND (@CenterId IS NULL OR je.ServiceCenterId = @CenterId)
              AND je.EntryDate < @FromDate;

            SELECT je.SourceType,
                   COALESCE(SUM(jl.DebitAmount), 0) AS Inflow,
                   COALESCE(SUM(jl.CreditAmount), 0) AS Outflow
            FROM public.JournalEntryLines jl
            INNER JOIN public.JournalEntries je ON je.Id = jl.JournalEntryId
            INNER JOIN public.Accounts a ON a.Id = jl.AccountId
            WHERE a.Code IN ('1100', '1110')
              AND (@CenterId IS NULL OR je.ServiceCenterId = @CenterId)
              AND je.EntryDate BETWEEN @FromDate AND @ToDate
            GROUP BY je.SourceType
            ORDER BY je.SourceType ASC;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(
            sql, new { CenterId = serviceCenterId, FromDate = fromDate, ToDate = toDate }, transaction: tx, cancellationToken: ct));

        var opening = await multi.ReadSingleAsync<decimal>();
        var rawMovements = (await multi.ReadAsync<(string SourceType, decimal Inflow, decimal Outflow)>()).ToList();
        await tx.CommitAsync(ct);

        var movements = rawMovements.Select(m => new CashFlowMovement(
            "Operating",
            m.SourceType switch
            {
                "TicketAdvance" => "Customer Ticket Advances Received (Cash/UPI)",
                "InvoicePayment" => "Invoice Settlements Received (Cash/UPI)",
                "PurchasePost" => "Supplier Purchases Paid (Cash/UPI)",
                "ExpensePost" => "Workshop Operating Expenses Paid (Cash/UPI)",
                _ => m.SourceType
            },
            m.Inflow,
            m.Outflow)).ToList();

        var net = PurchaseTaxCalculator.Round2(movements.Sum(m => m.Inflow - m.Outflow));
        var closing = PurchaseTaxCalculator.Round2(opening + net);

        return new CashFlowDto(fromDate, toDate, DateTimeOffset.UtcNow, opening, closing, net, movements, completeness);
    }

    public async Task<LedgerReportDto> GetLedgerAsync(
        IDbConnection conn,
        Guid? serviceCenterId,
        string? accountCode,
        DateOnly fromDate,
        DateOnly toDate,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        await using var tx = ((System.Data.Common.DbConnection)conn).BeginTransaction(IsolationLevel.RepeatableRead);
        var completeness = await GetCompletenessAsync(conn, tx, serviceCenterId, fromDate, toDate, ct);

        var code = string.IsNullOrWhiteSpace(accountCode) ? null : accountCode.Trim();

        const string sql = """
            SELECT COALESCE(SUM(jl.DebitAmount - jl.CreditAmount), 0)
            FROM public.JournalEntryLines jl
            INNER JOIN public.JournalEntries je ON je.Id = jl.JournalEntryId
            INNER JOIN public.Accounts a ON a.Id = jl.AccountId
            WHERE (@CenterId IS NULL OR je.ServiceCenterId = @CenterId)
              AND (@AccountCode IS NULL OR a.Code = @AccountCode)
              AND je.EntryDate < @FromDate;

            SELECT je.Id AS JournalEntryId, je.EntryNumber, je.EntryDate, je.SourceType, je.SourceId,
                   a.Code AS AccountCode, a.Name AS AccountName,
                   jl.DebitAmount, jl.CreditAmount, jl.Description
            FROM public.JournalEntryLines jl
            INNER JOIN public.JournalEntries je ON je.Id = jl.JournalEntryId
            INNER JOIN public.Accounts a ON a.Id = jl.AccountId
            WHERE (@CenterId IS NULL OR je.ServiceCenterId = @CenterId)
              AND (@AccountCode IS NULL OR a.Code = @AccountCode)
              AND je.EntryDate BETWEEN @FromDate AND @ToDate
            ORDER BY je.EntryDate ASC, je.CreatedAt ASC, jl.LineNumber ASC;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(
            sql, new { CenterId = serviceCenterId, AccountCode = code, FromDate = fromDate, ToDate = toDate }, transaction: tx, cancellationToken: ct));

        var opening = await multi.ReadSingleAsync<decimal>();
        var allRows = (await multi.ReadAsync<LedgerRaw>()).ToList();
        await tx.CommitAsync(ct);

        decimal running = opening;
        var enriched = new List<LedgerEntryRow>(allRows.Count);
        foreach (var r in allRows)
        {
            running = PurchaseTaxCalculator.Round2(running + r.DebitAmount - r.CreditAmount);
            enriched.Add(new LedgerEntryRow(
                r.JournalEntryId, r.EntryNumber, r.EntryDate, r.SourceType, r.SourceId,
                r.AccountCode, r.AccountName, r.DebitAmount, r.CreditAmount, running, r.Description));
        }

        var paged = enriched.Skip((page - 1) * pageSize).Take(pageSize).ToList();

        return new LedgerReportDto(
            fromDate, toDate, DateTimeOffset.UtcNow, opening, running,
            enriched.Count, paged, completeness);
    }

    private sealed class TrialRaw
    {
        public Guid AccountId { get; set; }
        public string Code { get; set; } = string.Empty;
        public string Name { get; set; } = string.Empty;
        public string AccountType { get; set; } = string.Empty;
        public string NormalBalance { get; set; } = string.Empty;
        public decimal OpeningDebit { get; set; }
        public decimal OpeningCredit { get; set; }
        public decimal PeriodDebit { get; set; }
        public decimal PeriodCredit { get; set; }
    }

    private sealed class LedgerRaw
    {
        public Guid JournalEntryId { get; set; }
        public string EntryNumber { get; set; } = string.Empty;
        public DateOnly EntryDate { get; set; }
        public string SourceType { get; set; } = string.Empty;
        public Guid SourceId { get; set; }
        public string AccountCode { get; set; } = string.Empty;
        public string AccountName { get; set; } = string.Empty;
        public decimal DebitAmount { get; set; }
        public decimal CreditAmount { get; set; }
        public string? Description { get; set; }
    }
}
