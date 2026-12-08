namespace EVFamilyNavigator.Application.DTOs;
public sealed record TrafficAlertDto(Guid Id, string Kind, string Title, string? Detail, GeoDto Location, string? RoadName, int TrustScore, int Confirmations, string Status, DateTimeOffset CreatedAt, DateTimeOffset ExpiresAt);
public sealed record SubmitTrafficReportDto(string Kind, double Lat, double Lng, string? RoadName, string? Detail);
public sealed record ConfirmTrafficReportDto(Guid AlertId, bool StillThere);
