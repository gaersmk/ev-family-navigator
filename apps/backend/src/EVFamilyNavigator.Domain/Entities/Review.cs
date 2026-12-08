using EVFamilyNavigator.Domain.Enums;
namespace EVFamilyNavigator.Domain.Entities;
public sealed class Review
{
    public Guid Id { get; private set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public ReviewTarget TargetKind { get; set; }
    public Guid TargetId { get; set; }
    public int Rating { get; set; }
    public string? Title { get; set; }
    public string? Body { get; set; }
    public List<string> PhotoUrls { get; set; } = [];
    public int HelpfulCount { get; set; }
    public DateTimeOffset CreatedAt { get; private set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;
}
