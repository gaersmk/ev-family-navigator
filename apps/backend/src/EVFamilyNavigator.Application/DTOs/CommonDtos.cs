namespace EVFamilyNavigator.Application.DTOs;
public sealed record GeoDto(double Lat, double Lng);
public sealed record MoneyDto(int MinorUnits, string Currency);
public sealed record PageDto<T>(IReadOnlyList<T> Items, string? NextCursor, int Total);
