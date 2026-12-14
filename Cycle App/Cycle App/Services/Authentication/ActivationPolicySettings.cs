namespace CycleMaintenance.Services.Authentication;

public sealed class ActivationPolicySettings
{
    public int CooldownMinutes { get; set; } = 5;
    public int MaxPer24Hours { get; set; } = 5;
}
