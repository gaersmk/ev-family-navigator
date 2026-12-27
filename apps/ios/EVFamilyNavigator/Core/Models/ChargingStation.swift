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
    public init(id: UUID = UUID(), connector: ConnectorType, maxKw: Double,
                status: ChargerStatus, pricePerKwh: Money? = nil) {
        self.id = id; self.connector = connector; self.maxKw = maxKw
        self.status = status; self.pricePerKwh = pricePerKwh
    }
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
    /// Station photos for first-visit recognition, best first.
    /// Empty means no licensed exact/venue photo was found yet; the UI
    /// then shows a clearly labelled placeholder, never a fake photo.
    public var photoUrls: [String]
    /// Honest photo provenance, e.g. "Exact station photo (OpenChargeMap)"
    /// or "Google Places photo". Nil when photoUrls is empty.
    public var photoSourceLabel: String?
    /// Level/lot/bay position, e.g. "L1 · Lot 123" (LTA `position`).
    /// Nil means not listed by any source — UI says check signage.
    public var lotInfo: String?
    /// Free-text finding-it notes (OCM AccessComments etc.).
    public var accessNotes: String?

    public init(id: UUID = UUID(), source: String, externalId: String, name: String, coordinate: GeoCoordinate, address: String? = nil, operatorName: String? = nil, chargers: [Charger] = [], reliabilityScore: Double = 0.5, confidenceScore: Double = 0.5, averageRating: Double? = nil, reviewCount: Int = 0, predictedWaitMinutes: Int? = nil, amenities: [String] = [], is24Hours: Bool = false, updatedAt: Date = Date(), photoUrls: [String] = [], photoSourceLabel: String? = nil, lotInfo: String? = nil, accessNotes: String? = nil) {
        self.id = id; self.source = source; self.externalId = externalId; self.name = name; self.coordinate = coordinate
        self.address = address; self.operatorName = operatorName; self.chargers = chargers
        self.reliabilityScore = reliabilityScore; self.confidenceScore = confidenceScore
        self.averageRating = averageRating; self.reviewCount = reviewCount; self.predictedWaitMinutes = predictedWaitMinutes
        self.amenities = amenities; self.is24Hours = is24Hours; self.updatedAt = updatedAt
        self.photoUrls = photoUrls; self.photoSourceLabel = photoSourceLabel
        self.lotInfo = lotInfo; self.accessNotes = accessNotes
    }

    private enum CodingKeys: String, CodingKey {
        case id, source, externalId, name, coordinate, address, operatorName
        case chargers, reliabilityScore, confidenceScore, averageRating
        case reviewCount, predictedWaitMinutes, amenities, is24Hours, updatedAt
        case photoUrls, photoSourceLabel, lotInfo, accessNotes
    }
    /// Backward compatible: payloads saved before photo/lot fields existed
    /// decode with empty/nil defaults instead of failing.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        source = try c.decodeIfPresent(String.self, forKey: .source) ?? "unknown"
        externalId = try c.decodeIfPresent(String.self, forKey: .externalId) ?? ""
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Charging station"
        coordinate = try c.decode(GeoCoordinate.self, forKey: .coordinate)
        address = try c.decodeIfPresent(String.self, forKey: .address)
        operatorName = try c.decodeIfPresent(String.self, forKey: .operatorName)
        chargers = try c.decodeIfPresent([Charger].self, forKey: .chargers) ?? []
        reliabilityScore = try c.decodeIfPresent(Double.self, forKey: .reliabilityScore) ?? 0.5
        confidenceScore = try c.decodeIfPresent(Double.self, forKey: .confidenceScore) ?? 0.5
        averageRating = try c.decodeIfPresent(Double.self, forKey: .averageRating)
        reviewCount = try c.decodeIfPresent(Int.self, forKey: .reviewCount) ?? 0
        predictedWaitMinutes = try c.decodeIfPresent(Int.self, forKey: .predictedWaitMinutes)
        amenities = try c.decodeIfPresent([String].self, forKey: .amenities) ?? []
        is24Hours = try c.decodeIfPresent(Bool.self, forKey: .is24Hours) ?? false
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
        photoUrls = try c.decodeIfPresent([String].self, forKey: .photoUrls) ?? []
        photoSourceLabel = try c.decodeIfPresent(String.self, forKey: .photoSourceLabel)
        lotInfo = try c.decodeIfPresent(String.self, forKey: .lotInfo)
        accessNotes = try c.decodeIfPresent(String.self, forKey: .accessNotes)
    }

    public var maxKw: Double { chargers.map { $0.maxKw }.max() ?? 0 }
    public var availableCount: Int { chargers.filter { $0.status == .available }.count }
    public var lotChipText: String {
        if let lot = lotInfo, !lot.trimmingCharacters(in: .whitespaces).isEmpty { return lot }
        return "Lot not listed — check signage"
    }
}
