import Foundation
/// Predicts SoC along a route. Uses a piecewise charging curve (not a flat kW):
/// 10-50% near max kW, 50-80% tapering, 80-100% slow. Arrival SoC is computed
/// leg by leg so a missed charger is visible before the trip starts.
public struct BatteryPredictionEngine {
    public static func arrivalSoc(startSoc: Soc, distanceKm: Double, whPerKm: Double, vehicle: Vehicle) -> Soc {
        let usedKwh = ConsumptionModel.energyKwh(distanceKm: distanceKm, whPerKm: whPerKm)
        let usedPercent = usedKwh / vehicle.effectiveBatteryKwh * 100
        return Soc(startSoc.percent - usedPercent)
    }
    public static func chargeMinutes(from startSoc: Soc, to targetSoc: Soc, maxKw: Double, batteryKwh: Double) -> Int {
        guard targetSoc.percent > startSoc.percent, maxKw > 0 else { return 0 }
        var minutes = 0.0; var soc = startSoc.percent
        while soc < targetSoc.percent {
            let step = min(5, targetSoc.percent - soc)
            let rate: Double
            switch soc { case ..<50: rate = maxKw; case ..<80: rate = maxKw * 0.6; default: rate = maxKw * 0.3 }
            minutes += (step / 100 * batteryKwh) / rate * 60
            soc += step
        }
        return Int(minutes.rounded(.up))
    }
    public static func canReach(startSoc: Soc, distanceKm: Double, whPerKm: Double, vehicle: Vehicle, minArrivalSoc: Soc) -> Bool {
        arrivalSoc(startSoc: startSoc, distanceKm: distanceKm, whPerKm: whPerKm, vehicle: vehicle).percent >= minArrivalSoc.percent
    }
}
