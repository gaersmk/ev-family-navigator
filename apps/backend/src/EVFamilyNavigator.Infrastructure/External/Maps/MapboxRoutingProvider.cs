using System.Text.Json;
using Microsoft.Extensions.Configuration;
using EVFamilyNavigator.Application.Interfaces;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Infrastructure.External.Maps;
/// <summary>Mapbox Directions API. Key from Azure Key Vault, never committed.
/// Coordinates are semicolon-joined lng,lat per Mapbox convention.</summary>
public sealed class MapboxRoutingProvider(HttpClient http, IConfiguration cfg) : IRoutingProvider
{
    public string Name => "Mapbox";
    public async Task<ProviderRoute?> CalculateAsync(GeoCoordinate origin, GeoCoordinate destination, IReadOnlyList<GeoCoordinate> via, bool avoidTolls, CancellationToken ct)
    {
        var token = cfg["Mapbox:AccessToken"] ?? throw new InvalidOperationException("Mapbox:AccessToken missing");
        var points = new[] { origin }.Concat(via).Concat(new[] { destination });
        var coords = string.Join(";", points.Select(p => $"{p.Longitude},{p.Latitude}"));
        var url = $"https://api.mapbox.com/directions/v5/mapbox/driving/{coords}?access_token={token}&geometries=polyline&overview=full&steps=true{(avoidTolls ? "&exclude=toll" : "")}";
        using var resp = await http.GetAsync(url, ct);
        if (!resp.IsSuccessStatusCode) return null;
        using var doc = JsonDocument.Parse(await resp.Content.ReadAsStringAsync(ct));
        var route = doc.RootElement.GetProperty("routes")[0];
        return new ProviderRoute(
            route.GetProperty("distance").GetDouble(),
            (int)route.GetProperty("duration").GetDouble(),
            null,
            route.GetProperty("geometry").GetString(),
            route.GetProperty("legs").EnumerateArray().Select(leg => new ProviderLeg(
                leg.GetProperty("distance").GetDouble(),
                (int)leg.GetProperty("duration").GetDouble(),
                leg.GetProperty("steps").EnumerateArray().Select(s => new ProviderInstruction(
                    s.GetProperty("maneuver").GetProperty("instruction").GetString() ?? "",
                    s.GetProperty("distance").GetDouble(),
                    new GeoCoordinate(s.GetProperty("maneuver").GetProperty("location")[1].GetDouble(), s.GetProperty("maneuver").GetProperty("location")[0].GetDouble()),
                    s.GetProperty("maneuver").GetProperty("type").GetString() ?? "straight")).ToList())).ToList());
    }
}
