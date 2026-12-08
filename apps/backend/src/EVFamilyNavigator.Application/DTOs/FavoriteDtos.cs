namespace EVFamilyNavigator.Application.DTOs;
public sealed record FavoriteDto(Guid Id, string Kind, string Name, GeoDto Location, string? Address, Guid? ReferenceId, DateTimeOffset CreatedAt);
public sealed record CreateFavoriteDto(string Kind, string Name, double Lat, double Lng, string? Address, Guid? ReferenceId);
