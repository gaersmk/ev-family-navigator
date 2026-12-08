using EVFamilyNavigator.Application.DTOs;
using EVFamilyNavigator.Application.Interfaces;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Application.Services;
/// <summary>Backend routing: tries providers in order (Mapbox, TomTom), caches the
/// result in Redis for 15 minutes, and returns the shared RouteDto shape.
/// Used by iOS only as a fallback — MapKit is primary on-device.</summary>
public sealed class RoutingService(IEnumerable<IRoutingProvider> providers, IRouteCache cache)
{
    public async Task<RouteDto> CalculateAsync(GeoCoordinate origin, GeoCoordinate destination, IReadOnlyList<GeoCoordinate> via, bool avoidTolls, CancellationToken ct)
    {
        var key = $"route:{origin.Latitude},{origin.Longitude}:{destination.Latitude},{destination.Longitude}:{via.Count}:{(avoidTolls ? "notolls" : "tolls")}";
        if (await cache.GetAsync(key, ct) is { } cached) return cached;
        Exception? lastError = null;
        foreach (var provider in providers)
        {
            try
            {
                if (await provider.CalculateAsync(origin, destination, via, avoidTolls, ct) is { } r)
                {
                    var dto = new RouteDto(r.EncodedPolyline, r.DistanceMetres, r.DurationSeconds, r.DurationWithTrafficSeconds,
                        r.Legs.Select(l => new RouteLegDto(new GeoDto(l.Instructions.FirstOrDefault()?.Coordinate.Latitude ?? origin.Latitude, l.Instructions.FirstOrDefault()?.Coordinate.Longitude ?? origin.Longitude), new GeoDto(destination.Latitude, destination.Longitude), l.DistanceMetres, l.DurationSeconds, l.Instructions.Select(i => new RouteInstructionDto(i.Text, i.DistanceMetres, new GeoDto(i.Coordinate.Latitude, i.Coordinate.Longitude), i.Maneuver)).ToList())).ToList());
                    await cache.PutAsync(key, dto, TimeSpan.FromMinutes(15), ct);
                    return dto;
                }
            }
            catch (Exception ex) { lastError = ex; }
        }
        throw lastError ?? new InvalidOperationException("No routing provider returned a route.");
    }
}
public interface IRouteCache
{
    Task<RouteDto?> GetAsync(string key, CancellationToken ct);
    Task PutAsync(string key, RouteDto route, TimeSpan ttl, CancellationToken ct);
}
