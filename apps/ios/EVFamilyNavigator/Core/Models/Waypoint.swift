import Foundation

public enum WaypointKind: String, Codable, CaseIterable, Sendable {
    case origin, destination, chargingStop, familyStop, parking, hotel, custom
}
public struct Waypoint: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var kind: WaypointKind
    public var name: String
    public var coordinate: GeoCoordinate
    public var address: String?
    public var arrivalSoc: Soc?
    public var departureSoc: Soc?
    public var dwellMinutes: Int?
    public var order: Int
    public init(id: UUID = UUID(), kind: WaypointKind, name: String, coordinate: GeoCoordinate, address: String? = nil, arrivalSoc: Soc? = nil, departureSoc: Soc? = nil, dwellMinutes: Int? = nil, order: Int = 0) {
        self.id = id; self.kind = kind; self.name = name; self.coordinate = coordinate; self.address = address
        self.arrivalSoc = arrivalSoc; self.departureSoc = departureSoc; self.dwellMinutes = dwellMinutes; self.order = order
    }
}
