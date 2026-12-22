namespace CycleMaintenance.Services.PurchasesAndInventory;

public static class PurchaseTaxCalculator
{
    public const string TaxModeExclusive = "Exclusive";
    public const string TaxModeInclusive = "Inclusive";

    public const string EligibilityUnknown = "Unknown";
    public const string EligibilityEligible = "Eligible";
    public const string EligibilityIneligible = "Ineligible";

    public static decimal Round2(decimal value) =>
        decimal.Round(value, 2, MidpointRounding.AwayFromZero);

    public static decimal Round4(decimal value) =>
        decimal.Round(value, 4, MidpointRounding.AwayFromZero);

    public static PurchaseLineCalculation CalculateLine(
        int quantity,
        decimal enteredUnitCost,
        string taxMode,
        decimal gstRate,
        string taxEligibility)
    {
        if (quantity <= 0)
            throw new ArgumentOutOfRangeException(nameof(quantity), "Quantity must be greater than zero.");
        if (enteredUnitCost < 0)
            throw new ArgumentOutOfRangeException(nameof(enteredUnitCost), "Entered unit cost cannot be negative.");
        if (gstRate < 0 || gstRate > 100)
            throw new ArgumentOutOfRangeException(nameof(gstRate), "GST rate must be between 0 and 100.");

        var normalizedMode = NormalizeTaxMode(taxMode);
        var normalizedEligibility = NormalizeTaxEligibility(taxEligibility);

        decimal baseAmount;
        decimal taxAmount;
        decimal grossAmount;

        if (normalizedMode == TaxModeInclusive)
        {
            grossAmount = Round2(enteredUnitCost * quantity);
            baseAmount = gstRate == 0m
                ? grossAmount
                : Round2(grossAmount / (1m + gstRate / 100m));
            taxAmount = Round2(grossAmount - baseAmount);
        }
        else
        {
            baseAmount = Round2(enteredUnitCost * quantity);
            grossAmount = gstRate == 0m
                ? baseAmount
                : Round2(baseAmount * (1m + gstRate / 100m));
            taxAmount = Round2(grossAmount - baseAmount);
        }

        // Only Eligible separates recoverable ITC; Ineligible capitalizes tax into inventory;
        // Unknown retains recorded tax snapshot separately in provisional tracking without inflating cost or claiming ITC.
        var recoverableTax = normalizedEligibility == EligibilityEligible ? taxAmount : 0.00m;
        var nonRecoverableTax = normalizedEligibility == EligibilityIneligible ? taxAmount : 0.00m;
        var inventoryCostAmount = normalizedEligibility == EligibilityIneligible ? grossAmount : baseAmount;
        var unitInventoryCost = Round4(inventoryCostAmount / quantity);

        return new PurchaseLineCalculation(
            baseAmount,
            taxAmount,
            grossAmount,
            recoverableTax,
            nonRecoverableTax,
            inventoryCostAmount,
            unitInventoryCost);
    }

    public static string NormalizeTaxMode(string? taxMode)
    {
        if (string.Equals(taxMode?.Trim(), TaxModeInclusive, StringComparison.OrdinalIgnoreCase))
            return TaxModeInclusive;
        if (string.Equals(taxMode?.Trim(), TaxModeExclusive, StringComparison.OrdinalIgnoreCase))
            return TaxModeExclusive;
        throw new ArgumentException($"Unsupported tax mode '{taxMode}'. Expected Exclusive or Inclusive.", nameof(taxMode));
    }

    public static string NormalizeTaxEligibility(string? eligibility)
    {
        if (string.IsNullOrWhiteSpace(eligibility))
            return EligibilityUnknown;
        if (string.Equals(eligibility.Trim(), EligibilityUnknown, StringComparison.OrdinalIgnoreCase))
            return EligibilityUnknown;
        if (string.Equals(eligibility.Trim(), EligibilityEligible, StringComparison.OrdinalIgnoreCase))
            return EligibilityEligible;
        if (string.Equals(eligibility.Trim(), EligibilityIneligible, StringComparison.OrdinalIgnoreCase))
            return EligibilityIneligible;
        throw new ArgumentException($"Unsupported tax eligibility '{eligibility}'. Expected Unknown, Eligible, or Ineligible.", nameof(eligibility));
    }
}

public sealed record PurchaseLineCalculation(
    decimal BaseAmount,
    decimal TaxAmount,
    decimal GrossAmount,
    decimal RecoverableTaxAmount,
    decimal NonRecoverableTaxAmount,
    decimal InventoryCostAmount,
    decimal UnitInventoryCost);
