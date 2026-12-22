using System.Globalization;
using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Accounts;
using FastEndpoints;

namespace CycleMaintenance.Features.Accounts;

public class ExportAccountsReportEndpoint : Endpoint<ExportAccountsReportEndpoint.Request>
{
    private static readonly HashSet<string> AllowedReports = new(StringComparer.OrdinalIgnoreCase)
    {
        "trial-balance", "profit-loss", "balance-sheet", "cash-flow"
    };

    private readonly IDbConnectionFactory _db;
    private readonly AccountsReportingService _reporting;

    public ExportAccountsReportEndpoint(IDbConnectionFactory db, AccountsReportingService reporting)
    {
        _db = db;
        _reporting = reporting;
    }

    public override void Configure()
    {
        Get("/api/accounts/export");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        var report = (req.Report ?? string.Empty).Trim().ToLowerInvariant();
        var format = (req.Format ?? "xlsx").Trim().ToLowerInvariant();

        if (!AllowedReports.Contains(report))
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Unsupported report type.", "report", ErrorCodes.ValidationError, "Invalid report.", ct);
            return;
        }
        if (format is not ("xlsx" or "pdf"))
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Format must be xlsx or pdf.", "format", ErrorCodes.ValidationError, "Invalid format.", ct);
            return;
        }

        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var (ok, fromDate, toDate, _) = await AccountsRequestHelper.ValidateAndResolveAsync(this, conn, req, ct);
        if (!ok) return;

        var headers = new List<string>();
        var rows = new List<IReadOnlyList<string>>();
        var pdfLines = new List<string>();

        if (report == "trial-balance")
        {
            var tb = await _reporting.GetTrialBalanceAsync(conn, req.ServiceCenterId, fromDate, toDate, ct);
            headers.AddRange(["Code", "Account", "Type", "Closing Debit", "Closing Credit"]);
            foreach (var r in tb.Rows)
            {
                rows.Add([r.Code, r.Name, r.AccountType, r.ClosingDebit.ToString("F2", CultureInfo.InvariantCulture), r.ClosingCredit.ToString("F2", CultureInfo.InvariantCulture)]);
                pdfLines.Add($"{r.Code,-6} {r.Name,-34} Dr {r.ClosingDebit,10:F2}  Cr {r.ClosingCredit,10:F2}");
            }
            rows.Add(["TOTAL", "", "", tb.TotalClosingDebit.ToString("F2", CultureInfo.InvariantCulture), tb.TotalClosingCredit.ToString("F2", CultureInfo.InvariantCulture)]);
            pdfLines.Add($"TOTAL  Dr {tb.TotalClosingDebit:F2} | Cr {tb.TotalClosingCredit:F2} | Balanced: {tb.IsBalanced}");
        }
        else if (report == "profit-loss")
        {
            var pl = await _reporting.GetProfitLossAsync(conn, req.ServiceCenterId, fromDate, toDate, ct);
            headers.AddRange(["Line Item", "Amount (INR)"]);
            rows.Add(["Service Revenue", pl.ServiceRevenue.ToString("F2", CultureInfo.InvariantCulture)]);
            rows.Add(["Parts Revenue", pl.PartsRevenue.ToString("F2", CultureInfo.InvariantCulture)]);
            rows.Add(["Total Revenue", pl.TotalRevenue.ToString("F2", CultureInfo.InvariantCulture)]);
            rows.Add(["COGS", pl.RecordedCogs?.ToString("F2", CultureInfo.InvariantCulture) ?? "BLOCKED (Unknown Cost)"]);
            rows.Add(["Operating Expenses", pl.TotalOperatingExpenses.ToString("F2", CultureInfo.InvariantCulture)]);
            rows.Add(["Gross Profit", pl.GrossProfit?.ToString("F2", CultureInfo.InvariantCulture) ?? "BLOCKED"]);
            rows.Add(["Net Profit", pl.NetProfit?.ToString("F2", CultureInfo.InvariantCulture) ?? "BLOCKED"]);
            foreach (var r in rows) pdfLines.Add($"{r[0],-30} {r[1]}");
        }
        else if (report == "balance-sheet")
        {
            var bs = await _reporting.GetBalanceSheetAsync(conn, req.ServiceCenterId, toDate, ct);
            headers.AddRange(["Section", "Code", "Account", "Amount (INR)"]);
            foreach (var a in bs.Assets) rows.Add(["Asset", a.Code, a.Name, a.Amount.ToString("F2", CultureInfo.InvariantCulture)]);
            foreach (var l in bs.Liabilities) rows.Add(["Liability", l.Code, l.Name, l.Amount.ToString("F2", CultureInfo.InvariantCulture)]);
            foreach (var e in bs.Equity) rows.Add(["Equity", e.Code, e.Name, e.Amount.ToString("F2", CultureInfo.InvariantCulture)]);
            pdfLines.Add($"Total Assets: {bs.TotalAssets:F2} | Liabilities+Equity: {bs.TotalLiabilities + bs.TotalEquity:F2}");
            pdfLines.Add(bs.BasisCaveat);
        }
        else if (report == "cash-flow")
        {
            var cf = await _reporting.GetCashFlowAsync(conn, req.ServiceCenterId, fromDate, toDate, ct);
            headers.AddRange(["Category", "Description", "Inflow", "Outflow"]);
            foreach (var m in cf.Movements)
            {
                rows.Add([m.Category, m.Description, m.Inflow.ToString("F2", CultureInfo.InvariantCulture), m.Outflow.ToString("F2", CultureInfo.InvariantCulture)]);
                pdfLines.Add($"{m.Description,-40} +{m.Inflow,9:F2} -{m.Outflow,9:F2}");
            }
            rows.Add(["Summary", "Net Cash/UPI Movement", cf.NetMovement.ToString("F2", CultureInfo.InvariantCulture), ""]);
            pdfLines.Add($"Opening: {cf.OpeningCashAndUpi:F2} | Net: {cf.NetMovement:F2} | Closing: {cf.ClosingCashAndUpi:F2}");
        }

        if (format == "xlsx")
        {
            var bytes = AccountsExportBuilder.BuildXlsx(report, headers, rows);
            await Send.BytesAsync(bytes, $"{report}-{fromDate:yyyyMMdd}-{toDate:yyyyMMdd}.xlsx",
                "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", cancellation: ct);
        }
        else
        {
            var bytes = AccountsExportBuilder.BuildReportPdf(
                $"Freewheel Factory - {report.ToUpperInvariant()}",
                $"Period: {fromDate:yyyy-MM-dd} to {toDate:yyyy-MM-dd} (IST)",
                pdfLines);
            await Send.BytesAsync(bytes, $"{report}-{fromDate:yyyyMMdd}-{toDate:yyyyMMdd}.pdf",
                "application/pdf", cancellation: ct);
        }
    }

    public class Request : AccountsFilterRequest
    {
        public string? Report { get; set; }
        public string? Format { get; set; }
    }
}
