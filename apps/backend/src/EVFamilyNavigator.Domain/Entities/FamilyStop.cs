using EVFamilyNavigator.Domain.Enums;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class FamilyStop
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public FamilyStopKind Kind { get; set; }
    public required string Name { get; set; }
    public GeoCoordinate Location { get; set; } = new(0, 0);
    public string? Address { get; set; }
    public int? SuitableAgeMin { get; set; }
    public int? SuitableAgeMax { get; set; }
    public double Score { get; set; }
    public bool HasNursingRoom { get; set; }
    public bool HasBabyChanging { get; set; }
    public bool HasPlayground { get; set; }
    public bool? IsHalal { get; set; }
    public double? AverageRating { get; set; }
}
