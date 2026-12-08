namespace EVFamilyNavigator.Application.DTOs;
public sealed record VehicleDto(Guid Id, string Make, string Model, int? Year, string? Plate, double BatteryKwh, double UsableBatteryKwh, double EfficiencyWhPerKm, double DegradationPercent, IReadOnlyList<string> ConnectorTypes, double MaxChargeKw, bool IsDefault);
public sealed record CreateVehicleDto(string Make, string Model, int? Year, string? Plate, double BatteryKwh, double EfficiencyWhPerKm, double DegradationPercent, IReadOnlyList<string> ConnectorTypes, double MaxChargeKw);
public sealed record UpdateVehicleDto(string? Make, string? Model, double? EfficiencyWhPerKm, double? DegradationPercent, double? MaxChargeKw, bool? IsDefault);
