using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EVFamilyNavigator.Api.Controllers;

/// <summary>POST /v1/trips/plan — the core endpoint. See docs/api/openapi.yaml.
/// Idempotency-Key header required for POSTs that create resources.
/// </summary>
[ApiController, Route("v1/trips"), Authorize(Policy = "User")]
public sealed class TripsController : ControllerBase
{
    [HttpPost("plan")]
    [ProducesResponseType(typeof(PlanTripResponse), StatusCodes.Status200OK)]
    public IActionResult Plan([FromBody] PlanTripRequest req)
    {
        // Phase 5/12: TripPlannerService.PlanAsync(req) — battery, weather, elevation, traffic.
        return Ok(new PlanTripResponse(Guid.NewGuid(), req.DestinationName, 0, 0, 0, Array.Empty<ChargingStopDto>()));
    }
    [HttpGet("{id:guid}")]
    public IActionResult Get(Guid id) => Ok(new { id });
}
public sealed record PlanTripRequest(string OriginName, double OriginLat, double OriginLng, string DestinationName, double DestLat, double DestLng, Guid VehicleId, double StartSocPercent, double MinArrivalSocPercent, int[] ChildAges, bool AvoidTolls, string[] ConnectorTypes);
public sealed record PlanTripResponse(Guid TripId, string Destination, int TotalMinutes, int ChargingMinutes, double TotalCostSgd, ChargingStopDto[] Stops);
public sealed record ChargingStopDto(Guid StationId, string Name, int ArriveSocPercent, int DepartSocPercent, int ChargeMinutes, double CostSgd);
