import Foundation
/// Physics-based consumption: base Wh/km, adjusted for speed, elevation gain,
/// temperature (heating/cooling + battery efficiency), rain/wind, and degradation.
/// All factors are multiplicative and documented so the planner is auditable.
public struct ConsumptionModel {
    public struct Conditions { public var temperatureC: Double; public var rainMmPerHour: Double; public var headwindMps: Double; public var elevationGainMetres: Double; public var averageSpeedKph: Double }
    public static func adjustedWhPerKm(base: Double, vehicle: Vehicle, conditions: Conditions) -> Double {
        var factor = 1.0
        factor *= 1 + max(0, (conditions.elevationGainMetres / 1000)) * 0.08
        if conditions.temperatureC < 10 { factor *= 1.15 } else if conditions.temperatureC < 20 { factor *= 1.05 }
        if conditions.temperatureC > 35 { factor *= 1.08 }
        if conditions.rainMmPerHour > 2 { factor *= 1.05 }
        factor *= 1 + max(0, conditions.headwindMps) * 0.01
        if conditions.averageSpeedKph > 110 { factor *= 1.12 } else if conditions.averageSpeedKph > 90 { factor *= 1.05 }
        factor *= 1 + vehicle.degradationPercent / 100 * 0.5
        return base * factor
    }
    public static func energyKwh(distanceKm: Double, whPerKm: Double) -> Double { distanceKm * whPerKm / 1000 }
}
