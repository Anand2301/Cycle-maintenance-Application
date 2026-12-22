using CycleMaintenance.Services.PurchasesAndInventory;

namespace CycleMaintenance.Services.Billing;

public static class BillingTaxCalculator
{
    public const string TaxModeExclusive = "Exclusive";
    public const string TaxModeInclusive = "Inclusive";

    public static BillingLineCalculation CalculateLine(
        int quantity,
        decimal enteredUnitPrice,
        decimal discountAmount,
        string taxMode,
        decimal gstRate)
    {
        if (quantity <= 0)
            throw new ArgumentOutOfRangeException(nameof(quantity), "Quantity must be greater than zero.");
        if (enteredUnitPrice < 0)
            throw new ArgumentOutOfRangeException(nameof(enteredUnitPrice), "Unit price cannot be negative.");
        if (discountAmount < 0)
            throw new ArgumentOutOfRangeException(nameof(discountAmount), "Discount cannot be negative.");
        if (gstRate < 0 || gstRate > 100)
            throw new ArgumentOutOfRangeException(nameof(gstRate), "GST rate must be between 0 and 100.");

        var mode = NormalizeTaxMode(taxMode);
        var grossEntered = PurchaseTaxCalculator.Round2(enteredUnitPrice * quantity);

        if (discountAmount > grossEntered)
            throw new ArgumentOutOfRangeException(nameof(discountAmount), "Discount cannot exceed line amount.");

        decimal storedUnitPrice;
        decimal storedDiscount;
        decimal taxableValue;
        decimal taxAmount;
        decimal totalAmount;

        if (mode == TaxModeInclusive)
        {
            var netGross = PurchaseTaxCalculator.Round2(grossEntered - discountAmount);
            taxableValue = gstRate == 0m
                ? netGross
                : PurchaseTaxCalculator.Round2(netGross / (1m + gstRate / 100m));
            taxAmount = PurchaseTaxCalculator.Round2(netGross - taxableValue);
            totalAmount = taxableValue + taxAmount;

            // Satisfy chk_invoiceitems_taxable_calc: TaxableValue = (UnitPrice * Quantity) - DiscountAmount
            storedUnitPrice = PurchaseTaxCalculator.Round2(taxableValue / quantity);
            var diff = PurchaseTaxCalculator.Round2((storedUnitPrice * quantity) - taxableValue);
            if (diff < 0m)
            {
                storedUnitPrice += 0.01m;
                diff = PurchaseTaxCalculator.Round2((storedUnitPrice * quantity) - taxableValue);
            }
            storedDiscount = diff;
        }
        else
        {
            storedUnitPrice = enteredUnitPrice;
            storedDiscount = discountAmount;
            taxableValue = PurchaseTaxCalculator.Round2(grossEntered - discountAmount);
            taxAmount = gstRate == 0m
                ? 0.00m
                : PurchaseTaxCalculator.Round2(taxableValue * gstRate / 100m);
            totalAmount = taxableValue + taxAmount;
        }

        return new BillingLineCalculation(
            storedUnitPrice,
            storedDiscount,
            taxableValue,
            taxAmount,
            totalAmount);
    }

    public static string NormalizeTaxMode(string? taxMode)
    {
        if (string.IsNullOrWhiteSpace(taxMode) || string.Equals(taxMode.Trim(), TaxModeExclusive, StringComparison.OrdinalIgnoreCase))
            return TaxModeExclusive;
        if (string.Equals(taxMode.Trim(), TaxModeInclusive, StringComparison.OrdinalIgnoreCase))
            return TaxModeInclusive;
        throw new ArgumentException($"Unsupported tax mode '{taxMode}'. Expected Exclusive or Inclusive.", nameof(taxMode));
    }
}

public sealed record BillingLineCalculation(
    decimal StoredUnitPrice,
    decimal StoredDiscountAmount,
    decimal TaxableValue,
    decimal TaxAmount,
    decimal TotalAmount);
