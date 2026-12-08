using System.Text.Json;
using Microsoft.Extensions.Configuration;
using EVFamilyNavigator.Application.Interfaces;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Infrastructure.External.Maps;
/// <summary>TomTom Routing API — second fallback, also the traffic-data source.
/// Same contract as Mapbox; only the wire format differs.</summary>
public sealed class TomTomRoutingProvider(HttpClient http, IConfiguration cfg) : IRoutingProvider
{
    public string Name => "TomTom";
    public async Task<ProviderRoute?> CalculateAsync(GeoCoordinate origin, GeoCoordinate destination, IReadOnlyList<GeoCoordinate> via, bool avoidTolls, CancellationToken ct)
    {
        var key = cfg["TomTom:ApiKey"] ?? throw new InvalidOperationException("TomTom:ApiKey missing");
        var url = $"https://api.tomtom.com/routing/1/calculateRoute/{origin.Latitude},{origin.Longitude}:{destination.Latitude},{destination.Longitude}/json?key={key}&travelMode=car&traffic=true{(avoidTolls ? "&avoid=tollRoads" : "")}";
        using var resp = await http.GetAsync(url, ct);
        if (!resp.IsSuccessStatusCode) return null;
        using var doc = JsonDocument.Parse(await resp.Content.ReadAsStringAsync(ct));
        var summary = doc.RootElement.GetProperty("routes")[0].GetProperty("summary");
        return new ProviderRoute(
            summary.GetProperty("lengthInMeters").GetDouble(),
            summary.GetProperty("travelTimeInSeconds").GetInt32(),
            summary.TryGetProperty("trafficDelayInSeconds", out var d) ? summary.GetProperty("travelTimeInSeconds").GetInt32() + d.GetInt32() : null,
            null,
            []);
    }
}
