using EVFamilyNavigator.Domain.Enums;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class TrafficAlert
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public Guid? ReporterId { get; set; }
    public TrafficAlertKind Kind { get; set; }
    public required string Title { get; set; }
    public string? Detail { get; set; }
    public GeoCoordinate Location { get; set; } = new(0, 0);
    public string? RoadName { get; set; }
    public string? Direction { get; set; }
    public int TrustScore { get; set; } = 50;
    public int Confirmations { get; set; }
    public int Reports { get; set; } = 1;
    public TrafficAlertStatus Status { get; set; } = TrafficAlertStatus.Active;
    public DateTimeOffset CreatedAt { get; private set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset ExpiresAt { get; set; }
    public bool IsExpired => DateTimeOffset.UtcNow > ExpiresAt;
}
