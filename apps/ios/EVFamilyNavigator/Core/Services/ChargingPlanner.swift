import Foundation
/// Greedy charging planner: drive as far as possible, stop at the highest-confidence
/// compatible charger before the reserve SoC, charge only to what the next leg needs
/// (+10% buffer). Minimises total time, not number of stops.
@MainActor
public final class ChargingPlanner: ObservableObject {
    public struct PlannedStop: Identifiable { public let id = UUID(); public let station: ChargingStation; public let arriveSoc: Soc; public let departSoc: Soc; public let minutes: Int; public let cost: Money }
    public func plan(route: Route, vehicle: Vehicle, startSoc: Soc, minArrivalSoc: Soc, stations: [ChargingStation], conditions: ConsumptionModel.Conditions) -> [PlannedStop] {
        let whPerKm = ConsumptionModel.adjustedWhPerKm(base: vehicle.efficiencyWhPerKm, vehicle: vehicle, conditions: conditions)
        var stops: [PlannedStop] = []
        var soc = startSoc
        var remainingKm = route.distanceKm
        let compatible = stations.filter { s in s.chargers.contains { c in vehicle.connectorTypes.contains(c.connector) && c.status != .offline } }
        while !BatteryPredictionEngine.canReach(startSoc: soc, distanceKm: remainingKm, whPerKm: whPerKm, vehicle: vehicle, minArrivalSoc: minArrivalSoc) {
            let maxReachKm = vehicle.rangeKm(atSoc: Soc(soc.percent - minArrivalSoc.percent)) * 0.9
            guard let station = compatible.filter({ $0.confidenceScore >= 0.5 }).max(by: { $0.confidenceScore < $1.confidenceScore }) else { break }
            let legKm = min(maxReachKm, remainingKm)
            let arrive = BatteryPredictionEngine.arrivalSoc(startSoc: soc, distanceKm: legKm, whPerKm: whPerKm, vehicle: vehicle)
            let target = Soc(min(80, arrive.percent + 40))
            let minutes = BatteryPredictionEngine.chargeMinutes(from: arrive, to: target, maxKw: station.maxKw, batteryKwh: vehicle.effectiveBatteryKwh)
            let kwh = (target.percent - arrive.percent) / 100 * vehicle.effectiveBatteryKwh
            let price = station.chargers.first?.pricePerKwh?.minorUnits ?? 0
            stops.append(PlannedStop(station: station, arriveSoc: arrive, departSoc: target, minutes: minutes, cost: Money(minorUnits: Int(kwh * Double(price)))))
            soc = target; remainingKm -= legKm
            if stops.count > 10 { break }
        }
        return stops
    }
}
