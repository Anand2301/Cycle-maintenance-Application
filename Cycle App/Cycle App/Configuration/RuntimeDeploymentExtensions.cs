using System.Net;
using Microsoft.AspNetCore.HttpOverrides;

namespace Cycle_App.Configuration;

public static class RuntimeDeploymentExtensions
{
    public const int DefaultContainerPort = 10000;

    /// <summary>
    /// Validates Render's PORT runtime variable when present and resolves a single
    /// 0.0.0.0 listen URL only when explicit ASPNETCORE_URLS/ASPNETCORE_HTTP_PORTS
    /// settings are absent.
    /// </summary>
    public static string? ResolveRuntimeListenUrl(
        string? portValue,
        string? aspNetCoreUrls,
        string? aspNetCoreHttpPorts)
    {
        if (string.IsNullOrWhiteSpace(portValue))
        {
            return null;
        }

        if (!int.TryParse(portValue.Trim(), out var port) || port < 1 || port > 65535)
        {
            throw new InvalidOperationException(
                $"Invalid PORT environment variable '{portValue}'. Expected an integer between 1 and 65535.");
        }

        if (!string.IsNullOrWhiteSpace(aspNetCoreUrls) ||
            !string.IsNullOrWhiteSpace(aspNetCoreHttpPorts))
        {
            return null;
        }

        return $"http://0.0.0.0:{port}";
    }

    /// <summary>
    /// Resolves and validates explicit CORS allowed origins from configuration.
    /// Non-Development/Testing environments reject wildcards and non-HTTPS origins.
    /// </summary>
    public static string[] ResolveCorsAllowedOrigins(
        IConfiguration configuration,
        IHostEnvironment environment)
    {
        var isDevOrTest = environment.IsDevelopment() || environment.IsEnvironment("Testing");
        var section = configuration.GetSection("Cors:AllowedOrigins");

        var rawOrigins = new List<string>();
        var children = section.GetChildren().ToList();
        if (children.Count > 0)
        {
            foreach (var child in children)
            {
                if (!string.IsNullOrWhiteSpace(child.Value))
                {
                    rawOrigins.Add(child.Value);
                }
            }
        }
        else if (!string.IsNullOrWhiteSpace(section.Value))
        {
            rawOrigins.AddRange(
                section.Value.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries));
        }

        if (rawOrigins.Count == 0)
        {
            if (isDevOrTest)
            {
                return ["http://localhost:4200"];
            }

            // In Production/Staging: only fall back to Frontend:BaseUrl if explicitly HTTPS.
            // Never silently allow localhost in production.
            var frontendBase = configuration["Frontend:BaseUrl"];
            if (!string.IsNullOrWhiteSpace(frontendBase) &&
                TryNormalizeOrigin(frontendBase, requireHttps: true, out var fallbackOrigin))
            {
                return [fallbackOrigin];
            }

            return [];
        }

        var normalized = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        foreach (var raw in rawOrigins)
        {
            if (!TryNormalizeOrigin(raw, requireHttps: !isDevOrTest, out var origin))
            {
                var rule = isDevOrTest
                    ? "must be an absolute HTTP/HTTPS origin without wildcards or paths"
                    : "must be an absolute HTTPS origin without wildcards or paths in non-development environments";
                throw new InvalidOperationException(
                    $"Invalid CORS origin '{raw}': {rule}.");
            }

            normalized.Add(origin);
        }

        return normalized.ToArray();
    }

    /// <summary>
    /// Conditionally configures ForwardedHeadersOptions ONLY when explicitly enabled
    /// with verified KnownProxies or KnownIPNetworks. Never trusts all proxies.
    /// </summary>
    public static bool TryConfigureTrustedForwardedHeaders(
        ForwardedHeadersOptions options,
        IConfiguration configuration)
    {
        var enabled = configuration.GetValue<bool>("ForwardedHeaders:Enabled");
        if (!enabled)
        {
            return false;
        }

        var forwardLimit = configuration.GetValue<int?>("ForwardedHeaders:ForwardLimit") ?? 1;
        if (forwardLimit < 1 || forwardLimit > 5)
        {
            throw new InvalidOperationException(
                $"Invalid ForwardedHeaders:ForwardLimit '{forwardLimit}'. Expected 1 to 5.");
        }

        var rawProxies = ReadStringList(configuration.GetSection("ForwardedHeaders:KnownProxies"));
        var rawNetworks = ReadStringList(configuration.GetSection("ForwardedHeaders:KnownNetworks"));

        if (rawProxies.Count == 0 && rawNetworks.Count == 0)
        {
            throw new InvalidOperationException(
                "ForwardedHeaders:Enabled is true, but neither ForwardedHeaders:KnownProxies nor ForwardedHeaders:KnownNetworks is configured. Blanket proxy trust is prohibited.");
        }

        options.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
        options.ForwardLimit = forwardLimit;
        options.RequireHeaderSymmetry = false;

        foreach (var rawIp in rawProxies)
        {
            if (!IPAddress.TryParse(rawIp, out var ip))
            {
                throw new InvalidOperationException(
                    $"Invalid IP address '{rawIp}' in ForwardedHeaders:KnownProxies.");
            }
            options.KnownProxies.Add(ip);
        }

        foreach (var rawCidr in rawNetworks)
        {
            if (!System.Net.IPNetwork.TryParse(rawCidr, out var network))
            {
                throw new InvalidOperationException(
                    $"Invalid CIDR network '{rawCidr}' in ForwardedHeaders:KnownNetworks.");
            }
            options.KnownIPNetworks.Add(network);
        }

        return true;
    }

    private static bool TryNormalizeOrigin(string raw, bool requireHttps, out string origin)
    {
        origin = string.Empty;
        var trimmed = raw.Trim();
        if (string.IsNullOrEmpty(trimmed) || trimmed.Contains('*'))
        {
            return false;
        }

        if (!Uri.TryCreate(trimmed, UriKind.Absolute, out var uri))
        {
            return false;
        }

        if (requireHttps)
        {
            if (!string.Equals(uri.Scheme, Uri.UriSchemeHttps, StringComparison.OrdinalIgnoreCase))
            {
                return false;
            }
        }
        else if (!string.Equals(uri.Scheme, Uri.UriSchemeHttp, StringComparison.OrdinalIgnoreCase) &&
                 !string.Equals(uri.Scheme, Uri.UriSchemeHttps, StringComparison.OrdinalIgnoreCase))
        {
            return false;
        }

        if (!string.IsNullOrEmpty(uri.Query) || !string.IsNullOrEmpty(uri.Fragment))
        {
            return false;
        }

        if (!string.IsNullOrEmpty(uri.AbsolutePath) && uri.AbsolutePath != "/")
        {
            return false;
        }

        origin = uri.GetLeftPart(UriPartial.Authority).TrimEnd('/');
        return true;
    }

    private static List<string> ReadStringList(IConfigurationSection section)
    {
        var result = new List<string>();
        var children = section.GetChildren().ToList();
        if (children.Count > 0)
        {
            foreach (var child in children)
            {
                if (!string.IsNullOrWhiteSpace(child.Value))
                {
                    result.Add(child.Value.Trim());
                }
            }
        }
        else if (!string.IsNullOrWhiteSpace(section.Value))
        {
            result.AddRange(
                section.Value.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries));
        }

        return result;
    }
}
