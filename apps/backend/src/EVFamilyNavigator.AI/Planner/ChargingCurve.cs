namespace EVFamilyNavigator.AI.Planner;
/// <summary>Charging curve model used by the ML predictor: observed kW vs SoC
/// per station/connector, learned from completed sessions (Phase 11).</summary>
public sealed record ChargingCurvePoint(double SocPercent, double Kw);
public sealed class ChargingCurve
{
    public static double KwAt(double socPercent, double maxKw) => socPercent switch
    {
        < 50 => maxKw,
        < 80 => maxKw * 0.6,
        _ => maxKw * 0.3,
    };
    public static int MinutesToCharge(double fromSoc, double toSoc, double maxKw, double batteryKwh)
    {
        if (toSoc <= fromSoc || maxKw <= 0) return 0;
        double minutes = 0, soc = fromSoc;
        while (soc < toSoc)
        {
            double step = Math.Min(5, toSoc - soc);
            minutes += step / 100 * batteryKwh / KwAt(soc, maxKw) * 60; soc += step;
        }
        return (int)Math.Ceiling(minutes);
    }
}
