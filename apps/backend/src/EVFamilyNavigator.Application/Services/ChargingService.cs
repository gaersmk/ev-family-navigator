using EVFamilyNavigator.Application.DTOs;
namespace EVFamilyNavigator.Application.Services;
/// <summary>Reliability = 0.5*uptime + 0.3*recent-success-rate + 0.2*review-score.
/// Confidence = reliability * availability-now * (1 - predicted-wait-penalty).
/// Queue prediction: EWMA of observed wait by hour-of-week (Phase 11 ML refines it).</summary>
public sealed class ChargingService
{
    public static double ReliabilityScore(double uptime, double recentSuccessRate, double? avgRating)
        => Math.Clamp(0.5 * uptime + 0.3 * recentSuccessRate + 0.2 * ((avgRating ?? 3) / 5), 0, 1);
    public static double ConfidenceScore(double reliability, bool availableNow, int? predictedWaitMinutes)
    {
        double waitPenalty = predictedWaitMinutes switch { null => 0, <= 5 => 0.05, <= 15 => 0.2, _ => 0.4 };
        return Math.Clamp(reliability * (availableNow ? 1 : 0.3) * (1 - waitPenalty), 0, 1);
    }
    public static int PredictedWaitMinutes(IReadOnlyList<int> observedWaitsLastHour)
        => observedWaitsLastHour.Count == 0 ? 0 : (int)Math.Round(observedWaitsLastHour.Average());
}
