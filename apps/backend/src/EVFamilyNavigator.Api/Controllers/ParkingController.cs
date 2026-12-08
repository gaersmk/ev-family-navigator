using EVFamilyNavigator.Application.DTOs;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
[ApiController, Route("v1/parking"), Authorize(Policy = "User")]
public sealed class ParkingController : ControllerBase
{
    [HttpGet("nearby")] public IActionResult Nearby([FromQuery] double lat, [FromQuery] double lng, [FromQuery] int radiusM = 2000) => Ok(Array.Empty<ParkingDto>());
    [HttpGet("{id:guid}")] public IActionResult Get(Guid id) => Ok(new { id });
}
