using FluentValidation;

namespace CycleMaintenance.Features.Catalogue;

internal static class CatalogueValidation
{
    public const decimal MaxMonetaryAmount = 9_999_999_999.99m;

    public static bool HasAtMostTwoDecimalPlaces(decimal value) =>
        decimal.Round(value, 2, MidpointRounding.AwayFromZero) == value;

    public static string EscapeLikePattern(string input) =>
        input
            .Replace("\\", "\\\\", StringComparison.Ordinal)
            .Replace("%", "\\%", StringComparison.Ordinal)
            .Replace("_", "\\_", StringComparison.Ordinal);

    public static IRuleBuilderOptions<T, decimal?> MonetaryAmountRules<T>(
        this IRuleBuilder<T, decimal?> ruleBuilder,
        string fieldLabel)
    {
        return ruleBuilder
            .NotNull().WithMessage($"{fieldLabel} is required.")
            .Must(v => !v.HasValue || v.Value >= 0m).WithMessage($"{fieldLabel} must be non-negative.")
            .Must(v => !v.HasValue || v.Value <= MaxMonetaryAmount).WithMessage($"{fieldLabel} exceeds maximum allowed amount.")
            .Must(v => !v.HasValue || HasAtMostTwoDecimalPlaces(v.Value)).WithMessage($"{fieldLabel} cannot have more than two decimal places.");
    }
}
