using EVFamilyNavigator.Domain.Enums;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class Trip
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public User? User { get; set; }
    public Guid VehicleId { get; set; }
    public Vehicle? Vehicle { get; set; }
    public string? Name { get; set; }
    public required string OriginName { get; set; }
    public required string DestinationName { get; set; }
    public List<Waypoint> Waypoints { get; set; } = [];
    public Route? Route { get; set; }
    public double StartSocPercent { get; set; }
    public double MinArrivalSocPercent { get; set; } = 20;
    public double? ArrivalSocPercent { get; set; }
    public int? TotalMinutes { get; set; }
    public int? DrivingMinutes { get; set; }
    public int? ChargingMinutes { get; set; }
    public int TotalCostMinor { get; set; }
    public string Currency { get; set; } = "SGD";
    public List<int> ChildAges { get; set; } = [];
    public bool AvoidTolls { get; set; }
    public TripStatus Status { get; set; } = TripStatus.Planned;
    public DateTimeOffset CreatedAt { get; private set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? StartedAt { get; set; }
    public DateTimeOffset? CompletedAt { get; set; }
    public Money TotalCost => new(TotalCostMinor, Currency);
}
