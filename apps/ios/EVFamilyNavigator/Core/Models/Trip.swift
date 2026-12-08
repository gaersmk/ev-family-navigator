import Foundation

public enum TripStatus: String, Codable, CaseIterable, Sendable {
    case planned, active, completed, cancelled
}
public struct Trip: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userId: UUID
    public var vehicleId: UUID
    public var name: String?
    public var origin: Waypoint
    public var destination: Waypoint
    public var waypoints: [Waypoint]
    public var route: Route?
    public var startSoc: Soc
    public var minArrivalSoc: Soc
    public var arrivalSoc: Soc?
    public var totalMinutes: Int?
    public var drivingMinutes: Int?
    public var chargingMinutes: Int?
    public var totalCost: Money
    public var childAges: [Int]
    public var avoidTolls: Bool
    public var status: TripStatus
    public var createdAt: Date
    public var startedAt: Date?
    public var completedAt: Date?
    public init(id: UUID = UUID(), userId: UUID, vehicleId: UUID, name: String? = nil, origin: Waypoint, destination: Waypoint, waypoints: [Waypoint] = [], route: Route? = nil, startSoc: Soc, minArrivalSoc: Soc = Soc(20), arrivalSoc: Soc? = nil, totalMinutes: Int? = nil, drivingMinutes: Int? = nil, chargingMinutes: Int? = nil, totalCost: Money = .zero, childAges: [Int] = [], avoidTolls: Bool = false, status: TripStatus = .planned, createdAt: Date = Date(), startedAt: Date? = nil, completedAt: Date? = nil) {
        self.id = id; self.userId = userId; self.vehicleId = vehicleId; self.name = name
        self.origin = origin; self.destination = destination; self.waypoints = waypoints; self.route = route
        self.startSoc = startSoc; self.minArrivalSoc = minArrivalSoc; self.arrivalSoc = arrivalSoc
        self.totalMinutes = totalMinutes; self.drivingMinutes = drivingMinutes; self.chargingMinutes = chargingMinutes
        self.totalCost = totalCost; self.childAges = childAges; self.avoidTolls = avoidTolls; self.status = status
        self.createdAt = createdAt; self.startedAt = startedAt; self.completedAt = completedAt
    }
}
