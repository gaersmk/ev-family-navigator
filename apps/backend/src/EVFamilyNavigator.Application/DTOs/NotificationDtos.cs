namespace EVFamilyNavigator.Application.DTOs;
public sealed record NotificationDto(Guid Id, string Kind, string Title, string Body, string? DeepLink, bool IsRead, DateTimeOffset CreatedAt);
