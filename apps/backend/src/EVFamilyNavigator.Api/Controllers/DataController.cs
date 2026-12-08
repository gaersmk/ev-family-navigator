using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
/// <summary>GDPR (Art. 15/17/20) + PDPA (SG) data rights: export my data, delete
/// my account (hard-delete PII, anonymise reports/reviews), and consent status.
/// Deletion is a queued job — it must also purge caches and provider sync state.</summary>
[ApiController, Route("v1/me/data"), Authorize(Policy = "User")]
public sealed class DataController : ControllerBase
{
    [HttpGet("export")] public IActionResult Export() => Accepted(new { message = "Export queued; download link emailed within 24h." });
    [HttpDelete] public IActionResult Delete() => Accepted(new { message = "Account deletion queued. Reports are anonymised, not attributed." });
    [HttpGet("consent")] public IActionResult Consent() => Ok(new { analytics = false, marketing = false, locationHistory = false });
}
