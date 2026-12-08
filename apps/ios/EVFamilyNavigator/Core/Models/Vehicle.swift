import Foundation

public struct Vehicle: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userId: UUID
    public var make: String
    public var model: String
    public var year: Int?
    public var plate: String?
    public var batteryKwh: Double
    public var usableBatteryKwh: Double
    public var efficiencyWhPerKm: Double
    public var degradationPercent: Double
    public var connectorTypes: [ConnectorType]
    public var maxChargeKw: Double
    public var isDefault: Bool
    public var createdAt: Date
    public init(id: UUID = UUID(), userId: UUID, make: String, model: String, year: Int? = nil, plate: String? = nil, batteryKwh: Double, usableBatteryKwh: Double? = nil, efficiencyWhPerKm: Double, degradationPercent: Double = 0, connectorTypes: [ConnectorType], maxChargeKw: Double, isDefault: Bool = false, createdAt: Date = Date()) {
        self.id = id; self.userId = userId; self.make = make; self.model = model; self.year = year; self.plate = plate
        self.batteryKwh = batteryKwh; self.usableBatteryKwh = usableBatteryKwh ?? batteryKwh * 0.95
        self.efficiencyWhPerKm = efficiencyWhPerKm; self.degradationPercent = degradationPercent
        self.connectorTypes = connectorTypes; self.maxChargeKw = maxChargeKw; self.isDefault = isDefault; self.createdAt = createdAt
    }
    public var effectiveBatteryKwh: Double { usableBatteryKwh * (1 - degradationPercent / 100) }
    public func rangeKm(atSoc soc: Soc) -> Double {
        guard efficiencyWhPerKm > 0 else { return 0 }
        return effectiveBatteryKwh * 1000 * soc.percent / 100 / efficiencyWhPerKm
    }
}
