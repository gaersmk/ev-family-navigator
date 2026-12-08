using EVFamilyNavigator.AI.Planner;
namespace EVFamilyNavigator.AI.Planner;
/// <summary>Smart Trip Planner: deterministic planner first, learned preferences
/// second. Learns per-user: preferred max charge (usually 80%), preferred
/// operators, usual stop duration, and family-stop kinds — stored as aggregates,
/// never raw location history.</summary>
public sealed class SmartTripPlanner
{
    public static double PreferredTargetSoc(IReadOnlyList<double> pastTargetSocs)
        => pastTargetSocs.Count == 0 ? 80 : Math.Clamp(pastTargetSocs.Average(), 50, 90);
    public static int PreferredStopMinutes(IReadOnlyList<int> pastDwells)
        => pastDwells.Count == 0 ? 25 : (int)Math.Clamp(pastDwells.Average(), 10, 60);
}
