using EVFamilyNavigator.Application.DTOs;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
/// <summary>Auth: POST /v1/auth/apple exchanges an Apple identity token (verified
/// against Apple's JWKS) for our short-lived JWT + rotating refresh token.
/// Passkeys (WebAuthn) are Phase 13 — this controller reserves the route.</summary>
[ApiController, Route("v1/auth")]
public sealed class AuthController : ControllerBase
{
    [HttpPost("apple")] public IActionResult Apple([FromBody] AppleAuthDto dto) => Ok(new { message = "Verify identity_token against Apple JWKS, then issue JWT. See Infrastructure/Security/AppleAuthVerifier.cs" });
    [HttpPost("refresh")] public IActionResult Refresh([FromBody] RefreshDto dto) => Ok(new { message = "Rotate refresh token; invalidate the old one." });
    [HttpPost("passkeys/register")] public IActionResult PasskeyRegister() => StatusCode(501, new { message = "Phase 13" });
}
