import Foundation

public enum FavoriteKind: String, Codable, CaseIterable, Sendable {
    case home, work, chargingStation, parking, familyStop, place
}
public struct FavoriteLocation: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userId: UUID
    public var kind: FavoriteKind
    public var name: String
    public var coordinate: GeoCoordinate
    public var address: String?
    public var referenceId: UUID?
    public var createdAt: Date
    public init(id: UUID = UUID(), userId: UUID, kind: FavoriteKind, name: String, coordinate: GeoCoordinate, address: String? = nil, referenceId: UUID? = nil, createdAt: Date = Date()) {
        self.id = id; self.userId = userId; self.kind = kind; self.name = name; self.coordinate = coordinate
        self.address = address; self.referenceId = referenceId; self.createdAt = createdAt
    }
}
