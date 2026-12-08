namespace EVFamilyNavigator.Application.DTOs;
public sealed record ChargerDto(Guid Id, string Connector, double MaxKw, string Status, MoneyDto? PricePerKwh);
public sealed record ChargingStationDto(Guid Id, string Source, string Name, GeoDto Location, string? Address, string? OperatorName, IReadOnlyList<ChargerDto> Chargers, double ReliabilityScore, double ConfidenceScore, double? AverageRating, int ReviewCount, int? PredictedWaitMinutes, IReadOnlyList<string> Amenities, bool Is24Hours);
public sealed record ChargingSessionDto(Guid Id, Guid StationId, Guid? TripId, double StartSocPercent, double? EndSocPercent, double TargetSocPercent, double? EnergyKwh, MoneyDto? Cost, int? DurationMinutes, string Status, DateTimeOffset StartedAt, DateTimeOffset? EndedAt);
public sealed record CreateChargingSessionDto(Guid StationId, Guid? ChargerId, Guid? TripId, double StartSocPercent, double TargetSocPercent);
