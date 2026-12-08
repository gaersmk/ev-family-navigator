namespace EVFamilyNavigator.Application.DTOs;
public sealed record ReviewDto(Guid Id, Guid UserId, string TargetKind, Guid TargetId, int Rating, string? Title, string? Body, IReadOnlyList<string> PhotoUrls, int HelpfulCount, DateTimeOffset CreatedAt);
public sealed record CreateReviewDto(string TargetKind, Guid TargetId, int Rating, string? Title, string? Body);
