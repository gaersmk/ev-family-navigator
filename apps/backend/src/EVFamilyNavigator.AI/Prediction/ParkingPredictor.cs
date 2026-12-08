namespace EVFamilyNavigator.AI.Prediction;
public sealed class ParkingPredictor
{
    public static double PredictOccupancy(IReadOnlyList<double> sameHourHistory, bool isPublicHoliday)
    {
        double baseValue = sameHourHistory.Count == 0 ? 0.5 : sameHourHistory.Average();
        return Math.Clamp(baseValue + (isPublicHoliday ? 0.15 : 0), 0, 1);
    }
}
