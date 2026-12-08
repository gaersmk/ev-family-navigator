using EVFamilyNavigator.Application.DTOs;
using EVFamilyNavigator.Application.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
[ApiController, Route("v1/traffic"), Authorize(Policy = "User")]
public sealed class TrafficController : ControllerBase
{
    [HttpGet("alerts")] public IActionResult Alerts([FromQuery] double lat, [FromQuery] double lng, [FromQuery] int radiusM = 10000) => Ok(Array.Empty<TrafficAlertDto>());
    [HttpPost("reports")] public IActionResult Report([FromBody] SubmitTrafficReportDto dto) => Accepted(new { kind = dto.Kind });
    [HttpPost("reports/confirm")] public IActionResult Confirm([FromBody] ConfirmTrafficReportDto dto) => Ok(dto);
    [HttpGet("alerts/{id:guid}")] public IActionResult Get(Guid id) => Ok(new { id });
}
