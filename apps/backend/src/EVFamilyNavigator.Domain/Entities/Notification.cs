using EVFamilyNavigator.Domain.Enums;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class Notification
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public NotificationKind Kind { get; set; }
    public required string Title { get; set; }
    public required string Body { get; set; }
    public string? DeepLink { get; set; }
    public bool IsRead { get; set; }
    public DateTimeOffset CreatedAt { get; private set; } = DateTimeOffset.UtcNow;
}
