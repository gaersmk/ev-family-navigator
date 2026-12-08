import Foundation

public enum FamilyStopKind: String, Codable, CaseIterable, Sendable {
    case playground, restArea, nursingRoom, babyChanging, familyRestaurant, scenicViewpoint, attraction, petrolStation
}
public struct FamilyStop: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var kind: FamilyStopKind
    public var name: String
    public var coordinate: GeoCoordinate
    public var address: String?
    public var suitableAgeMin: Int?
    public var suitableAgeMax: Int?
    public var score: Double
    public var hasNursingRoom: Bool
    public var hasBabyChanging: Bool
    public var hasPlayground: Bool
    public var isHalal: Bool?
    public var averageRating: Double?
    public var distanceFromRouteMetres: Double?
    public var detourMinutes: Int?
    public init(id: UUID = UUID(), kind: FamilyStopKind, name: String, coordinate: GeoCoordinate, address: String? = nil, suitableAgeMin: Int? = nil, suitableAgeMax: Int? = nil, score: Double = 0, hasNursingRoom: Bool = false, hasBabyChanging: Bool = false, hasPlayground: Bool = false, isHalal: Bool? = nil, averageRating: Double? = nil, distanceFromRouteMetres: Double? = nil, detourMinutes: Int? = nil) {
        self.id = id; self.kind = kind; self.name = name; self.coordinate = coordinate; self.address = address
        self.suitableAgeMin = suitableAgeMin; self.suitableAgeMax = suitableAgeMax; self.score = score; self.hasNursingRoom = hasNursingRoom
        self.hasBabyChanging = hasBabyChanging; self.hasPlayground = hasPlayground; self.isHalal = isHalal
        self.averageRating = averageRating; self.distanceFromRouteMetres = distanceFromRouteMetres; self.detourMinutes = detourMinutes
    }
}
public struct FamilyComfortScore: Codable, Equatable, Sendable {
    public var overall: Double
    public var timeSinceLastStopMinutes: Int
    public var driverFatigue: Double
    public var mealTiming: Double
    public var weather: Double
    public var distanceRemainingKm: Double
    public var recommendation: String?
}
