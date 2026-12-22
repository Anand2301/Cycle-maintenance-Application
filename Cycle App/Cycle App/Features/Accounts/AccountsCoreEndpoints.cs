using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Accounts;
using FastEndpoints;

namespace CycleMaintenance.Features.Accounts;

public class GetAccountsDashboardEndpoint : Endpoint<AccountsFilterRequest, AccountsDashboardDto>
{
    private readonly IDbConnectionFactory _db;
    private readonly AccountsReportingService _reporting;

    public GetAccountsDashboardEndpoint(IDbConnectionFactory db, AccountsReportingService reporting)
    {
        _db = db;
        _reporting = reporting;
    }

    public override void Configure()
    {
        Get("/api/accounts/dashboard");
        Roles("Admin");
    }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, period) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        var result = await _reporting.GetDashboardAsync(conn, req.ServiceCenterId, fromDate, toDate, period, ct);
        await Send.OkAsync(result, ct);
    }
}

public class GetLedgerEndpoint : Endpoint<AccountsFilterRequest, LedgerReportDto>
{
    private readonly IDbConnectionFactory _db;
    private readonly AccountsReportingService _reporting;

    public GetLedgerEndpoint(IDbConnectionFactory db, AccountsReportingService reporting)
    {
        _db = db;
        _reporting = reporting;
    }

    public override void Configure()
    {
        Get("/api/accounts/ledger");
        Roles("Admin");
    }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        var page = Math.Max(1, req.Page ?? 1);
        var pageSize = Math.Clamp(req.PageSize ?? 50, 1, 200);

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        var result = await _reporting.GetLedgerAsync(conn, req.ServiceCenterId, req.AccountCode, fromDate, toDate, page, pageSize, ct);
        await Send.OkAsync(result, ct);
    }
}

public class GetTrialBalanceEndpoint : Endpoint<AccountsFilterRequest, TrialBalanceDto>
{
    private readonly IDbConnectionFactory _db;
    private readonly AccountsReportingService _reporting;

    public GetTrialBalanceEndpoint(IDbConnectionFactory db, AccountsReportingService reporting)
    {
        _db = db;
        _reporting = reporting;
    }

    public override void Configure()
    {
        Get("/api/accounts/trial-balance");
        Roles("Admin");
    }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        var result = await _reporting.GetTrialBalanceAsync(conn, req.ServiceCenterId, fromDate, toDate, ct);
        await Send.OkAsync(result, ct);
    }
}

public class GetProfitLossEndpoint : Endpoint<AccountsFilterRequest, ProfitLossDto>
{
    private readonly IDbConnectionFactory _db;
    private readonly AccountsReportingService _reporting;

    public GetProfitLossEndpoint(IDbConnectionFactory db, AccountsReportingService reporting)
    {
        _db = db;
        _reporting = reporting;
    }

    public override void Configure()
    {
        Get("/api/accounts/profit-loss");
        Roles("Admin");
    }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        var result = await _reporting.GetProfitLossAsync(conn, req.ServiceCenterId, fromDate, toDate, ct);
        await Send.OkAsync(result, ct);
    }
}

public class GetBalanceSheetEndpoint : Endpoint<AccountsFilterRequest, BalanceSheetDto>
{
    private readonly IDbConnectionFactory _db;
    private readonly AccountsReportingService _reporting;

    public GetBalanceSheetEndpoint(IDbConnectionFactory db, AccountsReportingService reporting)
    {
        _db = db;
        _reporting = reporting;
    }

    public override void Configure()
    {
        Get("/api/accounts/balance-sheet");
        Roles("Admin");
    }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, _, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        var result = await _reporting.GetBalanceSheetAsync(conn, req.ServiceCenterId, toDate, ct);
        await Send.OkAsync(result, ct);
    }
}

public class GetCashFlowEndpoint : Endpoint<AccountsFilterRequest, CashFlowDto>
{
    private readonly IDbConnectionFactory _db;
    private readonly AccountsReportingService _reporting;

    public GetCashFlowEndpoint(IDbConnectionFactory db, AccountsReportingService reporting)
    {
        _db = db;
        _reporting = reporting;
    }

    public override void Configure()
    {
        Get("/api/accounts/cash-flow");
        Roles("Admin");
    }

    public override async Task HandleAsync(AccountsFilterRequest req, CancellationToken ct)
    {
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        var result = await _reporting.GetCashFlowAsync(conn, req.ServiceCenterId, fromDate, toDate, ct);
        await Send.OkAsync(result, ct);
    }
}
