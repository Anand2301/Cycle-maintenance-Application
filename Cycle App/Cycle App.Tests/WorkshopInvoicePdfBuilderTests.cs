using System.Text;
using CycleMaintenance.Services.Billing;

namespace Cycle_App.Tests;

public class WorkshopInvoicePdfBuilderTests
{
    [Theory]
    [InlineData(0, "INR Zero Rupees Only")]
    [InlineData(1, "INR One Rupee Only")]
    [InlineData(1150, "INR One Thousand One Hundred Fifty Rupees Only")]
    [InlineData(12345.50, "INR Twelve Thousand Three Hundred Forty Five Rupees and Fifty Paise Only")]
    [InlineData(235000.01, "INR Two Lakh Thirty Five Thousand Rupees and One Paisa Only")]
    [InlineData(12543210.75, "INR One Crore Twenty Five Lakh Forty Three Thousand Two Hundred Ten Rupees and Seventy Five Paise Only")]
    public void AmountToIndianWords_FormatsCorrectly(decimal amount, string expected)
    {
        Assert.Equal(expected, WorkshopInvoicePdfBuilder.AmountToIndianWords(amount));
    }

    [Theory]
    [InlineData(1, 1)]
    [InlineData(5, 1)]
    [InlineData(15, 1)]
    [InlineData(30, 2)]
    [InlineData(50, 3)]
    public void BuildA4Pdf_MultiPageScalesCleanly_WithRepeatedHeadersAndPageNumbers(int itemCount, int minPages)
    {
        var items = Enumerable.Range(1, itemCount).Select(i => new WorkshopInvoicePdfBuilder.PdfInvoiceLine(
            i % 2 == 0 ? "Part" : "Service",
            i % 5 == 0
                ? $"Comprehensive hydraulic brake bleed, rotor truing, caliper alignment and pad glazing check (Long Description #{i})"
                : $"Component / Workshop Service Line #{i}",
            i % 3 + 1,
            250m + i * 10m,
            i % 4 == 0 ? 25m : 0m,
            (250m + i * 10m) * (i % 3 + 1) - (i % 4 == 0 ? 25m : 0m),
            Math.Round(((250m + i * 10m) * (i % 3 + 1) - (i % 4 == 0 ? 25m : 0m)) * 0.18m, 2),
            Math.Round(((250m + i * 10m) * (i % 3 + 1) - (i % 4 == 0 ? 25m : 0m)) * 1.18m, 2),
            HsnSacCode: i % 2 == 0 ? "8714" : "9987",
            GstRate: 18m,
            CgstAmount: Math.Round(((250m + i * 10m) * (i % 3 + 1) - (i % 4 == 0 ? 25m : 0m)) * 0.09m, 2),
            SgstAmount: Math.Round(((250m + i * 10m) * (i % 3 + 1) - (i % 4 == 0 ? 25m : 0m)) * 0.09m, 2))).ToList();

        var subTotal = items.Sum(x => x.UnitPrice * x.Quantity);
        var discount = items.Sum(x => x.DiscountAmount);
        var taxable = items.Sum(x => x.TaxableValue);
        var cgst = items.Sum(x => x.CgstAmount);
        var sgst = items.Sum(x => x.SgstAmount);
        var totalTax = cgst + sgst;
        var grandTotal = taxable + totalTax;

        var data = new WorkshopInvoicePdfBuilder.PdfInvoiceData(
            $"FWF-2026-{itemCount:D4}",
            "PartiallyPaid",
            new DateTimeOffset(2026, 12, 31, 10, 30, 0, TimeSpan.Zero),
            "FreeWheel Factory - Coimbatore Main",
            "Avinashi Road, Peelamedu, Coimbatore, Tamil Nadu 641004",
            "+91 81225 62803",
            "Arjun Kumar",
            "+91 98765 43210",
            "Trek Emonda SL 6 | Carbon Road | SN: WTU1234567",
            subTotal,
            discount,
            totalTax,
            grandTotal,
            1000m,
            2500m,
            grandTotal - 2500m,
            "Sample test invoice for layout verification. No real customer billing.",
            items,
            CustomerEmail: "arjun.example@local.test",
            CustomerAddress: "14 Race Course Road, Coimbatore 641018",
            CustomerGstin: "33ABCDE1234F1Z5",
            ServiceCenterGstin: "33AABCF1234D1Z9",
            ServiceCenterStateCode: "33",
            TicketNumber: $"TKT-2026-{itemCount:D4}",
            PaymentStatus: "PartiallyPaid",
            TaxMode: "Exclusive",
            TaxableAmount: taxable,
            CgstAmount: cgst,
            SgstAmount: sgst,
            Payments: new[]
            {
                new WorkshopInvoicePdfBuilder.PdfPaymentEntry("UPI", 1000m, "Paid", new DateTimeOffset(2026, 12, 30, 6, 0, 0, TimeSpan.Zero), "UTR-ADV-202601"),
                new WorkshopInvoicePdfBuilder.PdfPaymentEntry("Card", 1500m, "Paid", new DateTimeOffset(2026, 12, 31, 10, 45, 0, TimeSpan.Zero), "TXN-POS-883421")
            });

        var bytes = WorkshopInvoicePdfBuilder.BuildA4Pdf(data);
        var text = Encoding.ASCII.GetString(bytes);

        Assert.StartsWith("%PDF-1.4", text);
        Assert.Contains("/XObject << /Im1", text); // embedded logo present
        Assert.Contains("TAX INVOICE", text);
        Assert.Contains("GST SUMMARY", text);
        Assert.Contains("PAYMENT DETAILS", text);
        Assert.Contains("AMOUNT IN WORDS", text);
        Assert.Contains($"Page 1 of ", text);
        Assert.DoesNotContain("UnitCostSnapshot", text);
        Assert.DoesNotContain("CostValuationStatus", text);

        // Verify actual page count >= minPages
        var countMarker = $"/Count {minPages}";
        var hasExpectedPages = Enumerable.Range(minPages, 5).Any(p => text.Contains($"/Count {p}"));
        Assert.True(hasExpectedPages, $"Expected at least {minPages} pages for {itemCount} items (checked {countMarker}).");
    }

    [Fact]
    public void BuildA4Pdf_CoversScenarios_AndExportsSamples()
    {
        var outDir = "/Users/shyamsv/.gemini/antigravity/brain/ab30146d-5ed0-48fa-b76b-3acbfffc3c48/scratch";
        Directory.CreateDirectory(outDir);

        // 1. Standard Single-Page Mixed Service + Parts (multiple GST rates, discounted, multiple payments, fully paid)
        var singleItems = new[]
        {
            new WorkshopInvoicePdfBuilder.PdfInvoiceLine("Service", "Complete Drivetrain Degrease, Tune-up & Indexing", 1, 1200m, 100m, 1100m, 198m, 1298m, "998729", 18m, 99m, 99m, 0m),
            new WorkshopInvoicePdfBuilder.PdfInvoiceLine("Part", "Shimano 105 CN-HG601 11-Speed Chain (116L)", 1, 2400m, 0m, 2400m, 288m, 2688m, "871499", 12m, 144m, 144m, 0m),
            new WorkshopInvoicePdfBuilder.PdfInvoiceLine("Part", "Hydraulic Brake Mineral Oil Bleed Kit Consumable", 2, 350m, 50m, 650m, 117m, 767m, "271019", 18m, 58.50m, 58.50m, 0m),
            new WorkshopInvoicePdfBuilder.PdfInvoiceLine("Service", "Wheel Truing & Spoke Tension Balancing (Front & Rear)", 1, 800m, 0m, 800m, 144m, 944m, "998729", 18m, 72m, 72m, 0m),
            new WorkshopInvoicePdfBuilder.PdfInvoiceLine("Part", "Tubeless Rim Tape & Presta Valve Stem Set", 1, 600m, 0m, 600m, 30m, 630m, "401320", 5m, 15m, 15m, 0m),
        };
        var singleData = new WorkshopInvoicePdfBuilder.PdfInvoiceData(
            "MAIN-2026-0042",
            "Paid",
            new DateTimeOffset(2026, 12, 31, 9, 15, 0, TimeSpan.Zero),
            "FreeWheel Factory - Main Workshop",
            "Peelamedu, Coimbatore, Tamil Nadu",
            "+91 81225 62803",
            "Karthik Subramanian",
            "+91 98400 11223",
            "Specialized Tarmac SL7 | Road | SN: WSBC0042991",
            5700m, 150m, 777m, 6327m, 2000m, 6327m, 0m,
            "Sample single-page A4 invoice (synthetic test data for visual review).",
            singleItems,
            CustomerEmail: "karthik@example.test",
            CustomerAddress: "24 Brookefields Layout, Coimbatore 641001",
            TicketNumber: "TKT-2026-0198",
            PaymentStatus: "Paid",
            TaxMode: "Exclusive",
            TaxableAmount: 5550m,
            CgstAmount: 388.50m,
            SgstAmount: 388.50m,
            Payments: new[]
            {
                new WorkshopInvoicePdfBuilder.PdfPaymentEntry("UPI", 2000m, "Paid", new DateTimeOffset(2026, 12, 30, 5, 30, 0, TimeSpan.Zero), "UTR-20261230-001"),
                new WorkshopInvoicePdfBuilder.PdfPaymentEntry("Cash", 4327m, "Paid", new DateTimeOffset(2026, 12, 31, 9, 30, 0, TimeSpan.Zero), "CSH-MAIN-0042")
            });

        var singleBytes = WorkshopInvoicePdfBuilder.BuildA4Pdf(singleData);
        File.WriteAllBytes(Path.Combine(outDir, "FreeWheel-Factory-Sample-SinglePage-Invoice.pdf"), singleBytes);

        // 2. Multi-Page Sample (32 items, interstate IGST, partially paid)
        var multiItems = Enumerable.Range(1, 32).Select(i =>
        {
            var rate = i % 3 == 0 ? 12m : 18m;
            var price = 180m + i * 25m;
            var disc = i % 6 == 0 ? 30m : 0m;
            var taxable = price - disc;
            var igst = Math.Round(taxable * rate / 100m, 2);
            return new WorkshopInvoicePdfBuilder.PdfInvoiceLine(
                i % 2 == 0 ? "Part" : "Service",
                i % 4 == 0
                    ? $"Extended precision suspension / drivetrain inspection & calibration task #{i} with torqued hardware verification"
                    : $"Workshop Service / Spare Part Line Item #{i}",
                1, price, disc, taxable, igst, taxable + igst,
                i % 2 == 0 ? "8714" : "9987", rate, 0m, 0m, igst);
        }).ToList();

        var multiSub = multiItems.Sum(x => x.UnitPrice * x.Quantity);
        var multiDisc = multiItems.Sum(x => x.DiscountAmount);
        var multiTaxable = multiItems.Sum(x => x.TaxableValue);
        var multiIgst = multiItems.Sum(x => x.IgstAmount);
        var multiGrand = multiTaxable + multiIgst;

        var multiData = new WorkshopInvoicePdfBuilder.PdfInvoiceData(
            "MAIN-2026-0043",
            "PartiallyPaid",
            new DateTimeOffset(2026, 12, 31, 11, 0, 0, TimeSpan.Zero),
            "FreeWheel Factory - Main Workshop",
            "Peelamedu, Coimbatore, Tamil Nadu",
            "+91 81225 62803",
            "Rohan Menon",
            "+91 98950 44556",
            "Cannondale Scalpel Carbon | MTB | SN: CM21D08441",
            multiSub, multiDisc, multiIgst, multiGrand, 5000m, 5000m, multiGrand - 5000m,
            "Sample multi-page A4 invoice with IGST (synthetic test data for visual review).",
            multiItems,
            CustomerEmail: null,
            CustomerAddress: "Ernakulam, Kerala 682001",
            TicketNumber: "TKT-2026-0201",
            PaymentStatus: "PartiallyPaid",
            TaxMode: "Exclusive",
            TaxableAmount: multiTaxable,
            IgstAmount: multiIgst,
            Payments: new[]
            {
                new WorkshopInvoicePdfBuilder.PdfPaymentEntry("UPI", 5000m, "Paid", new DateTimeOffset(2026, 12, 31, 6, 10, 0, TimeSpan.Zero), "UTR-20261231-901")
            });

        var multiBytes = WorkshopInvoicePdfBuilder.BuildA4Pdf(multiData);
        File.WriteAllBytes(Path.Combine(outDir, "FreeWheel-Factory-Sample-MultiPage-Invoice.pdf"), multiBytes);

        // 3. Unpaid invoice with missing optional customer info & NO GSTIN => title is "INVOICE"
        var unpaidBytes = WorkshopInvoicePdfBuilder.BuildA4Pdf(new WorkshopInvoicePdfBuilder.PdfInvoiceData(
            "MAIN-2026-0044", "Issued", DateTimeOffset.UtcNow,
            "FreeWheel Factory", "Coimbatore", "+91 81225 62803",
            "Walk-in Customer", "+91 90000 00001", null,
            500m, 0m, 0m, 500m, 0m, 0m, 500m, null,
            new[] { new WorkshopInvoicePdfBuilder.PdfInvoiceLine("Service", "Quick Safety Check", 1, 500m, 0m, 500m, 0m, 500m) }));
        var unpaidText = Encoding.ASCII.GetString(unpaidBytes);
        Assert.Contains("(INVOICE)", unpaidText);
        Assert.Contains("UNPAID", unpaidText);
        Assert.Contains("INR Five Hundred Rupees Only", unpaidText);

        // 4. Thermal receipt still intact
        var thermalText = Encoding.ASCII.GetString(WorkshopInvoicePdfBuilder.BuildThermalPdf(singleData));
        Assert.StartsWith("%PDF-1.4", thermalText);
        Assert.Contains("ORDINARY RECEIPT", thermalText);
    }
}
