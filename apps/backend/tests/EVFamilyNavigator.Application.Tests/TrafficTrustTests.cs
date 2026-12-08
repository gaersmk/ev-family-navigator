using EVFamilyNavigator.Application.Services;
using Xunit;
namespace EVFamilyNavigator.Application.Tests;
public sealed class TrafficTrustTests
{
    [Fact] public void TrustScore_ConfirmationsRaiseScore() => Assert.True(TrafficService.TrustScore(50, 4, 4, 0) > 50);
    [Fact] public void TrustScore_ClampedTo100() => Assert.Equal(100, TrafficService.TrustScore(100, 10, 0, 0));
    [Fact] public void TrustScore_DecaysWithAge() => Assert.True(TrafficService.TrustScore(50, 0, 0, 120) < 50);
}
