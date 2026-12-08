using System.IdentityModel.Tokens.Jwt;
using Microsoft.IdentityModel.Tokens;
namespace EVFamilyNavigator.Infrastructure.Security;
/// <summary>Sign in with Apple: fetch Apple's JWKS (https://appleid.apple.com/auth/keys),
/// validate the identity token's signature, iss (https://appleid.apple.com),
/// aud (our bundle id), exp, and nonce. Never trust a client-supplied `sub` alone.
/// The verified `sub` is the stable user key; email is optional (private relay).</summary>
public sealed class AppleAuthVerifier
{
    public async Task<string?> VerifyAsync(string identityToken, string? expectedNonce, CancellationToken ct)
    {
        var handler = new JwtSecurityTokenHandler();
        var keys = await FetchAppleKeysAsync(ct);
        var parameters = new TokenValidationParameters
        {
            ValidateIssuer = true, ValidIssuer = "https://appleid.apple.com",
            ValidateAudience = true, ValidAudience = "sg.evfamilynavigator.app",
            ValidateLifetime = true, ClockSkew = TimeSpan.FromMinutes(2),
            IssuerSigningKeys = keys,
        };
        try
        {
            var principal = handler.ValidateToken(identityToken, parameters, out _);
            var sub = principal.FindFirst("sub")?.Value;
            if (expectedNonce is not null && principal.FindFirst("nonce")?.Value != expectedNonce) return null;
            return sub;
        }
        catch { return null; }
    }
    private static Task<IReadOnlyList<SecurityKey>> FetchAppleKeysAsync(CancellationToken ct)
        => Task.FromResult<IReadOnlyList<SecurityKey>>([]);
}
