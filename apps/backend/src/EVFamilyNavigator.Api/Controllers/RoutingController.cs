using EVFamilyNavigator.Application.DTOs;
using EVFamilyNavigator.Application.Services;
using EVFamilyNavigator.Domain.ValueObjects;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
[ApiController, Route("v1/routing"), Authorize(Policy = "User")]
public sealed class RoutingController(RoutingService routing) : ControllerBase
{
    [HttpPost("calculate")]
    public async Task<IActionResult> Calculate([FromBody] CalculateRouteRequest req, CancellationToken ct)
    {
        var route = await routing.CalculateAsync(
            new GeoCoordinate(req.OriginLat, req.OriginLng),
            new GeoCoordinate(req.DestLat, req.DestLng),
            req.Via.Select(v => new GeoCoordinate(v[0], v[1])).ToList(),
            req.AvoidTolls, ct);
        return Ok(new { route });
    }
}
public sealed record CalculateRouteRequest(double OriginLat, double OriginLng, double DestLat, double DestLng, List<double[]> Via, bool AvoidTolls);
