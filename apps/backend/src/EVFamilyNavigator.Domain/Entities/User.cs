using EVFamilyNavigator.Domain.Enums;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class User
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public required string AppleSub { get; set; }
    public string? DisplayName { get; set; }
    public string? EmailCiphertext { get; set; }
    public GeoCoordinate? Home { get; set; }
    public string? HomeName { get; set; }
    public List<int> ChildAges { get; set; } = [];
    public List<ConnectorType> PreferredConnectors { get; set; } = [ConnectorType.CCS, ConnectorType.Type2];
    public int PreferredMaxWalkMetres { get; set; } = 500;
    public DateTimeOffset CreatedAt { get; private set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;
    public List<Vehicle> Vehicles { get; set; } = [];
    public List<Trip> Trips { get; set; } = [];
}
