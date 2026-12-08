using EVFamilyNavigator.Domain.Enums;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class Vehicle
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public User? User { get; set; }
    public required string Make { get; set; }
    public required string Model { get; set; }
    public int? Year { get; set; }
    public string? Plate { get; set; }
    public double BatteryKwh { get; set; }
    public double UsableBatteryKwh { get; set; }
    public double EfficiencyWhPerKm { get; set; }
    public double DegradationPercent { get; set; }
    public List<ConnectorType> ConnectorTypes { get; set; } = [];
    public double MaxChargeKw { get; set; }
    public bool IsDefault { get; set; }
    public DateTimeOffset CreatedAt { get; private set; } = DateTimeOffset.UtcNow;
    public double EffectiveBatteryKwh => UsableBatteryKwh * (1 - DegradationPercent / 100);
    public double RangeKmAt(Soc soc) => EfficiencyWhPerKm <= 0 ? 0 : EffectiveBatteryKwh * 1000 * soc.Value / 100 / EfficiencyWhPerKm;
}
