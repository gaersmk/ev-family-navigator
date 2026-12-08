using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class ParkingFacility
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public required string Source { get; set; }
    public string? ExternalId { get; set; }
    public required string Name { get; set; }
    public GeoCoordinate Location { get; set; } = new(0, 0);
    public string? Address { get; set; }
    public int? TotalBays { get; set; }
    public int? AvailableBays { get; set; }
    public int EvBays { get; set; }
    public int? EvBaysAvailable { get; set; }
    public int? HourlyMinor { get; set; }
    public int? DailyMinor { get; set; }
    public double? PredictedOccupancy { get; set; }
    public bool HasCharging { get; set; }
    public bool IsBookable { get; set; }
    public string? Restrictions { get; set; }
    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;
}
