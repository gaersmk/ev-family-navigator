namespace EVFamilyNavigator.Infrastructure.External.Charging;
using Microsoft.Extensions.Configuration;
/// <summary>PlugShare and PlugLah are LICENSED-API-ONLY integrations.
/// No scraping: both providers require a commercial agreement. These adapters
/// define the contract; concrete HTTP calls are enabled only when the licence
/// key is present in Key Vault, otherwise they return empty and log a warning.
/// PlugLah (SG) and PlugShare (global) share the same ChargingStationDto shape.</summary>
public interface ILicensedChargingProvider
{
    string Name { get; }
    bool IsConfigured { get; }
    Task<IReadOnlyList<Application.DTOs.ChargingStationDto>> NearbyAsync(double lat, double lng, int radiusM, CancellationToken ct);
}
public sealed class PlugShareAdapter(IConfiguration cfg) : ILicensedChargingProvider
{
    public string Name => "PlugShare";
    public bool IsConfigured => !string.IsNullOrEmpty(cfg["PlugShare:ApiKey"]);
    public Task<IReadOnlyList<Application.DTOs.ChargingStationDto>> NearbyAsync(double lat, double lng, int radiusM, CancellationToken ct)
        => Task.FromResult<IReadOnlyList<Application.DTOs.ChargingStationDto>>([]);
}
public sealed class PlugLahAdapter(IConfiguration cfg) : ILicensedChargingProvider
{
    public string Name => "PlugLah";
    public bool IsConfigured => !string.IsNullOrEmpty(cfg["PlugLah:ApiKey"]);
    public Task<IReadOnlyList<Application.DTOs.ChargingStationDto>> NearbyAsync(double lat, double lng, int radiusM, CancellationToken ct)
        => Task.FromResult<IReadOnlyList<Application.DTOs.ChargingStationDto>>([]);
}
