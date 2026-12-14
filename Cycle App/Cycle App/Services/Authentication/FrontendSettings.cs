namespace CycleMaintenance.Services.Authentication;

/// <summary>
/// Strongly typed frontend configuration bound from the "Frontend" configuration section.
/// </summary>
public class FrontendSettings
{
    public string BaseUrl { get; set; } = string.Empty;

    /// <summary>
    /// Optional relative path for pending account activation (for example, "/activate").
    /// Must be explicitly configured before pending-activation accounts can be created.
    /// </summary>
    public string ActivationPath { get; set; } = string.Empty;
}
