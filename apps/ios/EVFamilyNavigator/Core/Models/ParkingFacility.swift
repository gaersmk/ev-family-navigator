import Foundation

public struct ParkingFacility: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var source: String
    public var externalId: String?
    public var name: String
    public var coordinate: GeoCoordinate
    public var address: String?
    public var totalBays: Int?
    public var availableBays: Int?
    public var evBays: Int
    public var evBaysAvailable: Int?
    public var hourlyRate: Money?
    public var dailyRate: Money?
    public var predictedOccupancy: Double?
    public var hasCharging: Bool
    public var isBookable: Bool
    public var restrictions: String?
    public var updatedAt: Date
    public init(id: UUID = UUID(), source: String, externalId: String? = nil, name: String, coordinate: GeoCoordinate, address: String? = nil, totalBays: Int? = nil, availableBays: Int? = nil, evBays: Int = 0, evBaysAvailable: Int? = nil, hourlyRate: Money? = nil, dailyRate: Money? = nil, predictedOccupancy: Double? = nil, hasCharging: Bool = false, isBookable: Bool = false, restrictions: String? = nil, updatedAt: Date = Date()) {
        self.id = id; self.source = source; self.externalId = externalId; self.name = name; self.coordinate = coordinate
        self.address = address; self.totalBays = totalBays; self.availableBays = availableBays; self.evBays = evBays
        self.evBaysAvailable = evBaysAvailable; self.hourlyRate = hourlyRate; self.dailyRate = dailyRate
        self.predictedOccupancy = predictedOccupancy; self.hasCharging = hasCharging; self.isBookable = isBookable
        self.restrictions = restrictions; self.updatedAt = updatedAt
    }
    public func walkMinutes(to destination: GeoCoordinate, walkingSpeedMps: Double = 1.4) -> Int {
        Int((coordinate.distance(to: destination) / walkingSpeedMps) / 60)
    }
}
