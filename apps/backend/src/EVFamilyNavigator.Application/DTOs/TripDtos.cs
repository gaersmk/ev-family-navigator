namespace EVFamilyNavigator.Application.DTOs;
public sealed record WaypointDto(Guid Id, string Kind, string Name, GeoDto Coordinate, string? Address, double? ArrivalSocPercent, double? DepartureSocPercent, int? DwellMinutes, int Order);
public sealed record RouteLegDto(GeoDto From, GeoDto To, double DistanceMetres, int DurationSeconds, IReadOnlyList<RouteInstructionDto> Instructions);
public sealed record RouteInstructionDto(string Text, double DistanceMetres, GeoDto Coordinate, string Maneuver);
public sealed record RouteDto(string? EncodedPolyline, double DistanceMetres, int DurationSeconds, int? DurationWithTrafficSeconds, IReadOnlyList<RouteLegDto> Legs);
public sealed record PlanTripDto(string OriginName, double OriginLat, double OriginLng, string DestinationName, double DestLat, double DestLng, Guid VehicleId, double StartSocPercent, double MinArrivalSocPercent, IReadOnlyList<int> ChildAges, bool AvoidTolls, IReadOnlyList<string> ConnectorTypes);
public sealed record TripDto(Guid Id, Guid VehicleId, string? Name, WaypointDto Origin, WaypointDto Destination, IReadOnlyList<WaypointDto> Waypoints, RouteDto? Route, double StartSocPercent, double MinArrivalSocPercent, double? ArrivalSocPercent, int? TotalMinutes, int? ChargingMinutes, MoneyDto TotalCost, string Status, DateTimeOffset CreatedAt);
public sealed record ChargingStopDto(Guid StationId, string Name, double ArriveSocPercent, double DepartSocPercent, int ChargeMinutes, MoneyDto Cost);
