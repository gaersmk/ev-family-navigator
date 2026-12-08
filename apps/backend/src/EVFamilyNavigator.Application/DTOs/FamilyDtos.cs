namespace EVFamilyNavigator.Application.DTOs;
public sealed record FamilyStopDto(Guid Id, string Kind, string Name, GeoDto Location, string? Address, int? SuitableAgeMin, int? SuitableAgeMax, double Score, bool HasNursingRoom, bool HasBabyChanging, bool HasPlayground, bool? IsHalal, double? AverageRating, int? DetourMinutes);
public sealed record FamilyComfortDto(double Overall, int TimeSinceLastStopMinutes, double DriverFatigue, double MealTiming, double Weather, double DistanceRemainingKm, string? Recommendation);
