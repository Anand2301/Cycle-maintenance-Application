using System.Security.Cryptography;

namespace CycleMaintenance.Services.Authentication;

/// <summary>
/// Generates and hashes cryptographically secure URL-safe hexadecimal password reset tokens.
/// </summary>
public static class PasswordResetTokenHelper
{
    public const string TokenType = "PasswordReset";
    private const int TokenByteLength = 32;

    public static (string RawToken, string TokenHash) GenerateToken()
    {
        var tokenBytes = RandomNumberGenerator.GetBytes(TokenByteLength);
        var rawToken = Convert.ToHexStringLower(tokenBytes);
        var tokenHash = Convert.ToHexStringLower(SHA256.HashData(tokenBytes));

        return (rawToken, tokenHash);
    }

    public static bool TryComputeTokenHash(string? rawToken, out string tokenHash)
    {
        tokenHash = string.Empty;

        if (string.IsNullOrWhiteSpace(rawToken))
        {
            return false;
        }

        var trimmed = rawToken.Trim();
        if (trimmed.Length != TokenByteLength * 2)
        {
            return false;
        }

        try
        {
            var tokenBytes = Convert.FromHexString(trimmed);
            if (tokenBytes.Length != TokenByteLength)
            {
                return false;
            }

            tokenHash = Convert.ToHexStringLower(SHA256.HashData(tokenBytes));
            return true;
        }
        catch (FormatException)
        {
            return false;
        }
    }
}
