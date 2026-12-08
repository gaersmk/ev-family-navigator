using EVFamilyNavigator.Domain.Enums;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class Waypoint
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public Guid TripId { get; set; }
    public Trip? Trip { get; set; }
    public WaypointKind Kind { get; set; }
    public required string Name { get; set; }
    public GeoCoordinate Coordinate { get; set; } = new(0, 0);
    public string? Address { get; set; }
    public double? ArrivalSocPercent { get; set; }
    public double? DepartureSocPercent { get; set; }
    public int? DwellMinutes { get; set; }
    public int Order { get; set; }
}
