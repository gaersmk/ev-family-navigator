using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
[ApiController, Route("v1/charging"), Authorize(Policy = "User")]
public sealed class ChargingController : ControllerBase
{
    [HttpGet("stations/nearby")] public IActionResult Nearby([FromQuery] double lat, [FromQuery] double lng, [FromQuery] int radiusM = 5000) => Ok(Array.Empty<object>());
    [HttpGet("stations/{id:guid}")] public IActionResult Get(Guid id) => Ok(new { id });
    [HttpPost("stations/{id:guid}/reports")] public IActionResult Report(Guid id, [FromBody] object body) => Accepted();
}
