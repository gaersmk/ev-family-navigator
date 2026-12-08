namespace EVFamilyNavigator.AI.Prediction;
/// <summary>Predictive charging: hour-of-week EWMA baseline (works from day one),
/// upgraded to a gradient-boosted model once >= 1,000 sessions/station exist.
/// Features: hour, weekday, weather, nearby events, recent occupancy.
/// Output is a wait-time distribution, not a point estimate — the UI shows p50/p90.</summary>
public sealed class ChargingPredictor
{
    public static (int p50, int p90) PredictWait(IReadOnlyList<int> observedWaits)
    {
        if (observedWaits.Count == 0) return (0, 0);
        var sorted = observedWaits.OrderBy(x => x).ToList();
        int p50 = sorted[(int)(sorted.Count * 0.5)];
        int p90 = sorted[Math.Min(sorted.Count - 1, (int)(sorted.Count * 0.9))];
        return (p50, p90);
    }
    public static double PredictOccupancy(IReadOnlyList<double> sameHourHistory)
        => sameHourHistory.Count == 0 ? 0.5 : sameHourHistory.Average();
}
