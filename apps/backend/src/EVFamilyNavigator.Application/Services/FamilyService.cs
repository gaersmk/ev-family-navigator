using EVFamilyNavigator.Application.DTOs;
namespace EVFamilyNavigator.Application.Services;
public sealed class FamilyService
{
    public static double DriverFatigue(int continuousDrivingMinutes) => Math.Min(1, continuousDrivingMinutes / 30.0 * 0.1);
    public static FamilyComfortDto ComfortScore(int timeSinceLastStopMinutes, int continuousDrivingMinutes, int hourOfDay, bool isRaining, double distanceRemainingKm)
    {
        double stop = Math.Max(0, 1 - timeSinceLastStopMinutes / 120.0);
        double fatigue = 1 - DriverFatigue(continuousDrivingMinutes);
        double meal = (hourOfDay is 12 or 13 or 18 or 19) && timeSinceLastStopMinutes > 60 ? 0.3 : 0.9;
        double weather = isRaining ? 0.6 : 1.0;
        double distance = distanceRemainingKm > 200 ? 0.6 : 0.9;
        double overall = stop * 0.3 + fatigue * 0.3 + meal * 0.15 + weather * 0.1 + distance * 0.15;
        string? rec = overall < 0.5 ? "Time for a break — playground and nursing room within 10 minutes." : overall < 0.7 ? "Consider a short stop in the next 30 minutes." : null;
        return new FamilyComfortDto(overall, timeSinceLastStopMinutes, DriverFatigue(continuousDrivingMinutes), meal, weather, distanceRemainingKm, rec);
    }
}
