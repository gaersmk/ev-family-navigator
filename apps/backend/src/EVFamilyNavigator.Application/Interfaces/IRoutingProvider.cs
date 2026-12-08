using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Application.Interfaces;
/// <summary>Routing provider contract. Mapbox is the backend fallback when the
/// client cannot use MapKit; TomTom is the second fallback. Providers must never
/// be called with PII — only coordinates, toll preference and vehicle class.</summary>
public interface IRoutingProvider
{
    string Name { get; }
    Task<ProviderRoute?> CalculateAsync(GeoCoordinate origin, GeoCoordinate destination, IReadOnlyList<GeoCoordinate> via, bool avoidTolls, CancellationToken ct);
}
public sealed record ProviderRoute(double DistanceMetres, int DurationSeconds, int? DurationWithTrafficSeconds, string? EncodedPolyline, IReadOnlyList<ProviderLeg> Legs);
public sealed record ProviderLeg(double DistanceMetres, int DurationSeconds, IReadOnlyList<ProviderInstruction> Instructions);
public sealed record ProviderInstruction(string Text, double DistanceMetres, GeoCoordinate Coordinate, string Maneuver);
