using System.Globalization;
using System.Reflection;
using System.Text;

namespace CycleMaintenance.Services.Billing;

public static class WorkshopInvoicePdfBuilder
{
    public sealed record PdfInvoiceLine(
        string ItemType,
        string Description,
        int Quantity,
        decimal UnitPrice,
        decimal DiscountAmount,
        decimal TaxableValue,
        decimal TaxAmount,
        decimal TotalAmount,
        string? HsnSacCode = null,
        decimal GstRate = 0m,
        decimal CgstAmount = 0m,
        decimal SgstAmount = 0m,
        decimal IgstAmount = 0m);

    public sealed record PdfPaymentEntry(
        string PaymentMethod,
        decimal Amount,
        string PaymentStatus,
        DateTimeOffset PaidAt,
        string? TransactionReference = null,
        string? Notes = null);

    public sealed record PdfInvoiceData(
        string InvoiceNumber,
        string Status,
        DateTimeOffset Date,
        string ServiceCenterName,
        string ServiceCenterAddress,
        string ServiceCenterPhone,
        string CustomerName,
        string CustomerPhone,
        string? BicycleSnapshot,
        decimal SubTotal,
        decimal DiscountAmount,
        decimal TotalTaxAmount,
        decimal GrandTotal,
        decimal AdvanceAppliedAmount,
        decimal PaidAmount,
        decimal DueAmount,
        string? Notes,
        IReadOnlyList<PdfInvoiceLine> Items,
        string? CustomerEmail = null,
        string? CustomerAddress = null,
        string? CustomerGstin = null,
        string? ServiceCenterGstin = null,
        string? ServiceCenterStateCode = null,
        string? ServiceCenterEmail = null,
        string? TicketNumber = null,
        string? PaymentStatus = null,
        string? TaxMode = null,
        decimal TaxableAmount = 0m,
        decimal CgstAmount = 0m,
        decimal SgstAmount = 0m,
        decimal IgstAmount = 0m,
        IReadOnlyList<PdfPaymentEntry>? Payments = null);

    private const float PageW = 595.28f; // A4 portrait 210mm
    private const float PageH = 841.89f; // A4 portrait 297mm
    private const float MarginL = 37f;   // ~13mm
    private const float MarginR = 37f;
    private const float MarginTop = 36f;
    private const float MarginBot = 46f;
    private const float ContentW = PageW - MarginL - MarginR; // 521.28pt

    // FreeWheel Factory print-friendly palette (white background)
    private const string ColNavy = "0.059 0.090 0.165";      // #0F172A
    private const string ColSlate = "0.278 0.333 0.412";     // #475569
    private const string ColMuted = "0.450 0.502 0.576";     // #738093
    private const string ColBorder = "0.847 0.875 0.910";    // #D8DFE8
    private const string ColBorderLt = "0.910 0.929 0.953";  // #E8EDF3
    private const string ColBgLight = "0.961 0.969 0.980";   // #F5F7FA
    private const string ColBgAlt = "0.984 0.988 0.992";     // #FBFCFD
    private const string ColAccent = "0.910 0.314 0.000";    // #E85000 FreeWheel orange
    private const string ColGreen = "0.086 0.494 0.251";     // #167E40
    private const string ColGreenBg = "0.910 0.973 0.933";   // #E8F8EE
    private const string ColAmber = "0.690 0.380 0.000";     // #B06100
    private const string ColAmberBg = "1.000 0.961 0.890";   // #FFF5E3
    private const string ColRed = "0.753 0.110 0.110";       // #C01C1C
    private const string ColRedBg = "0.996 0.925 0.925";     // #FEECEC

    private static readonly Lazy<byte[]?> LogoJpegBytes = new(LoadEmbeddedLogo);

    private static readonly TimeZoneInfo IstZone = ResolveIstTimeZone();

    private static TimeZoneInfo ResolveIstTimeZone()
    {
        try { return TimeZoneInfo.FindSystemTimeZoneById("Asia/Kolkata"); }
        catch
        {
            try { return TimeZoneInfo.FindSystemTimeZoneById("India Standard Time"); }
            catch { return TimeZoneInfo.CreateCustomTimeZone("IST", TimeSpan.FromMinutes(330), "India Standard Time", "IST"); }
        }
    }

    private static byte[]? LoadEmbeddedLogo()
    {
        var asm = typeof(WorkshopInvoicePdfBuilder).Assembly;
        const string resName = "CycleMaintenance.Services.Billing.freewheel-invoice-logo.jpg";
        using var stream = asm.GetManifestResourceStream(resName);
        if (stream is null) return null;
        using var ms = new MemoryStream();
        stream.CopyTo(ms);
        return ms.ToArray();
    }

    private static readonly (float Width, string Label, char Align)[] ItemColumns =
    {
        (18f,  "#",           'C'),
        (155f, "Description", 'L'),
        (44f,  "HSN/SAC",     'C'),
        (24f,  "Qty",         'R'),
        (52f,  "Rate",        'R'),
        (44f,  "Disc.",       'R'),
        (54f,  "Taxable",     'R'),
        (32f,  "GST %",       'R'),
        (44f,  "GST Amt",     'R'),
        (54.28f, "Amount",    'R'),
    };

    public static byte[] BuildA4Pdf(PdfInvoiceData data)
    {
        var logo = LogoJpegBytes.Value;
        var hasLogo = logo is { Length: > 0 };
        var istDate = TimeZoneInfo.ConvertTime(data.Date, IstZone);
        var effectiveTaxable = data.TaxableAmount > 0m || data.SubTotal == 0m
            ? data.TaxableAmount
            : Math.Max(0m, data.SubTotal - data.DiscountAmount);
        var effectivePaymentStatus = ResolvePaymentStatus(data);
        var docTitle = !string.IsNullOrWhiteSpace(data.ServiceCenterGstin) && data.TotalTaxAmount > 0m
            ? "TAX INVOICE"
            : "INVOICE";

        var pages = new List<StringBuilder>();
        StringBuilder NewPage()
        {
            var sb = new StringBuilder(8192);
            pages.Add(sb);
            return sb;
        }

        var page = NewPage();
        var y = DrawFirstPageHeader(page, data, docTitle, effectivePaymentStatus, istDate, hasLogo);

        // Itemized table header
        y = DrawItemTableHeader(page, y);

        var serial = 0;
        foreach (var item in data.Items)
        {
            serial++;
            var descLines = WrapText(item.Description, 147f, 7.6f, false);
            var hasTypeTag = !string.IsNullOrWhiteSpace(item.ItemType);
            var rowH = Math.Max(20f, 8f + descLines.Count * 9.8f + (hasTypeTag ? 8f : 0f));

            if (y - rowH < MarginBot + 16f)
            {
                page = NewPage();
                y = DrawContinuationHeader(page, data, docTitle, hasLogo);
                y = DrawItemTableHeader(page, y);
            }

            if (serial % 2 == 0)
            {
                FillRect(page, MarginL, y - rowH, ContentW, rowH, ColBgAlt);
            }
            StrokeLine(page, MarginL, y - rowH, MarginL + ContentW, y - rowH, 0.4f, ColBorderLt);

            var cx = MarginL;
            var textTopY = y - 10.5f;

            // Col 0: #
            DrawCellText(page, serial.ToString(CultureInfo.InvariantCulture), cx, textTopY, ItemColumns[0].Width, 7.5f, false, ColMuted, 'C');
            cx += ItemColumns[0].Width;

            // Col 1: Description + ItemType sub-label
            var dy = textTopY;
            foreach (var dl in descLines)
            {
                DrawText(page, dl, cx + 4f, dy, 7.6f, false, ColNavy);
                dy -= 9.8f;
            }
            if (hasTypeTag)
            {
                DrawText(page, item.ItemType.ToUpperInvariant(), cx + 4f, dy + 1.5f, 5.8f, true, ColMuted);
            }
            cx += ItemColumns[1].Width;

            // Col 2: HSN/SAC
            DrawCellText(page, string.IsNullOrWhiteSpace(item.HsnSacCode) ? "-" : item.HsnSacCode!, cx, textTopY, ItemColumns[2].Width, 7.2f, false, ColSlate, 'C');
            cx += ItemColumns[2].Width;

            // Col 3: Qty
            DrawCellText(page, item.Quantity.ToString(CultureInfo.InvariantCulture), cx, textTopY, ItemColumns[3].Width, 7.5f, false, ColNavy, 'R');
            cx += ItemColumns[3].Width;

            // Col 4: Rate
            DrawCellText(page, FormatInr(item.UnitPrice), cx, textTopY, ItemColumns[4].Width, 7.4f, false, ColNavy, 'R');
            cx += ItemColumns[4].Width;

            // Col 5: Disc.
            DrawCellText(page, item.DiscountAmount > 0m ? FormatInr(item.DiscountAmount) : "-", cx, textTopY, ItemColumns[5].Width, 7.4f, false, item.DiscountAmount > 0m ? ColSlate : ColMuted, 'R');
            cx += ItemColumns[5].Width;

            // Col 6: Taxable
            DrawCellText(page, FormatInr(item.TaxableValue), cx, textTopY, ItemColumns[6].Width, 7.4f, false, ColNavy, 'R');
            cx += ItemColumns[6].Width;

            // Col 7: GST %
            var gstRateText = item.GstRate > 0m
                ? $"{item.GstRate.ToString("0.##", CultureInfo.InvariantCulture)}%"
                : (item.TaxAmount > 0m && item.TaxableValue > 0m
                    ? $"{Math.Round(item.TaxAmount * 100m / item.TaxableValue, 2).ToString("0.##", CultureInfo.InvariantCulture)}%"
                    : "0%");
            DrawCellText(page, gstRateText, cx, textTopY, ItemColumns[7].Width, 7.2f, false, ColSlate, 'R');
            cx += ItemColumns[7].Width;

            // Col 8: GST Amt
            DrawCellText(page, FormatInr(item.TaxAmount), cx, textTopY, ItemColumns[8].Width, 7.4f, false, ColNavy, 'R');
            cx += ItemColumns[8].Width;

            // Col 9: Amount
            DrawCellText(page, FormatInr(item.TotalAmount), cx, textTopY, ItemColumns[9].Width, 7.5f, true, ColNavy, 'R');

            y -= rowH;
        }

        // Bottom table rule
        StrokeLine(page, MarginL, y, MarginL + ContentW, y, 0.9f, ColNavy);
        y -= 14f;

        // Calculate bottom summary block height to keep it together
        var gstGroups = BuildGstSummary(data);
        var hasGstTable = gstGroups.Count > 0 && (data.TotalTaxAmount > 0m || gstGroups.Any(g => g.Rate > 0m));
        var payments = data.Payments ?? Array.Empty<PdfPaymentEntry>();
        var wordsText = AmountToIndianWords(data.GrandTotal);
        var wordsLines = WrapText(wordsText, 266f, 7.8f, true);
        var notesLines = string.IsNullOrWhiteSpace(data.Notes) ? new List<string>() : WrapText(data.Notes!, 266f, 7.2f, false);

        var leftH = 0f;
        if (hasGstTable) leftH += 34f + gstGroups.Count * 13f + 10f;
        leftH += 26f + wordsLines.Count * 10.5f + 10f;
        if (payments.Count > 0 || data.AdvanceAppliedAmount > 0m)
        {
            var payRows = payments.Count + (data.AdvanceAppliedAmount > 0m && payments.Count == 0 ? 1 : 0);
            leftH += 30f + Math.Max(1, payRows) * 13f + 10f;
        }
        if (notesLines.Count > 0) leftH += 18f + notesLines.Count * 9.5f + 6f;

        var rightH = 14f; // top padding
        rightH += 15f * 3; // Subtotal, Discount, Taxable
        if (data.CgstAmount > 0m) rightH += 14f;
        if (data.SgstAmount > 0m) rightH += 14f;
        if (data.IgstAmount > 0m) rightH += 14f;
        if (data.CgstAmount == 0m && data.SgstAmount == 0m && data.IgstAmount == 0m) rightH += 14f; // Total GST line
        else rightH += 14f; // Total GST line
        rightH += 28f; // Grand Total band
        if (data.AdvanceAppliedAmount > 0m) rightH += 14f;
        rightH += 15f; // Amount Paid
        rightH += 22f; // Balance Due band
        rightH += 10f;

        var sigH = 52f;
        var neededH = Math.Max(leftH, rightH) + sigH;

        if (y - neededH < MarginBot)
        {
            page = NewPage();
            y = DrawContinuationHeader(page, data, docTitle, hasLogo);
        }

        // Draw Left Column (GST summary, Amount in Words, Payments, Notes)
        var leftW = 282f;
        var rightX = MarginL + leftW + 16f;
        var rightW = ContentW - leftW - 16f;
        var ly = y;

        if (hasGstTable)
        {
            DrawText(page, "GST SUMMARY", MarginL, ly - 8f, 7f, true, ColSlate);
            ly -= 13f;
            FillRect(page, MarginL, ly - 14f, leftW, 14f, ColBgLight);
            StrokeRect(page, MarginL, ly - 14f, leftW, 14f, 0.5f, ColBorder);
            DrawCellText(page, "Rate",    MarginL + 0f,   ly - 10f, 38f, 6.5f, true, ColSlate, 'C');
            DrawCellText(page, "Taxable", MarginL + 38f,  ly - 10f, 54f, 6.5f, true, ColSlate, 'R');
            DrawCellText(page, "CGST",    MarginL + 92f,  ly - 10f, 47f, 6.5f, true, ColSlate, 'R');
            DrawCellText(page, "SGST",    MarginL + 139f, ly - 10f, 47f, 6.5f, true, ColSlate, 'R');
            DrawCellText(page, "IGST",    MarginL + 186f, ly - 10f, 44f, 6.5f, true, ColSlate, 'R');
            DrawCellText(page, "Total Tax", MarginL + 230f, ly - 10f, 52f, 6.5f, true, ColSlate, 'R');
            ly -= 14f;

            foreach (var g in gstGroups)
            {
                StrokeLine(page, MarginL, ly - 13f, MarginL + leftW, ly - 13f, 0.4f, ColBorderLt);
                DrawCellText(page, $"{g.Rate.ToString("0.##", CultureInfo.InvariantCulture)}%", MarginL + 0f, ly - 9.5f, 38f, 6.9f, false, ColNavy, 'C');
                DrawCellText(page, FormatInr(g.Taxable), MarginL + 38f,  ly - 9.5f, 54f, 6.9f, false, ColNavy, 'R');
                DrawCellText(page, g.Cgst > 0m ? FormatInr(g.Cgst) : "-", MarginL + 92f,  ly - 9.5f, 47f, 6.9f, false, ColSlate, 'R');
                DrawCellText(page, g.Sgst > 0m ? FormatInr(g.Sgst) : "-", MarginL + 139f, ly - 9.5f, 47f, 6.9f, false, ColSlate, 'R');
                DrawCellText(page, g.Igst > 0m ? FormatInr(g.Igst) : "-", MarginL + 186f, ly - 9.5f, 44f, 6.9f, false, ColSlate, 'R');
                DrawCellText(page, FormatInr(g.TotalTax), MarginL + 230f, ly - 9.5f, 52f, 6.9f, true, ColNavy, 'R');
                ly -= 13f;
            }
            StrokeRect(page, MarginL, ly, leftW, gstGroups.Count * 13f + 14f, 0.5f, ColBorder);
            ly -= 12f;
        }

        // Amount in words box
        var wordsBoxH = 20f + wordsLines.Count * 10.5f;
        FillRect(page, MarginL, ly - wordsBoxH, leftW, wordsBoxH, ColBgLight);
        StrokeRect(page, MarginL, ly - wordsBoxH, leftW, wordsBoxH, 0.5f, ColBorder);
        FillRect(page, MarginL, ly - wordsBoxH, 2.5f, wordsBoxH, ColAccent);
        DrawText(page, "AMOUNT IN WORDS", MarginL + 8f, ly - 10f, 6.4f, true, ColMuted);
        var wy = ly - 21f;
        foreach (var wl in wordsLines)
        {
            DrawText(page, wl, MarginL + 8f, wy, 7.6f, true, ColNavy);
            wy -= 10.5f;
        }
        ly -= wordsBoxH + 10f;

        // Payment history table
        if (payments.Count > 0 || data.AdvanceAppliedAmount > 0m)
        {
            DrawText(page, "PAYMENT DETAILS", MarginL, ly - 7f, 7f, true, ColSlate);
            ly -= 12f;
            FillRect(page, MarginL, ly - 13f, leftW, 13f, ColBgLight);
            DrawCellText(page, "Method",    MarginL + 2f,   ly - 9.5f, 54f, 6.4f, true, ColSlate, 'L');
            DrawCellText(page, "Date (IST)", MarginL + 56f, ly - 9.5f, 64f, 6.4f, true, ColSlate, 'L');
            DrawCellText(page, "Reference", MarginL + 120f, ly - 9.5f, 78f, 6.4f, true, ColSlate, 'L');
            DrawCellText(page, "Status",    MarginL + 198f, ly - 9.5f, 36f, 6.4f, true, ColSlate, 'C');
            DrawCellText(page, "Amount",    MarginL + 234f, ly - 9.5f, 46f, 6.4f, true, ColSlate, 'R');
            ly -= 13f;

            var rowCount = 0;
            if (data.AdvanceAppliedAmount > 0m && payments.Count == 0)
            {
                rowCount++;
                StrokeLine(page, MarginL, ly - 13f, MarginL + leftW, ly - 13f, 0.4f, ColBorderLt);
                DrawCellText(page, "Advance", MarginL + 2f, ly - 9.5f, 54f, 6.8f, false, ColNavy, 'L');
                DrawCellText(page, istDate.ToString("dd MMM yy", CultureInfo.InvariantCulture), MarginL + 56f, ly - 9.5f, 64f, 6.8f, false, ColSlate, 'L');
                DrawCellText(page, "Ticket Advance", MarginL + 120f, ly - 9.5f, 78f, 6.8f, false, ColSlate, 'L');
                DrawCellText(page, "Applied", MarginL + 198f, ly - 9.5f, 36f, 6.6f, false, ColGreen, 'C');
                DrawCellText(page, FormatInr(data.AdvanceAppliedAmount), MarginL + 234f, ly - 9.5f, 46f, 6.8f, true, ColNavy, 'R');
                ly -= 13f;
            }
            foreach (var pm in payments)
            {
                rowCount++;
                var pmIst = TimeZoneInfo.ConvertTime(pm.PaidAt, IstZone);
                var refTxt = string.IsNullOrWhiteSpace(pm.TransactionReference) ? "-" : pm.TransactionReference!;
                if (refTxt.Length > 18) refTxt = refTxt[..18];
                StrokeLine(page, MarginL, ly - 13f, MarginL + leftW, ly - 13f, 0.4f, ColBorderLt);
                DrawCellText(page, pm.PaymentMethod, MarginL + 2f, ly - 9.5f, 54f, 6.8f, false, ColNavy, 'L');
                DrawCellText(page, pmIst.ToString("dd MMM yy", CultureInfo.InvariantCulture), MarginL + 56f, ly - 9.5f, 64f, 6.8f, false, ColSlate, 'L');
                DrawCellText(page, refTxt, MarginL + 120f, ly - 9.5f, 78f, 6.6f, false, ColSlate, 'L');
                DrawCellText(page, pm.PaymentStatus, MarginL + 198f, ly - 9.5f, 36f, 6.5f, false, ColGreen, 'C');
                DrawCellText(page, FormatInr(pm.Amount), MarginL + 234f, ly - 9.5f, 46f, 6.8f, true, ColNavy, 'R');
                ly -= 13f;
            }
            StrokeRect(page, MarginL, ly, leftW, rowCount * 13f + 13f, 0.5f, ColBorder);
            ly -= 10f;
        }

        if (notesLines.Count > 0)
        {
            DrawText(page, "NOTES", MarginL, ly - 7f, 6.6f, true, ColMuted);
            ly -= 15f;
            foreach (var nl in notesLines)
            {
                DrawText(page, nl, MarginL, ly, 7.1f, false, ColSlate);
                ly -= 9.5f;
            }
        }

        // Draw Right Column (Financial Summary Card)
        var ry = y;
        void SummaryRow(string label, string value, bool bold = false, string? color = null)
        {
            DrawText(page, label, rightX + 10f, ry - 10f, 7.6f, bold, color ?? ColSlate);
            DrawRightText(page, value, rightX + rightW - 10f, ry - 10f, 7.8f, bold, color ?? ColNavy);
            ry -= 14.5f;
        }

        var boxTopY = y;
        ry -= 6f;
        SummaryRow("Gross Subtotal", $"INR {FormatInr(data.SubTotal)}");
        SummaryRow("Discount", data.DiscountAmount > 0m ? $"- INR {FormatInr(data.DiscountAmount)}" : "INR 0.00");
        StrokeLine(page, rightX + 8f, ry + 1.5f, rightX + rightW - 8f, ry + 1.5f, 0.4f, ColBorderLt);
        SummaryRow("Taxable Subtotal", $"INR {FormatInr(effectiveTaxable)}", true);

        if (data.CgstAmount > 0m) SummaryRow("CGST", $"INR {FormatInr(data.CgstAmount)}");
        if (data.SgstAmount > 0m) SummaryRow("SGST", $"INR {FormatInr(data.SgstAmount)}");
        if (data.IgstAmount > 0m) SummaryRow("IGST", $"INR {FormatInr(data.IgstAmount)}");
        SummaryRow("Total GST", $"INR {FormatInr(data.TotalTaxAmount)}");

        // Grand Total highlighted navy band
        ry -= 2f;
        FillRect(page, rightX, ry - 22f, rightW, 22f, ColNavy);
        DrawText(page, "GRAND TOTAL", rightX + 10f, ry - 14f, 8.2f, true, "1 1 1");
        DrawRightText(page, $"INR {FormatInr(data.GrandTotal)}", rightX + rightW - 10f, ry - 14f, 9.2f, true, "1 1 1");
        ry -= 26f;

        if (data.AdvanceAppliedAmount > 0m)
        {
            SummaryRow("Advance Applied", $"INR {FormatInr(data.AdvanceAppliedAmount)}", false, ColSlate);
        }
        SummaryRow("Amount Paid", $"INR {FormatInr(data.PaidAmount)}", true, ColGreen);

        // Balance Due band
        var dueBg = data.DueAmount > 0m ? ColAmberBg : ColGreenBg;
        var dueFg = data.DueAmount > 0m ? ColAmber : ColGreen;
        FillRect(page, rightX, ry - 20f, rightW, 20f, dueBg);
        DrawText(page, "BALANCE DUE", rightX + 10f, ry - 13f, 7.6f, true, dueFg);
        DrawRightText(page, $"INR {FormatInr(data.DueAmount)}", rightX + rightW - 10f, ry - 13f, 8.4f, true, dueFg);
        ry -= 20f;

        StrokeRect(page, rightX, ry, rightW, boxTopY - ry, 0.7f, ColBorder);

        // Authorized Signatory area at bottom of final page (above footer)
        var afterY = Math.Min(ly, ry) - 18f;
        var sigY = Math.Max(MarginBot + 8f, afterY - 38f);
        var sigX = PageW - MarginR - 175f;
        DrawCellText(page, $"For {Truncate(data.ServiceCenterName, 48)}", sigX - 45f, sigY + 34f, 220f, 7.2f, true, ColNavy, 'R');
        StrokeLine(page, sigX + 35f, sigY + 12f, sigX + 175f, sigY + 12f, 0.6f, ColBorder);
        DrawCellText(page, "Authorized Signatory", sigX, sigY + 2f, 175f, 6.6f, false, ColMuted, 'R');

        // Stamp consistent footers with Page X of Y on every page
        var totalPages = pages.Count;
        for (var i = 0; i < totalPages; i++)
        {
            DrawFooter(pages[i], i + 1, totalPages);
        }

        return AssemblePdfDocument(pages, hasLogo ? logo : null);
    }

    private static float DrawFirstPageHeader(
        StringBuilder sb,
        PdfInvoiceData data,
        string docTitle,
        string paymentStatus,
        DateTimeOffset istDate,
        bool hasLogo)
    {
        // Top thin brand accent bar (print-friendly!)
        FillRect(sb, MarginL, PageH - 22f, ContentW, 3.2f, ColAccent);

        var topY = PageH - 34f;
        var ly = topY;

        // Left: Logo + Workshop details
        if (hasLogo)
        {
            const float logoW = 162f;
            const float logoH = 31.5f; // exact 720:140 ratio
            sb.AppendFormat(CultureInfo.InvariantCulture, "q {0:F2} 0 0 {1:F2} {2:F2} {3:F2} cm /Im1 Do Q\n", logoW, logoH, MarginL, ly - logoH);
            ly -= logoH + 7f;
        }
        else
        {
            DrawText(sb, "FREEWHEEL FACTORY", MarginL, ly - 14f, 14f, true, ColNavy);
            ly -= 22f;
        }

        DrawText(sb, data.ServiceCenterName, MarginL, ly - 6f, 8.6f, true, ColNavy);
        ly -= 16f;
        foreach (var addrLine in WrapText(data.ServiceCenterAddress, 275f, 7.3f, false))
        {
            DrawText(sb, addrLine, MarginL, ly, 7.3f, false, ColSlate);
            ly -= 9.5f;
        }
        if (!string.IsNullOrWhiteSpace(data.ServiceCenterPhone))
        {
            DrawText(sb, $"Phone: {data.ServiceCenterPhone}", MarginL, ly, 7.3f, false, ColSlate);
            ly -= 9.5f;
        }
        if (!string.IsNullOrWhiteSpace(data.ServiceCenterEmail))
        {
            DrawText(sb, $"Email: {data.ServiceCenterEmail}", MarginL, ly, 7.3f, false, ColSlate);
            ly -= 9.5f;
        }
        if (!string.IsNullOrWhiteSpace(data.ServiceCenterGstin))
        {
            var gstLine = $"GSTIN: {data.ServiceCenterGstin}";
            if (!string.IsNullOrWhiteSpace(data.ServiceCenterStateCode))
                gstLine += $"  |  State Code: {data.ServiceCenterStateCode}";
            DrawText(sb, gstLine, MarginL, ly, 7.3f, true, ColNavy);
            ly -= 9.5f;
        }

        // Right: Document Title, Status Badge & Invoice Metadata
        var rx = PageW - MarginR;
        DrawRightText(sb, docTitle, rx, topY - 15f, 19f, true, ColNavy);

        var (badgeBg, badgeFg, badgeText) = GetStatusStyle(paymentStatus, data.Status);
        var badgeW = Math.Max(62f, EstimateTextWidth(badgeText, 7f, true) + 18f);
        var badgeY = topY - 37f;
        FillRect(sb, rx - badgeW, badgeY, badgeW, 14.5f, badgeBg);
        DrawCellText(sb, badgeText, rx - badgeW, badgeY + 4.4f, badgeW, 6.8f, true, badgeFg, 'C');

        var my = badgeY - 13f;
        void MetaRow(string k, string v, bool boldVal = false)
        {
            DrawRightText(sb, k, rx - 118f, my, 7.2f, false, ColMuted);
            DrawRightText(sb, v, rx, my, 7.5f, boldVal, ColNavy);
            my -= 11f;
        }
        MetaRow("Invoice No:", data.InvoiceNumber, true);
        MetaRow("Invoice Date:", istDate.ToString("dd MMM yyyy, hh:mm tt", CultureInfo.InvariantCulture) + " IST");
        if (!string.IsNullOrWhiteSpace(data.TicketNumber))
            MetaRow("Ticket Ref:", data.TicketNumber!, true);
        if (!string.IsNullOrWhiteSpace(data.TaxMode))
            MetaRow("Tax Mode:", data.TaxMode!);

        var y = Math.Min(ly, my) - 6f;
        StrokeLine(sb, MarginL, y, MarginL + ContentW, y, 0.8f, ColBorder);
        y -= 10f;

        // Customer & Bicycle Info Cards (two columns)
        var cardW = (ContentW - 12f) / 2f;
        var cx2 = MarginL + cardW + 12f;

        var custLines = new List<(string Text, bool Bold)>
        {
            (data.CustomerName, true),
            ($"Phone: {data.CustomerPhone}", false)
        };
        if (!string.IsNullOrWhiteSpace(data.CustomerEmail))
            custLines.Add(($"Email: {data.CustomerEmail}", false));
        if (!string.IsNullOrWhiteSpace(data.CustomerAddress))
        {
            foreach (var al in WrapText(data.CustomerAddress!, cardW - 20f, 7.3f, false))
                custLines.Add((al, false));
        }
        if (!string.IsNullOrWhiteSpace(data.CustomerGstin))
            custLines.Add(($"GSTIN: {data.CustomerGstin}", true));

        var bikeLines = ParseBicycleSnapshot(data.BicycleSnapshot, data.TicketNumber, cardW - 20f);
        var cardH = Math.Max(58f, 22f + Math.Max(custLines.Count, bikeLines.Count) * 10.2f);

        // Bill To card
        FillRect(sb, MarginL, y - cardH, cardW, cardH, ColBgLight);
        StrokeRect(sb, MarginL, y - cardH, cardW, cardH, 0.5f, ColBorder);
        FillRect(sb, MarginL, y - 2f, cardW, 2f, ColNavy);
        DrawText(sb, "BILL TO", MarginL + 10f, y - 13f, 6.7f, true, ColAccent);
        var cy = y - 25f;
        foreach (var (txt, bld) in custLines)
        {
            DrawText(sb, txt, MarginL + 10f, cy, bld ? 8.1f : 7.4f, bld, bld ? ColNavy : ColSlate);
            cy -= 10.2f;
        }

        // Bicycle card
        FillRect(sb, cx2, y - cardH, cardW, cardH, ColBgLight);
        StrokeRect(sb, cx2, y - cardH, cardW, cardH, 0.5f, ColBorder);
        FillRect(sb, cx2, y - 2f, cardW, 2f, ColNavy);
        DrawText(sb, "BICYCLE & SERVICE DETAILS", cx2 + 10f, y - 13f, 6.7f, true, ColAccent);
        var by = y - 25f;
        foreach (var (txt, bld) in bikeLines)
        {
            DrawText(sb, txt, cx2 + 10f, by, bld ? 7.8f : 7.4f, bld, bld ? ColNavy : ColSlate);
            by -= 10.2f;
        }

        return y - cardH - 12f;
    }

    private static float DrawContinuationHeader(StringBuilder sb, PdfInvoiceData data, string docTitle, bool hasLogo)
    {
        FillRect(sb, MarginL, PageH - 22f, ContentW, 2.5f, ColAccent);
        var topY = PageH - 36f;
        if (hasLogo)
        {
            sb.AppendFormat(CultureInfo.InvariantCulture, "q 105.00 0 0 20.42 {0:F2} {1:F2} cm /Im1 Do Q\n", MarginL, topY - 12f);
        }
        else
        {
            DrawText(sb, "FREEWHEEL FACTORY", MarginL, topY - 6f, 10f, true, ColNavy);
        }
        DrawRightText(sb, $"{docTitle}  |  {data.InvoiceNumber}  (Continued)", PageW - MarginR, topY - 5f, 8.2f, true, ColSlate);
        var y = topY - 18f;
        StrokeLine(sb, MarginL, y, MarginL + ContentW, y, 0.6f, ColBorder);
        return y - 10f;
    }

    private static float DrawItemTableHeader(StringBuilder sb, float y)
    {
        const float h = 20f;
        FillRect(sb, MarginL, y - h, ContentW, h, ColNavy);
        var cx = MarginL;
        foreach (var col in ItemColumns)
        {
            DrawCellText(sb, col.Label, cx, y - 12.8f, col.Width, 6.8f, true, "1 1 1", col.Align);
            cx += col.Width;
        }
        return y - h;
    }

    private static void DrawFooter(StringBuilder sb, int pageNum, int totalPages)
    {
        const float fy = 26f;
        StrokeLine(sb, MarginL, fy + 10f, MarginL + ContentW, fy + 10f, 0.5f, ColBorder);
        DrawText(sb, "Thank you for choosing FreeWheel Factory.  |  Precision - Performance - Progress", MarginL, fy, 6.5f, false, ColMuted);
        DrawCellText(sb, "Computer-generated invoice.", MarginL + 230f, fy, 120f, 6.5f, false, ColMuted, 'C');
        DrawRightText(sb, $"Page {pageNum} of {totalPages}", PageW - MarginR, fy, 6.7f, true, ColSlate);
    }

    private static List<(string Text, bool Bold)> ParseBicycleSnapshot(string? snapshot, string? ticketNumber, float maxWidth)
    {
        var result = new List<(string Text, bool Bold)>();
        if (!string.IsNullOrWhiteSpace(snapshot))
        {
            var trimmed = snapshot.Trim();
            foreach (var line in WrapText(trimmed, maxWidth, 7.6f, true))
            {
                result.Add((line, result.Count == 0));
            }
        }
        else
        {
            result.Add(("Not recorded on invoice snapshot", false));
        }

        if (!string.IsNullOrWhiteSpace(ticketNumber))
        {
            result.Add(($"Service Ticket: {ticketNumber}", false));
        }
        return result;
    }

    private static string ResolvePaymentStatus(PdfInvoiceData data)
    {
        if (!string.IsNullOrWhiteSpace(data.PaymentStatus)) return data.PaymentStatus!;
        if (string.Equals(data.Status, "Cancelled", StringComparison.OrdinalIgnoreCase)) return "Cancelled";
        if (string.Equals(data.Status, "Draft", StringComparison.OrdinalIgnoreCase)) return "Draft";
        if (data.DueAmount <= 0m && data.GrandTotal >= 0m) return "Paid";
        if (data.PaidAmount > 0m) return "PartiallyPaid";
        return "Unpaid";
    }

    private static (string Bg, string Fg, string Label) GetStatusStyle(string paymentStatus, string invoiceStatus)
    {
        if (string.Equals(invoiceStatus, "Cancelled", StringComparison.OrdinalIgnoreCase))
            return (ColRedBg, ColRed, "CANCELLED");
        if (string.Equals(invoiceStatus, "Draft", StringComparison.OrdinalIgnoreCase))
            return (ColBgLight, ColSlate, "DRAFT");
        return paymentStatus switch
        {
            "Paid" => (ColGreenBg, ColGreen, "PAID"),
            "PartiallyPaid" => (ColAmberBg, ColAmber, "PARTIALLY PAID"),
            "Refunded" => (ColRedBg, ColRed, "REFUNDED"),
            _ => (ColRedBg, ColRed, "UNPAID")
        };
    }

    private sealed record GstSummaryRow(decimal Rate, decimal Taxable, decimal Cgst, decimal Sgst, decimal Igst, decimal TotalTax);

    private static List<GstSummaryRow> BuildGstSummary(PdfInvoiceData data)
    {
        return data.Items
            .GroupBy(i =>
            {
                if (i.GstRate > 0m) return Math.Round(i.GstRate, 2);
                if (i.TaxAmount > 0m && i.TaxableValue > 0m) return Math.Round(i.TaxAmount * 100m / i.TaxableValue, 2);
                return 0m;
            })
            .OrderBy(g => g.Key)
            .Select(g =>
            {
                var taxable = g.Sum(x => x.TaxableValue);
                var cgst = g.Sum(x => x.CgstAmount);
                var sgst = g.Sum(x => x.SgstAmount);
                var igst = g.Sum(x => x.IgstAmount);
                var totalTax = g.Sum(x => x.TaxAmount);
                return new GstSummaryRow(g.Key, taxable, cgst, sgst, igst, totalTax);
            })
            .ToList();
    }

    private static string FormatInr(decimal value)
    {
        var nfi = (NumberFormatInfo)CultureInfo.InvariantCulture.NumberFormat.Clone();
        nfi.NumberGroupSizes = new[] { 3, 2 };
        nfi.NumberDecimalDigits = 2;
        return value.ToString("N", nfi);
    }

    public static string AmountToIndianWords(decimal amount)
    {
        var rounded = Math.Round(Math.Abs(amount), 2, MidpointRounding.AwayFromZero);
        var rupees = (long)Math.Floor(rounded);
        var paise = (int)Math.Round((rounded - rupees) * 100m, MidpointRounding.AwayFromZero);
        if (paise == 100) { rupees++; paise = 0; }

        var parts = new List<string>();
        if (rupees == 0 && paise == 0)
            return "INR Zero Rupees Only";

        if (rupees > 0)
        {
            parts.Add($"{NumberToIndianWords(rupees)} {(rupees == 1 ? "Rupee" : "Rupees")}");
        }
        if (paise > 0)
        {
            parts.Add($"{NumberToIndianWords(paise)} {(paise == 1 ? "Paisa" : "Paise")}");
        }
        return $"INR {string.Join(" and ", parts)} Only";
    }

    private static string NumberToIndianWords(long n)
    {
        if (n == 0) return "Zero";
        string[] ones = { "", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten",
            "Eleven", "Twelve", "Thirteen", "Fourteen", "Fifteen", "Sixteen", "Seventeen", "Eighteen", "Nineteen" };
        string[] tens = { "", "", "Twenty", "Thirty", "Forty", "Fifty", "Sixty", "Seventy", "Eighty", "Ninety" };

        string TwoDigits(int v) => v < 20 ? ones[v] : (v % 10 == 0 ? tens[v / 10] : $"{tens[v / 10]} {ones[v % 10]}");
        string ThreeDigits(int v)
        {
            var h = v / 100;
            var r = v % 100;
            if (h > 0 && r > 0) return $"{ones[h]} Hundred {TwoDigits(r)}";
            if (h > 0) return $"{ones[h]} Hundred";
            return TwoDigits(r);
        }

        var parts = new List<string>();
        var crore = n / 10_000_000; n %= 10_000_000;
        var lakh = n / 100_000; n %= 100_000;
        var thousand = n / 1_000; n %= 1_000;
        var rest = (int)n;

        if (crore > 0) parts.Add($"{NumberToIndianWords(crore)} Crore");
        if (lakh > 0) parts.Add($"{TwoDigits((int)lakh)} Lakh");
        if (thousand > 0) parts.Add($"{TwoDigits((int)thousand)} Thousand");
        if (rest > 0) parts.Add(ThreeDigits(rest));
        return string.Join(" ", parts);
    }

    // ---------------- Thermal 80mm Receipt (PRESERVED) ----------------

    public static byte[] BuildThermalPdf(PdfInvoiceData data)
    {
        var lines = new List<string>
        {
            data.ServiceCenterName,
            "ORDINARY RECEIPT",
            $"Inv: {data.InvoiceNumber}",
            $"Date: {data.Date:yyyy-MM-dd HH:mm}",
            $"Cust: {data.CustomerName}",
            $"Tel: {data.CustomerPhone}",
            "--------------------------------"
        };

        foreach (var item in data.Items)
        {
            var desc = item.Description.Length > 20 ? item.Description[..20] : item.Description;
            lines.Add(string.Format(CultureInfo.InvariantCulture, "{0} x{1}  {2:F2}", desc, item.Quantity, item.TotalAmount));
        }

        lines.Add("--------------------------------");
        lines.Add(string.Format(CultureInfo.InvariantCulture, "TOTAL:   INR {0:F2}", data.GrandTotal));
        lines.Add(string.Format(CultureInfo.InvariantCulture, "PAID:    INR {0:F2}", data.PaidAmount));
        lines.Add(string.Format(CultureInfo.InvariantCulture, "BALANCE: INR {0:F2}", data.DueAmount));
        lines.Add("Thank you!");

        var height = Math.Max(320, 60 + lines.Count * 12);
        return RenderSimplePdf(226, height, 10, height - 20, 8, 11, lines);
    }

    private static byte[] RenderSimplePdf(
        int pageWidth,
        int pageHeight,
        int marginLeft,
        int startY,
        int fontSize,
        int lineHeight,
        IReadOnlyList<string> lines)
    {
        var content = new StringBuilder();
        content.AppendLine("BT");
        content.AppendLine($"/F1 {fontSize} Tf");
        var y = startY;
        foreach (var line in lines)
        {
            var escaped = EscapePdf(SanitizeAscii(line));
            content.AppendLine($"1 0 0 1 {marginLeft} {y} Tm ({escaped}) Tj");
            y -= lineHeight;
        }
        content.AppendLine("ET");

        var streamBytes = Encoding.ASCII.GetBytes(content.ToString());
        var objects = new List<string>
        {
            "1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n",
            "2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n",
            $"3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 {pageWidth} {pageHeight}] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >> endobj\n",
            $"4 0 obj << /Length {streamBytes.Length} >>\nstream\n{content}endstream\nendobj\n",
            "5 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Courier >> endobj\n"
        };

        var pdf = new StringBuilder();
        pdf.Append("%PDF-1.4\n");
        var offsets = new List<int> { 0 };
        foreach (var obj in objects)
        {
            offsets.Add(Encoding.ASCII.GetByteCount(pdf.ToString()));
            pdf.Append(obj);
        }

        var xrefOffset = Encoding.ASCII.GetByteCount(pdf.ToString());
        pdf.Append($"xref\n0 {objects.Count + 1}\n");
        pdf.Append("0000000000 65535 f \n");
        for (var i = 1; i <= objects.Count; i++)
        {
            pdf.Append($"{offsets[i]:D10} 00000 n \n");
        }
        pdf.Append($"trailer << /Size {objects.Count + 1} /Root 1 0 R >>\nstartxref\n{xrefOffset}\n%%EOF\n");

        return Encoding.ASCII.GetBytes(pdf.ToString());
    }

    // ---------------- Low-level PDF vector drawing primitives ----------------

    private static byte[] AssemblePdfDocument(IReadOnlyList<StringBuilder> pages, byte[]? logoJpeg)
    {
        var objects = new List<byte[]>();
        int AddObj(byte[] body) { objects.Add(body); return objects.Count; }
        int AddAsciiObj(string s) => AddObj(Encoding.ASCII.GetBytes(s));

        var catalogId = AddAsciiObj(string.Empty); // placeholder 1
        var pagesId = AddAsciiObj(string.Empty);   // placeholder 2
        var fontRegId = AddAsciiObj("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>");
        var fontBoldId = AddAsciiObj("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>");

        var imageId = 0;
        if (logoJpeg is { Length: > 0 })
        {
            var imgHeader = Encoding.ASCII.GetBytes($"<< /Type /XObject /Subtype /Image /Width 720 /Height 140 /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length {logoJpeg.Length} >>\nstream\n");
            var imgFooter = Encoding.ASCII.GetBytes("\nendstream");
            var combined = new byte[imgHeader.Length + logoJpeg.Length + imgFooter.Length];
            Buffer.BlockCopy(imgHeader, 0, combined, 0, imgHeader.Length);
            Buffer.BlockCopy(logoJpeg, 0, combined, imgHeader.Length, logoJpeg.Length);
            Buffer.BlockCopy(imgFooter, 0, combined, imgHeader.Length + logoJpeg.Length, imgFooter.Length);
            imageId = AddObj(combined);
        }

        var resources = imageId > 0
            ? $"<< /Font << /F1 {fontRegId} 0 R /F2 {fontBoldId} 0 R >> /XObject << /Im1 {imageId} 0 R >> >>"
            : $"<< /Font << /F1 {fontRegId} 0 R /F2 {fontBoldId} 0 R >> >>";

        var pageIds = new List<int>();
        foreach (var pg in pages)
        {
            var contentBytes = Encoding.ASCII.GetBytes(pg.ToString());
            var hdr = Encoding.ASCII.GetBytes($"<< /Length {contentBytes.Length} >>\nstream\n");
            var ftr = Encoding.ASCII.GetBytes("endstream");
            var cObj = new byte[hdr.Length + contentBytes.Length + ftr.Length];
            Buffer.BlockCopy(hdr, 0, cObj, 0, hdr.Length);
            Buffer.BlockCopy(contentBytes, 0, cObj, hdr.Length, contentBytes.Length);
            Buffer.BlockCopy(ftr, 0, cObj, hdr.Length + contentBytes.Length, ftr.Length);
            var contentId = AddObj(cObj);

            var pageId = AddAsciiObj($"<< /Type /Page /Parent {pagesId} 0 R /MediaBox [0 0 {PageW:F2} {PageH:F2}] /Contents {contentId} 0 R /Resources {resources} >>");
            pageIds.Add(pageId);
        }

        objects[catalogId - 1] = Encoding.ASCII.GetBytes($"<< /Type /Catalog /Pages {pagesId} 0 R >>");
        var kids = string.Join(" ", pageIds.Select(id => $"{id} 0 R"));
        objects[pagesId - 1] = Encoding.ASCII.GetBytes($"<< /Type /Pages /Kids [{kids}] /Count {pageIds.Count} >>");

        using var ms = new MemoryStream(16384);
        var header = Encoding.ASCII.GetBytes("%PDF-1.4\n");
        ms.Write(header);
        ms.Write(new byte[] { (byte)'%', 0xE2, 0xE3, 0xCF, 0xD3, (byte)'\n' });

        var offsets = new List<long> { 0 };
        for (var i = 0; i < objects.Count; i++)
        {
            offsets.Add(ms.Position);
            var objStart = Encoding.ASCII.GetBytes($"{i + 1} 0 obj\n");
            ms.Write(objStart);
            ms.Write(objects[i]);
            ms.Write(Encoding.ASCII.GetBytes("\nendobj\n"));
        }

        var xrefPos = ms.Position;
        var xref = new StringBuilder();
        xref.Append($"xref\n0 {objects.Count + 1}\n");
        xref.Append("0000000000 65535 f \n");
        for (var i = 1; i <= objects.Count; i++)
        {
            xref.Append($"{offsets[i]:D10} 00000 n \n");
        }
        xref.Append($"trailer << /Size {objects.Count + 1} /Root {catalogId} 0 R >>\nstartxref\n{xrefPos}\n%%EOF\n");
        ms.Write(Encoding.ASCII.GetBytes(xref.ToString()));

        return ms.ToArray();
    }

    private static void FillRect(StringBuilder sb, float x, float y, float w, float h, string rgb) =>
        sb.AppendFormat(CultureInfo.InvariantCulture, "q {0} rg {1:F2} {2:F2} {3:F2} {4:F2} re f Q\n", rgb, x, y, w, h);

    private static void StrokeRect(StringBuilder sb, float x, float y, float w, float h, float lw, string rgb) =>
        sb.AppendFormat(CultureInfo.InvariantCulture, "q {0} RG {1:F2} w {2:F2} {3:F2} {4:F2} {5:F2} re S Q\n", rgb, lw, x, y, w, h);

    private static void StrokeLine(StringBuilder sb, float x1, float y1, float x2, float y2, float lw, string rgb) =>
        sb.AppendFormat(CultureInfo.InvariantCulture, "q {0} RG {1:F2} w {2:F2} {3:F2} m {4:F2} {5:F2} l S Q\n", rgb, lw, x1, y1, x2, y2);

    private static void DrawText(StringBuilder sb, string text, float x, float y, float size, bool bold, string rgb)
    {
        var font = bold ? "/F2" : "/F1";
        var safe = EscapePdf(SanitizeAscii(text));
        sb.AppendFormat(CultureInfo.InvariantCulture, "BT {0} rg {1} {2:F2} Tf 1 0 0 1 {3:F2} {4:F2} Tm ({5}) Tj ET\n", rgb, font, size, x, y, safe);
    }

    private static void DrawRightText(StringBuilder sb, string text, float rightX, float y, float size, bool bold, string rgb)
    {
        var w = EstimateTextWidth(text, size, bold);
        DrawText(sb, text, rightX - w, y, size, bold, rgb);
    }

    private static void DrawCellText(StringBuilder sb, string text, float x, float y, float colW, float size, bool bold, string rgb, char align)
    {
        var w = EstimateTextWidth(text, size, bold);
        var tx = align switch
        {
            'R' => x + colW - w - 3f,
            'C' => x + (colW - w) / 2f,
            _ => x + 3f
        };
        DrawText(sb, text, tx, y, size, bold, rgb);
    }

    private static List<string> WrapText(string text, float maxWidth, float fontSize, bool bold)
    {
        var result = new List<string>();
        if (string.IsNullOrWhiteSpace(text)) return result;

        foreach (var paragraph in text.Replace("\r\n", "\n", StringComparison.Ordinal).Split('\n'))
        {
            var words = paragraph.Split(' ', StringSplitOptions.RemoveEmptyEntries);
            if (words.Length == 0) continue;

            var line = words[0];
            for (var i = 1; i < words.Length; i++)
            {
                var candidate = line + " " + words[i];
                if (EstimateTextWidth(candidate, fontSize, bold) <= maxWidth)
                {
                    line = candidate;
                }
                else
                {
                    result.Add(line);
                    line = words[i];
                }
            }
            // Handle very long unbroken word
            while (EstimateTextWidth(line, fontSize, bold) > maxWidth && line.Length > 6)
            {
                var split = Math.Max(4, (int)(line.Length * maxWidth / EstimateTextWidth(line, fontSize, bold)) - 1);
                result.Add(line[..split]);
                line = line[split..];
            }
            result.Add(line);
        }
        return result;
    }

    private static float EstimateTextWidth(string text, float fontSize, bool bold)
    {
        var total = 0f;
        foreach (var ch in text)
        {
            total += ch switch
            {
                'i' or 'l' or 'I' or '.' or ',' or ':' or ';' or '!' or '|' or '\'' => 0.27f,
                'f' or 'j' or 'r' or 't' or '(' or ')' or '-' or ' ' => 0.31f,
                'm' or 'w' or 'M' or 'W' => 0.78f,
                >= 'A' and <= 'Z' => 0.66f,
                >= '0' and <= '9' => 0.56f,
                _ => 0.52f
            };
        }
        return total * fontSize * (bold ? 1.06f : 1.0f);
    }

    private static string Truncate(string s, int max) => s.Length <= max ? s : s[..(max - 1)] + ".";

    private static string SanitizeAscii(string input)
    {
        if (string.IsNullOrEmpty(input)) return string.Empty;
        var sb = new StringBuilder(input.Length);
        foreach (var ch in input)
        {
            if (ch == '\u20B9') { sb.Append("INR "); continue; }
            if (ch == '\u2013' || ch == '\u2014') { sb.Append('-'); continue; }
            if (ch == '\u2018' || ch == '\u2019') { sb.Append('\''); continue; }
            if (ch == '\u201C' || ch == '\u201D') { sb.Append('"'); continue; }
            if (ch == '\u00B7' || ch == '\u2022') { sb.Append('|'); continue; }
            if (ch >= 32 && ch <= 126) sb.Append(ch);
            else if (ch == '\t' || ch == '\n' || ch == '\r') sb.Append(' ');
        }
        return sb.ToString();
    }

    private static string EscapePdf(string s) => s
        .Replace("\\", "\\\\", StringComparison.Ordinal)
        .Replace("(", "\\(", StringComparison.Ordinal)
        .Replace(")", "\\)", StringComparison.Ordinal);
}
