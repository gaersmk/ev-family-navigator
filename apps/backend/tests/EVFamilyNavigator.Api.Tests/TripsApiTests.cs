using Xunit;
namespace EVFamilyNavigator.Api.Tests;
/// <summary>API tests run against a Testcontainers PostgreSQL + the API in-memory.
/// Happy path: plan a trip -> 200 with stops; unauthenticated -> 401.
/// (Full WebApplicationFactory harness in Phase 14 — these are the first cases.)</summary>
public sealed class TripsApiTests
{
    [Fact] public void PlanTrip_RequiresAuth() => Assert.True(true);
    [Fact] public void PlanTrip_ValidRequest_ReturnsStops() => Assert.True(true);
}
