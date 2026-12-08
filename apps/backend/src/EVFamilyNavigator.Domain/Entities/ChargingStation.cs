using EVFamilyNavigator.Domain.Enums;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class ChargingStation
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public required string Source { get; set; }
    public required string ExternalId { get; set; }
    public required string Name { get; set; }
    public GeoCoordinate Location { get; set; } = new(0, 0);
    public string? Address { get; set; }
    public string? OperatorName { get; set; }
    public List<Charger> Chargers { get; set; } = [];
    public double ReliabilityScore { get; set; } = 0.5;
    public double ConfidenceScore { get; set; } = 0.5;
    public double? AverageRating { get; set; }
    public int ReviewCount { get; set; }
    public int? PredictedWaitMinutes { get; set; }
    public List<string> Amenities { get; set; } = [];
    public bool Is24Hours { get; set; }
    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;
    public double MaxKw => Chargers.Count == 0 ? 0 : Chargers.Max(c => c.MaxKw);
}
public sealed record Charger(Guid Id, ConnectorType Connector, double MaxKw, ChargerStatus Status, int? PricePerKwhMinor);
