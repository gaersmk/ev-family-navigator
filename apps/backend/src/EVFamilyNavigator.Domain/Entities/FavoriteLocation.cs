using EVFamilyNavigator.Domain.Enums;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class FavoriteLocation
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public FavoriteKind Kind { get; set; }
    public required string Name { get; set; }
    public GeoCoordinate Location { get; set; } = new(0, 0);
    public string? Address { get; set; }
    public Guid? ReferenceId { get; set; }
    public DateTimeOffset CreatedAt { get; private set; } = DateTimeOffset.UtcNow;
}
