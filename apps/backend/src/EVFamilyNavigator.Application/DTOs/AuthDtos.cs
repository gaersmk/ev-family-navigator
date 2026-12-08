namespace EVFamilyNavigator.Application.DTOs;
public sealed record AppleAuthDto(string IdentityToken, string? Nonce);
public sealed record AuthResponseDto(string AccessToken, string RefreshToken, DateTimeOffset ExpiresAt, UserDto User);
public sealed record RefreshDto(string RefreshToken);
