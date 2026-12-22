using System.Data;
using CycleMaintenance.Services.PurchasesAndInventory;
using Dapper;

namespace CycleMaintenance.Services.Accounts;

public interface IExpensePostingHook
{
    void BeforeExpenseCommit(Guid expenseId);
}

public sealed class NoOpExpensePostingHook : IExpensePostingHook
{
    public void BeforeExpenseCommit(Guid expenseId) { }
}

public interface IExpensePostingService
{
    Task<ExpenseCreatedResult> CreateExpenseAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        CreateExpenseCommand cmd,
        CancellationToken ct);
}

public sealed record CreateExpenseCommand(
    Guid ServiceCenterId,
    DateOnly ExpenseDate,
    Guid CategoryId,
    string Description,
    decimal Amount,
    string PaymentMethod,
    string? PaymentReference,
    string? IdempotencyKey,
    Guid ActorUserId);

public sealed record ExpenseCreatedResult(
    Guid Id,
    string ExpenseNumber,
    Guid ServiceCenterId,
    DateOnly ExpenseDate,
    string CategoryName,
    string Description,
    decimal Amount,
    string PaymentMethod,
    string? PaymentReference,
    Guid JournalEntryId,
    DateTimeOffset CreatedAt,
    bool IdempotentReplay);

public sealed class ExpensePostingService : IExpensePostingService
{
    private readonly IExpensePostingHook _hook;

    public ExpensePostingService(IExpensePostingHook hook)
    {
        _hook = hook;
    }

    public async Task<ExpenseCreatedResult> CreateExpenseAsync(
        IDbConnection connection,
        IDbTransaction transaction,
        CreateExpenseCommand cmd,
        CancellationToken ct)
    {
        if (cmd.Amount <= 0m)
            throw new ArgumentOutOfRangeException(nameof(cmd.Amount), "Expense amount must be greater than zero.");

        var method = string.Equals(cmd.PaymentMethod.Trim(), "UPI", StringComparison.OrdinalIgnoreCase) ? "UPI" : "Cash";
        var idempKey = string.IsNullOrWhiteSpace(cmd.IdempotencyKey) ? null : cmd.IdempotencyKey.Trim();

        if (idempKey is not null)
        {
            const string replaySql = """
                SELECT e.Id, e.ExpenseNumber, e.ServiceCenterId, e.ExpenseDate,
                       ec.Name AS CategoryName, e.Description, e.Amount, e.PaymentMethod,
                       e.PaymentReference, e.JournalEntryId, e.CreatedAt
                FROM public.Expenses e
                INNER JOIN public.ExpenseCategories ec ON ec.Id = e.CategoryId
                WHERE e.ServiceCenterId = @ServiceCenterId AND e.IdempotencyKey = @Key;
                """;

            var existing = await connection.QuerySingleOrDefaultAsync<ExpenseReplayRow>(
                new CommandDefinition(replaySql, new { cmd.ServiceCenterId, Key = idempKey }, transaction: transaction, cancellationToken: ct));

            if (existing is not null)
            {
                return new ExpenseCreatedResult(
                    existing.Id, existing.ExpenseNumber, existing.ServiceCenterId, existing.ExpenseDate,
                    existing.CategoryName, existing.Description, existing.Amount, existing.PaymentMethod,
                    existing.PaymentReference, existing.JournalEntryId, existing.CreatedAt, true);
            }
        }

        const string catSql = """
            SELECT Id, Name, AccountId, IsActive
            FROM public.ExpenseCategories
            WHERE Id = @CategoryId;
            """;
        var category = await connection.QuerySingleOrDefaultAsync<(Guid Id, string Name, Guid AccountId, bool IsActive)>(
            new CommandDefinition(catSql, new { cmd.CategoryId }, transaction: transaction, cancellationToken: ct));

        if (category.Id == Guid.Empty || !category.IsActive)
            throw new InvalidOperationException("Selected expense category does not exist or is inactive.");

        var creditCode = method == "UPI" ? "1110" : "1100";
        var creditAccountId = await connection.QuerySingleAsync<Guid>(
            new CommandDefinition("SELECT Id FROM public.Accounts WHERE Code = @Code AND IsActive = TRUE;", new { Code = creditCode }, transaction: transaction, cancellationToken: ct));

        var expenseId = Guid.NewGuid();
        var expenseNumber = $"EXP-{cmd.ExpenseDate:yyyyMMdd}-{expenseId.ToString("N")[..6].ToUpperInvariant()}";
        var entryNumber = $"JE-{expenseNumber}";

        const string jeSql = """
            INSERT INTO public.JournalEntries (
                ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId,
                Description, TotalDebit, TotalCredit, Status, CreatedBy
            )
            VALUES (
                @ServiceCenterId, @EntryNumber, @EntryDate, 'ExpensePost', @SourceId,
                @Description, @Amount, @Amount, 'Posted', @CreatedBy
            )
            RETURNING Id;
            """;

        var journalId = await connection.QuerySingleAsync<Guid>(
            new CommandDefinition(
                jeSql,
                new
                {
                    cmd.ServiceCenterId,
                    EntryNumber = entryNumber,
                    EntryDate = cmd.ExpenseDate,
                    SourceId = expenseId,
                    Description = $"Expense {expenseNumber}: {cmd.Description.Trim()}",
                    Amount = cmd.Amount,
                    CreatedBy = cmd.ActorUserId
                },
                transaction: transaction,
                cancellationToken: ct));

        const string lineSql = """
            INSERT INTO public.JournalEntryLines (
                JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description
            )
            VALUES (@JournalEntryId, @LineNumber, @AccountId, @DebitAmount, @CreditAmount, @Description);
            """;

        await connection.ExecuteAsync(new CommandDefinition(lineSql, new
        {
            JournalEntryId = journalId,
            LineNumber = 1,
            AccountId = category.AccountId,
            DebitAmount = cmd.Amount,
            CreditAmount = 0m,
            Description = $"{category.Name}: {cmd.Description.Trim()}"
        }, transaction: transaction, cancellationToken: ct));

        await connection.ExecuteAsync(new CommandDefinition(lineSql, new
        {
            JournalEntryId = journalId,
            LineNumber = 2,
            AccountId = creditAccountId,
            DebitAmount = 0m,
            CreditAmount = cmd.Amount,
            Description = $"Paid ({method}) for {expenseNumber}"
        }, transaction: transaction, cancellationToken: ct));

        _hook.BeforeExpenseCommit(expenseId);

        const string insertExpSql = """
            INSERT INTO public.Expenses (
                Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId,
                Description, Amount, PaymentMethod, PaymentReference, Status,
                JournalEntryId, IdempotencyKey, CreatedBy
            )
            VALUES (
                @Id, @ServiceCenterId, @ExpenseNumber, @ExpenseDate, @CategoryId,
                @Description, @Amount, @PaymentMethod, @PaymentReference, 'Posted',
                @JournalEntryId, @IdempotencyKey, @CreatedBy
            )
            RETURNING CreatedAt;
            """;

        var createdAtDt = await connection.QuerySingleAsync<DateTime>(
            new CommandDefinition(
                insertExpSql,
                new
                {
                    Id = expenseId,
                    cmd.ServiceCenterId,
                    ExpenseNumber = expenseNumber,
                    cmd.ExpenseDate,
                    cmd.CategoryId,
                    Description = cmd.Description.Trim(),
                    cmd.Amount,
                    PaymentMethod = method,
                    PaymentReference = string.IsNullOrWhiteSpace(cmd.PaymentReference) ? null : cmd.PaymentReference.Trim(),
                    JournalEntryId = journalId,
                    IdempotencyKey = idempKey,
                    CreatedBy = cmd.ActorUserId
                },
                transaction: transaction,
                cancellationToken: ct));
        var createdAt = new DateTimeOffset(DateTime.SpecifyKind(createdAtDt, DateTimeKind.Utc));

        await connection.ExecuteAsync(new CommandDefinition("""
            INSERT INTO public.AuditLogs (TableName, RecordId, Action, ChangedByUserId, NewValues)
            VALUES ('Expenses', @RecordId, 'INSERT', @ActorId, @NewValues::jsonb);
            """,
            new
            {
                RecordId = expenseId,
                ActorId = cmd.ActorUserId,
                NewValues = System.Text.Json.JsonSerializer.Serialize(new
                {
                    ExpenseNumber = expenseNumber,
                    cmd.Amount,
                    PaymentMethod = method,
                    JournalEntryId = journalId
                })
            },
            transaction: transaction,
            cancellationToken: ct));

        return new ExpenseCreatedResult(
            expenseId, expenseNumber, cmd.ServiceCenterId, cmd.ExpenseDate,
            category.Name, cmd.Description.Trim(), cmd.Amount, method,
            string.IsNullOrWhiteSpace(cmd.PaymentReference) ? null : cmd.PaymentReference.Trim(),
            journalId, createdAt, false);
    }

    private sealed class ExpenseReplayRow
    {
        public Guid Id { get; set; }
        public string ExpenseNumber { get; set; } = string.Empty;
        public Guid ServiceCenterId { get; set; }
        public DateOnly ExpenseDate { get; set; }
        public string CategoryName { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public string PaymentMethod { get; set; } = string.Empty;
        public string? PaymentReference { get; set; }
        public Guid JournalEntryId { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
    }
}
