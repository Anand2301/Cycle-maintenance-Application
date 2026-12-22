using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Accounts;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Accounts;

public class GetExpenseCategoriesEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    public GetExpenseCategoriesEndpoint(IDbConnectionFactory db) { _db = db; }
    public override void Configure() { Get("/api/accounts/expense-categories"); Roles("Admin"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var items = (await conn.QueryAsync<dynamic>(new CommandDefinition(
            "SELECT Id, Code, Name FROM public.ExpenseCategories WHERE IsActive = TRUE ORDER BY Name ASC;", cancellationToken: ct))).ToList();
        await Send.OkAsync(items, ct);
    }
}

public class GetExpensesEndpoint : Endpoint<AccountsFilterRequest>
{
    private readonly IDbConnectionFactory _db;
    public GetExpensesEndpoint(IDbConnectionFactory db) { _db = db; }
    public override void Configure() { Get("/api/accounts/expenses"); Roles("Admin"); }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        var page = Math.Max(1, req.Page ?? 1);
        var pageSize = Math.Clamp(req.PageSize ?? 25, 1, 100);
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        const string sql = """
            SELECT COUNT(*) FROM public.Expenses
            WHERE (@CenterId IS NULL OR ServiceCenterId = @CenterId) AND ExpenseDate BETWEEN @FromDate AND @ToDate;

            SELECT e.Id, e.ExpenseNumber, e.ExpenseDate, e.ServiceCenterId, sc.Name AS ServiceCenterName,
                   e.CategoryId, ec.Name AS CategoryName, e.Description, e.Amount, e.PaymentMethod,
                   e.PaymentReference, e.Status, e.JournalEntryId, e.CreatedAt
            FROM public.Expenses e
            INNER JOIN public.ExpenseCategories ec ON ec.Id = e.CategoryId
            INNER JOIN public.ServiceCenters sc ON sc.Id = e.ServiceCenterId
            WHERE (@CenterId IS NULL OR e.ServiceCenterId = @CenterId) AND e.ExpenseDate BETWEEN @FromDate AND @ToDate
            ORDER BY e.ExpenseDate DESC, e.CreatedAt DESC
            LIMIT @PageSize OFFSET @Offset;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(
            sql, new { CenterId = req.ServiceCenterId, FromDate = fromDate, ToDate = toDate, PageSize = pageSize, Offset = (page - 1) * pageSize }, cancellationToken: ct));

        var totalCount = await multi.ReadSingleAsync<int>();
        var items = (await multi.ReadAsync<dynamic>()).ToList();
        await Send.OkAsync(new { fromDate, toDate, totalCount, page, pageSize, items }, ct);
    }
}

public class GetExpenseByIdEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    public GetExpenseByIdEndpoint(IDbConnectionFactory db) { _db = db; }
    public override void Configure() { Get("/api/accounts/expenses/{id}"); Roles("Admin"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid expense ID.", ct: ct);
            return;
        }

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        const string sql = """
            SELECT e.Id, e.ExpenseNumber, e.ExpenseDate, e.ServiceCenterId, sc.Name AS ServiceCenterName,
                   e.CategoryId, ec.Name AS CategoryName, e.Description, e.Amount, e.PaymentMethod,
                   e.PaymentReference, e.Status, e.JournalEntryId, e.CreatedAt
            FROM public.Expenses e
            INNER JOIN public.ExpenseCategories ec ON ec.Id = e.CategoryId
            INNER JOIN public.ServiceCenters sc ON sc.Id = e.ServiceCenterId
            WHERE e.Id = @Id;
            """;
        var item = await conn.QuerySingleOrDefaultAsync<dynamic>(new CommandDefinition(sql, new { Id = id }, cancellationToken: ct));
        if (item is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Expense not found.", ct: ct);
            return;
        }
        await Send.OkAsync(item, ct);
    }
}

public class CreateExpenseEndpoint : Endpoint<CreateExpenseEndpoint.Request, ExpenseCreatedResult>
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    private readonly IExpensePostingService _expenseService;

    public CreateExpenseEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser, IExpensePostingService expenseService)
    {
        _db = db;
        _currentUser = currentUser;
        _expenseService = expenseService;
    }

    public override void Configure() { Post("/api/accounts/expenses"); Roles("Admin"); }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        await using var tx = await conn.BeginTransactionAsync(ct);

        var centerId = req.ServiceCenterId ?? await conn.QuerySingleOrDefaultAsync<Guid>(new CommandDefinition(
            "SELECT Id FROM public.ServiceCenters WHERE IsActive = TRUE ORDER BY CASE WHEN Code = 'MAIN' THEN 0 ELSE 1 END LIMIT 1;",
            transaction: tx, cancellationToken: ct));

        if (centerId == Guid.Empty)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Service centre not found.", ct: ct);
            return;
        }

        try
        {
            var result = await _expenseService.CreateExpenseAsync(
                conn, tx,
                new CreateExpenseCommand(
                    centerId,
                    req.ExpenseDate ?? AccountsDateFilterHelper.TodayIst(),
                    req.CategoryId,
                    req.Description,
                    req.Amount,
                    req.PaymentMethod,
                    req.PaymentReference,
                    req.IdempotencyKey,
                    _currentUser.UserId),
                ct);

            await tx.CommitAsync(ct);
            await Send.ResponseAsync(result, result.IdempotentReplay ? StatusCodes.Status200OK : StatusCodes.Status201Created, ct);
        }
        catch (InvalidOperationException ex)
        {
            await tx.RollbackAsync(ct);
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, ex.Message, ct: ct);
        }
    }

    public class Request
    {
        public Guid? ServiceCenterId { get; set; }
        public DateOnly? ExpenseDate { get; set; }
        public Guid CategoryId { get; set; }
        public string Description { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public string PaymentMethod { get; set; } = "Cash";
        public string? PaymentReference { get; set; }
        public string? IdempotencyKey { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.CategoryId).NotEmpty();
            RuleFor(x => x.Description).NotEmpty().MaximumLength(500);
            RuleFor(x => x.Amount).GreaterThan(0m).LessThanOrEqualTo(CatalogueValidation.MaxMonetaryAmount);
            RuleFor(x => x.PaymentMethod)
                .Must(m => string.Equals(m?.Trim(), "Cash", StringComparison.OrdinalIgnoreCase) ||
                           string.Equals(m?.Trim(), "UPI", StringComparison.OrdinalIgnoreCase));
        }
    }
}
