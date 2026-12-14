namespace CycleMaintenance.Features.Cycles;

public static class CycleValidationRules
{
    public static readonly HashSet<string> AllowedBicycleTypes = new(StringComparer.Ordinal)
    {
        "Road",
        "MTB",
        "Hybrid",
        "Gravel",
        "Electric",
        "Kids",
        "Other"
    };
}
