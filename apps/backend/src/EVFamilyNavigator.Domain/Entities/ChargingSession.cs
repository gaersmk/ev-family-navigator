using EVFamilyNavigator.Domain.Enums;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class ChargingSession
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public Guid VehicleId { get; set; }
    public Guid StationId { get; set; }
    public ChargingStation? Station { get; set; }
    public Guid? ChargerId { get; set; }
    public Guid? TripId { get; set; }
    public double StartSocPercent { get; set; }
    public double? EndSocPercent { get; set; }
    public double TargetSocPercent { get; set; }
    public double? EnergyKwh { get; set; }
    public int? CostMinor { get; set; }
    public string Currency { get; set; } = "SGD";
    public int? DurationMinutes { get; set; }
    public ChargingSessionStatus Status { get; set; } = ChargingSessionStatus.Planned;
    public DateTimeOffset StartedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? EndedAt { get; set; }
}
