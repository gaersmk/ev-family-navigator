namespace EVFamilyNavigator.Application.DTOs;
public sealed record UserDto(Guid Id, string? DisplayName, GeoDto? Home, string? HomeName, IReadOnlyList<int> ChildAges, IReadOnlyList<string> PreferredConnectors, int PreferredMaxWalkMetres, DateTimeOffset CreatedAt);
public sealed record UpdateProfileDto(string? DisplayName, GeoDto? Home, string? HomeName, IReadOnlyList<int>? ChildAges, IReadOnlyList<string>? PreferredConnectors, int? PreferredMaxWalkMetres);
