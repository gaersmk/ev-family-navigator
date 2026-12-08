import Foundation

public enum ChargerStatus: String, Codable, CaseIterable, Sendable {
    case available, inUse, offline, unknown
}
public struct Charger: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var connector: ConnectorType
    public var maxKw: Double
    public var status: ChargerStatus
    public var pricePerKwh: Money?
}
public struct ChargingStation: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var source: String
    public var externalId: String
    public var name: String
    public var coordinate: GeoCoordinate
    public var address: String?
    public var operatorName: String?
    public var chargers: [Charger]
    public var reliabilityScore: Double
    public var confidenceScore: Double
    public var averageRating: Double?
    public var reviewCount: Int
    public var predictedWaitMinutes: Int?
    public var amenities: [String]
    public var is24Hours: Bool
    public var updatedAt: Date
    public init(id: UUID = UUID(), source: String, externalId: String, name: String, coordinate: GeoCoordinate, address: String? = nil, operatorName: String? = nil, chargers: [Charger] = [], reliabilityScore: Double = 0.5, confidenceScore: Double = 0.5, averageRating: Double? = nil, reviewCount: Int = 0, predictedWaitMinutes: Int? = nil, amenities: [String] = [], is24Hours: Bool = false, updatedAt: Date = Date()) {
        self.id = id; self.source = source; self.externalId = externalId; self.name = name; self.coordinate = coordinate
        self.address = address; self.operatorName = operatorName; self.chargers = chargers
        self.reliabilityScore = reliabilityScore; self.confidenceScore = confidenceScore
        self.averageRating = averageRating; self.reviewCount = reviewCount; self.predictedWaitMinutes = predictedWaitMinutes
        self.amenities = amenities; self.is24Hours = is24Hours; self.updatedAt = updatedAt
    }
    public var maxKw: Double { chargers.map { $0.maxKw }.max() ?? 0 }
    public var availableCount: Int { chargers.filter { $0.status == .available }.count }
}
