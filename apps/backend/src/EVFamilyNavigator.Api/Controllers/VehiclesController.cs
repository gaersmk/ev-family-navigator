using EVFamilyNavigator.Application.DTOs;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
[ApiController, Route("v1/vehicles"), Authorize(Policy = "User")]
public sealed class VehiclesController : ControllerBase
{
    [HttpGet] public IActionResult List() => Ok(Array.Empty<VehicleDto>());
    [HttpPost] public IActionResult Create([FromBody] CreateVehicleDto dto) => Created("", dto);
    [HttpPut("{id:guid}")] public IActionResult Update(Guid id, [FromBody] UpdateVehicleDto dto) => Ok(dto);
    [HttpDelete("{id:guid}")] public IActionResult Delete(Guid id) => NoContent();
}
