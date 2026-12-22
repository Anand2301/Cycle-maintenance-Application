using System.IO.Compression;
using System.Security;
using System.Text;

namespace CycleMaintenance.Services.Accounts;

public static class AccountsExportBuilder
{
    public static string SanitizeSpreadsheetCell(string? value)
    {
        if (string.IsNullOrEmpty(value)) return string.Empty;
        var trimmed = value.TrimStart();
        if (trimmed.Length > 0 && (trimmed[0] == '=' || trimmed[0] == '+' || trimmed[0] == '-' || trimmed[0] == '@' || trimmed[0] == '\t' || trimmed[0] == '\r'))
        {
            return "'" + value;
        }
        return value;
    }

    public static byte[] BuildXlsx(string sheetName, IReadOnlyList<string> headers, IReadOnlyList<IReadOnlyList<string>> rows)
    {
        var safeSheet = new string(sheetName.Where(c => char.IsLetterOrDigit(c) || c == ' ' || c == '_' || c == '-').ToArray());
        if (string.IsNullOrWhiteSpace(safeSheet)) safeSheet = "Report";
        if (safeSheet.Length > 31) safeSheet = safeSheet[..31];

        using var ms = new MemoryStream();
        using (var zip = new ZipArchive(ms, ZipArchiveMode.Create, leaveOpen: true))
        {
            WriteEntry(zip, "[Content_Types].xml", """
                <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
                <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
                  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
                  <Default Extension="xml" ContentType="application/xml"/>
                  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
                  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
                </Types>
                """);

            WriteEntry(zip, "_rels/.rels", """
                <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
                <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
                  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
                </Relationships>
                """);

            WriteEntry(zip, "xl/_rels/workbook.xml.rels", """
                <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
                <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
                  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
                </Relationships>
                """);

            WriteEntry(zip, "xl/workbook.xml", $"""
                <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
                <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
                  <sheets>
                    <sheet name="{SecurityElement.Escape(safeSheet)}" sheetId="1" r:id="rId1"/>
                  </sheets>
                </workbook>
                """);

            var sheetXml = new StringBuilder();
            sheetXml.Append("""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>""");
            sheetXml.Append("""<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>""");

            AppendRow(sheetXml, 1, headers);
            for (var r = 0; r < rows.Count; r++)
            {
                AppendRow(sheetXml, r + 2, rows[r]);
            }

            sheetXml.Append("</sheetData></worksheet>");
            WriteEntry(zip, "xl/worksheets/sheet1.xml", sheetXml.ToString());
        }

        return ms.ToArray();
    }

    private static void AppendRow(StringBuilder sb, int rowIndex, IReadOnlyList<string> cells)
    {
        sb.Append($"<row r=\"{rowIndex}\">");
        for (var c = 0; c < cells.Count; c++)
        {
            var colRef = ColumnName(c) + rowIndex;
            var safeVal = SecurityElement.Escape(SanitizeSpreadsheetCell(cells[c]));
            sb.Append($"<c r=\"{colRef}\" t=\"inlineStr\"><is><t>{safeVal}</t></is></c>");
        }
        sb.Append("</row>");
    }

    private static string ColumnName(int zeroBasedIndex)
    {
        var name = new StringBuilder();
        var n = zeroBasedIndex + 1;
        while (n > 0)
        {
            var rem = (n - 1) % 26;
            name.Insert(0, (char)('A' + rem));
            n = (n - 1) / 26;
        }
        return name.ToString();
    }

    private static void WriteEntry(ZipArchive zip, string path, string content)
    {
        var entry = zip.CreateEntry(path, CompressionLevel.Fastest);
        using var writer = new StreamWriter(entry.Open(), Encoding.UTF8);
        writer.Write(content);
    }

    public static byte[] BuildReportPdf(string title, string subtitle, IReadOnlyList<string> lines)
    {
        var allLines = new List<string> { title, subtitle, new string('-', 76) };
        allLines.AddRange(lines.Take(48));

        var content = new StringBuilder();
        content.AppendLine("BT");
        content.AppendLine("/F1 9 Tf");
        var y = 800;
        foreach (var line in allLines)
        {
            var clean = line.Length > 92 ? line[..92] : line;
            var escaped = clean
                .Replace("\\", "\\\\", StringComparison.Ordinal)
                .Replace("(", "\\(", StringComparison.Ordinal)
                .Replace(")", "\\)", StringComparison.Ordinal);
            content.AppendLine($"1 0 0 1 32 {y} Tm ({escaped}) Tj");
            y -= 14;
        }
        content.AppendLine("ET");

        var streamBytes = Encoding.ASCII.GetBytes(content.ToString());
        var objects = new List<string>
        {
            "1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n",
            "2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n",
            "3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >> endobj\n",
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
