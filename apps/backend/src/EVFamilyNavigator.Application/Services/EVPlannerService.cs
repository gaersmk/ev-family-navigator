using EVFamilyNavigator.Application.DTOs;
using EVFamilyNavigator.Domain.Entities;
using EVFamilyNavigator.Domain.ValueObjects;
namespace EVFamilyNavigator.Application.Services;
/// <summary>Server-side EV planner — mirrors the iOS BatteryPredictionEngine so
/// the API and the client agree. Charging curve: 10-50% full kW, 50-80% 60%, 80%+ 30%.</summary>
public sealed class EVPlannerService
{
    public double AdjustedWhPerKm(double baseWhPerKm, Vehicle v, double tempC, double elevationGainM, double avgSpeedKph)
    {
        var f = 1.0;
        f *= 1 + Math.Max(0, elevationGainM / 1000) * 0.08;
        if (tempC < 10) f *= 1.15; else if (tempC < 20) f *= 1.05; else if (tempC > 35) f *= 1.08;
        if (avgSpeedKph > 110) f *= 1.12; else if (avgSpeedKph > 90) f *= 1.05;
        f *= 1 + v.DegradationPercent / 100 * 0.5;
        return baseWhPerKm * f;
    }
    public double ArrivalSocPercent(double startSoc, double distanceKm, double whPerKm, Vehicle v)
    {
        var soc = startSoc - distanceKm * whPerKm / 1000 / v.EffectiveBatteryKwh * 100;
        return Math.Clamp(soc, 0, 100);
    }
    public int ChargeMinutes(double fromSoc, double toSoc, double maxKw, double batteryKwh)
    {
        if (toSoc <= fromSoc || maxKw <= 0) return 0;
        double minutes = 0, soc = fromSoc;
        while (soc < toSoc)
        {
            var step = Math.Min(5, toSoc - soc);
            double rate = soc < 50 ? maxKw : soc < 80 ? maxKw * 0.6 : maxKw * 0.3;
            minutes += step / 100 * batteryKwh / rate * 60; soc += step;
        }
        return (int)Math.Ceiling(minutes);
    }
    public IReadOnlyList<ChargingStopDto> PlanStops(RouteDto route, Vehicle v, double startSoc, double minArrivalSoc, IReadOnlyList<ChargingStationDto> stations)
    {
        var stops = new List<ChargingStopDto>();
        double soc = startSoc, remainingKm = route.DistanceMetres / 1000;
        double whPerKm = AdjustedWhPerKm(v.EfficiencyWhPerKm, v, 30, 0, 90);
        while (ArrivalSocPercent(soc, remainingKm, whPerKm, v) < minArrivalSoc && stops.Count < 10)
        {
            var station = stations.Where(s => s.ConfidenceScore >= 0.5).OrderByDescending(s => s.ConfidenceScore).FirstOrDefault();
            if (station is null) break;
            double legKm = Math.Min(v.RangeKmAt(Soc.From(soc - minArrivalSoc)) * 0.9, remainingKm);
            double arrive = ArrivalSocPercent(soc, legKm, whPerKm, v);
            double target = Math.Min(80, arrive + 40);
            int minutes = ChargeMinutes(arrive, target, station.Chargers.Max(c => c.MaxKw), v.EffectiveBatteryKwh);
            double kwh = (target - arrive) / 100 * v.EffectiveBatteryKwh;
            int price = station.Chargers.FirstOrDefault()?.PricePerKwh?.MinorUnits ?? 0;
            stops.Add(new ChargingStopDto(station.Id, station.Name, arrive, target, minutes, new MoneyDto((int)(kwh * price), "SGD")));
            soc = target; remainingKm -= legKm;
        }
        return stops;
    }
}
