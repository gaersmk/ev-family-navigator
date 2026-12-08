using EVFamilyNavigator.Domain.Enums;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Domain.Entities;
/// <summary>Owned by Trip (one-to-one). Polyline stored as PostGIS geography(linestring,4326); legs as JSONB.</summary>
public sealed class Route
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public Guid TripId { get; set; }
    public Trip? Trip { get; set; }
    public string? EncodedPolyline { get; set; }
    public double DistanceMetres { get; set; }
    public int DurationSeconds { get; set; }
    public int? DurationWithTrafficSeconds { get; set; }
    public List<RouteLeg> Legs { get; set; } = [];
    public double DistanceKm => DistanceMetres / 1000;
}
public sealed record RouteLeg(GeoCoordinate From, GeoCoordinate To, double DistanceMetres, int DurationSeconds, List<RouteInstruction> Instructions);
public sealed record RouteInstruction(string Text, double DistanceMetres, GeoCoordinate Coordinate, Maneuver Maneuver);
