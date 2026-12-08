namespace EVFamilyNavigator.Infrastructure.External.Parking;
using Microsoft.Extensions.Configuration;
/// <summary>Parkopedia — licensed API only (key in Key Vault). Returns empty when
/// unconfigured, same pattern as the licensed charging providers.</summary>
public interface IParkingProvider
{
    string Name { get; }
    bool IsConfigured { get; }
    Task<IReadOnlyList<Application.DTOs.ParkingDto>> NearbyAsync(double lat, double lng, int radiusM, CancellationToken ct);
}
public sealed class ParkopediaAdapter(IConfiguration cfg) : IParkingProvider
{
    public string Name => "Parkopedia";
    public bool IsConfigured => !string.IsNullOrEmpty(cfg["Parkopedia:ApiKey"]);
    public Task<IReadOnlyList<Application.DTOs.ParkingDto>> NearbyAsync(double lat, double lng, int radiusM, CancellationToken ct)
        => Task.FromResult<IReadOnlyList<Application.DTOs.ParkingDto>>([]);
}
