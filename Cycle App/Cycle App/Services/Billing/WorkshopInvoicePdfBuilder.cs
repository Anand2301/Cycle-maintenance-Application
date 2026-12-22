using System.Globalization;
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
        decimal TotalAmount);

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
        IReadOnlyList<PdfInvoiceLine> Items);

    public static byte[] BuildA4Pdf(PdfInvoiceData data)
    {
        var lines = new List<string>
        {
            $"{data.ServiceCenterName} - ORDINARY INVOICE / RECEIPT",
            $"Address: {data.ServiceCenterAddress} | Phone: {data.ServiceCenterPhone}",
            $"------------------------------------------------------------------------",
            $"Invoice #: {data.InvoiceNumber}   Status: {data.Status}   Date: {data.Date:yyyy-MM-dd}",
            $"Customer: {data.CustomerName} ({data.CustomerPhone})",
            $"Bicycle: {data.BicycleSnapshot ?? "N/A"}",
            $"------------------------------------------------------------------------",
            $"Item                               Qty   Rate     Tax      Total"
        };

        foreach (var item in data.Items)
        {
            var desc = item.Description.Length > 32 ? item.Description[..32] : item.Description;
            lines.Add(string.Format(
                CultureInfo.InvariantCulture,
                "{0,-33} {1,4} {2,8:F2} {3,7:F2} {4,9:F2}",
                desc, item.Quantity, item.UnitPrice, item.TaxAmount, item.TotalAmount));
        }

        lines.Add("------------------------------------------------------------------------");
        lines.Add(string.Format(CultureInfo.InvariantCulture, "Subtotal:        INR {0,10:F2}", data.SubTotal));
        lines.Add(string.Format(CultureInfo.InvariantCulture, "Discount:        INR {0,10:F2}", data.DiscountAmount));
        lines.Add(string.Format(CultureInfo.InvariantCulture, "Provisional Tax: INR {0,10:F2}", data.TotalTaxAmount));
        lines.Add(string.Format(CultureInfo.InvariantCulture, "Grand Total:     INR {0,10:F2}", data.GrandTotal));
        lines.Add(string.Format(CultureInfo.InvariantCulture, "Advance Applied: INR {0,10:F2}", data.AdvanceAppliedAmount));
        lines.Add(string.Format(CultureInfo.InvariantCulture, "Total Paid:      INR {0,10:F2}", data.PaidAmount));
        lines.Add(string.Format(CultureInfo.InvariantCulture, "Balance Due:     INR {0,10:F2}", data.DueAmount));

        if (!string.IsNullOrWhiteSpace(data.Notes))
        {
            lines.Add($"Notes: {data.Notes}");
        }

        lines.Add("Thank you for servicing with us.");
        return RenderSimplePdf(595, 842, 36, 800, 10, 15, lines);
    }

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
            var escaped = line
                .Replace("\\", "\\\\", StringComparison.Ordinal)
                .Replace("(", "\\(", StringComparison.Ordinal)
                .Replace(")", "\\)", StringComparison.Ordinal);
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
}
