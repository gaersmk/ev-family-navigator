using EVFamilyNavigator.Application.DTOs;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Application.Services;
/// <summary>Parking recommendation: score = 0.4*walk + 0.3*price + 0.2*availability
/// + 0.1*EV-bay. Walk time uses 1.4 m/s. Occupancy prediction is hour-of-week EWMA
/// until the Phase 11 model is trained.</summary>
public sealed class ParkingService
{
    public static int WalkMinutes(GeoCoordinate from, GeoCoordinate to) => (int)Math.Round(from.DistanceMetresTo(to) / 1.4 / 60);
    public static double Score(ParkingDto p, int walkMinutes, double maxPriceMinor)
    {
        double walk = Math.Clamp(1 - walkMinutes / 20.0, 0, 1);
        double price = maxPriceMinor <= 0 ? 1 : Math.Clamp(1 - (p.HourlyRate?.MinorUnits ?? 0) / maxPriceMinor, 0, 1);
        double avail = p.AvailableBays is null ? 0.5 : Math.Clamp((double)p.AvailableBays.Value / Math.Max(1, p.TotalBays ?? 1), 0, 1);
        double ev = p.HasCharging ? 1 : 0;
        return 0.4 * walk + 0.3 * price + 0.2 * avail + 0.1 * ev;
    }
    public static double PredictedOccupancy(IReadOnlyList<double> sameHourLastWeeks)
        => sameHourLastWeeks.Count == 0 ? 0.5 : sameHourLastWeeks.Average();
}
