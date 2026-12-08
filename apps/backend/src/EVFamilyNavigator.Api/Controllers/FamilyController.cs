using EVFamilyNavigator.Application.DTOs;
using EVFamilyNavigator.Application.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
[ApiController, Route("v1/family"), Authorize(Policy = "User")]
public sealed class FamilyController : ControllerBase
{
    [HttpGet("stops")] public IActionResult Stops([FromQuery] Guid tripId) => Ok(Array.Empty<FamilyStopDto>());
    [HttpGet("comfort/{tripId:guid}")] public IActionResult Comfort(Guid tripId, [FromQuery] int timeSinceLastStopMinutes = 0, [FromQuery] int continuousDrivingMinutes = 0, [FromQuery] int hourOfDay = 12, [FromQuery] bool isRaining = false, [FromQuery] double distanceRemainingKm = 0)
        => Ok(FamilyService.ComfortScore(timeSinceLastStopMinutes, continuousDrivingMinutes, hourOfDay, isRaining, distanceRemainingKm));
}
