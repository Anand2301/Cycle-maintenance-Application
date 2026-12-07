namespace CycleMaintenance.Services.Email;

/// <summary>
/// Strongly typed SMTP configuration bound from the "Email" configuration section.
/// Credentials should be supplied via environment variables or .NET User Secrets.
/// </summary>
public class EmailSettings
{
    public string Host { get; set; } = string.Empty;

    public int Port { get; set; } = 587;

    public bool UseSsl { get; set; } = true;

    public string Username { get; set; } = string.Empty;

    public string Password { get; set; } = string.Empty;

    public string SenderEmail { get; set; } = string.Empty;

    public string SenderName { get; set; } = "Cycle Maintenance";
}
