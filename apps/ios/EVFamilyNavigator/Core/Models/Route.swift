import Foundation

public struct Route: Codable, Equatable, Sendable {
    public var polyline: [GeoCoordinate]
    public var encodedPolyline: String?
    public var distanceMetres: Double
    public var durationSeconds: Int
    public var durationWithTrafficSeconds: Int?
    public var legs: [RouteLeg]
    public var alternatives: [Route]?
    public init(polyline: [GeoCoordinate], encodedPolyline: String? = nil, distanceMetres: Double, durationSeconds: Int, durationWithTrafficSeconds: Int? = nil, legs: [RouteLeg] = [], alternatives: [Route]? = nil) {
        self.polyline = polyline; self.encodedPolyline = encodedPolyline; self.distanceMetres = distanceMetres
        self.durationSeconds = durationSeconds; self.durationWithTrafficSeconds = durationWithTrafficSeconds
        self.legs = legs; self.alternatives = alternatives
    }
    public var distanceKm: Double { distanceMetres / 1000 }
}
public struct RouteLeg: Codable, Equatable, Sendable {
    public var from: Waypoint
    public var to: Waypoint
    public var distanceMetres: Double
    public var durationSeconds: Int
    public var instructions: [RouteInstruction]
}
public struct RouteInstruction: Codable, Equatable, Sendable {
    public var text: String
    public var distanceMetres: Double
    public var coordinate: GeoCoordinate
    public var maneuver: Maneuver
}
public enum Maneuver: String, Codable, Sendable {
    case turnLeft, turnRight, straight, uTurn, roundabout, merge, exit, arrive, depart, keepLeft, keepRight
}
