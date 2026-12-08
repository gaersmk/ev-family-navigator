using System.Text.Json;
using Microsoft.Extensions.Configuration;
using EVFamilyNavigator.Application.DTOs;
namespace EVFamilyNavigator.Infrastructure.External.Charging;
/// <summary>OpenChargeMap — default seed source (CC-BY-SA, API key required for
/// higher limits). Maps OCM ConnectionType to our ConnectorType.</summary>
public sealed class OpenChargeMapProvider(HttpClient http, IConfiguration cfg)
{
    public async Task<IReadOnlyList<ChargingStationDto>> NearbyAsync(double lat, double lng, int radiusM, CancellationToken ct)
    {
        var key = cfg["OpenChargeMap:ApiKey"] ?? "";
        var url = $"https://api.openchargemap.io/v3/poi/?output=json&latitude={lat}&longitude={lng}&distance={radiusM / 1000.0}&distanceunit=KM&maxresults=50&key={key}";
        using var resp = await http.GetAsync(url, ct);
        if (!resp.IsSuccessStatusCode) return [];
        using var doc = JsonDocument.Parse(await resp.Content.ReadAsStringAsync(ct));
        return doc.RootElement.EnumerateArray().Select(p => new ChargingStationDto(
            Guid.NewGuid(), "OpenChargeMap",
            p.GetProperty("AddressInfo").GetProperty("Title").GetString() ?? "Charger",
            new GeoDto(p.GetProperty("AddressInfo").GetProperty("Latitude").GetDouble(), p.GetProperty("AddressInfo").GetProperty("Longitude").GetDouble()),
            p.GetProperty("AddressInfo").TryGetProperty("AddressLine1", out var a) ? a.GetString() : null,
            p.TryGetProperty("OperatorInfo", out var o) ? o.GetProperty("Title").GetString() : null,
            p.GetProperty("Connections").EnumerateArray().Select(c => new ChargerDto(Guid.NewGuid(), MapConnector(c.GetProperty("ConnectionType").GetProperty("Title").GetString() ?? ""), c.TryGetProperty("PowerKW", out var kw) ? kw.GetDouble() : 0, "unknown", null)).ToList(),
            0.5, 0.5, null, 0, null, [], false)).ToList();
    }
    private static string MapConnector(string title) => title.Contains("CCS", StringComparison.OrdinalIgnoreCase) ? "CCS" : title.Contains("CHAdeMO", StringComparison.OrdinalIgnoreCase) ? "CHAdeMO" : title.Contains("Type 2", StringComparison.OrdinalIgnoreCase) ? "Type2" : "Type2";
}
