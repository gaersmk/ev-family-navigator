namespace EVFamilyNavigator.Application.DTOs;
public sealed record ParkingDto(Guid Id, string Source, string Name, GeoDto Location, string? Address, int? TotalBays, int? AvailableBays, int EvBays, int? EvBaysAvailable, MoneyDto? HourlyRate, MoneyDto? DailyRate, double? PredictedOccupancy, bool HasCharging, bool IsBookable, int? WalkMinutesToDestination);
