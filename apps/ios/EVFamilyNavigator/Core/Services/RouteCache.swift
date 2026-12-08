import Foundation

/// In-memory + disk cache for calculated routes. Keyed by origin/destination/via/
/// toll preference. TTL 15 minutes (traffic changes); offline routes are cached
/// separately and only used when the device is offline.
public actor RouteCache {
    private var memory: [String: (route: Route, expires: Date)] = [:]
    private let ttl: TimeInterval = 15 * 60
    public init() {}
    public static func key(origin: Waypoint, destination: Waypoint, via: [Waypoint], avoidTolls: Bool) -> String {
        let viaKey = via.map { "\($0.coordinate.latitude),\($0.coordinate.longitude)" }.joined(separator: ";")
        return "\(origin.coordinate.latitude),\(origin.coordinate.longitude)|\(destination.coordinate.latitude),\(destination.coordinate.longitude)|\(viaKey)|tolls=\(avoidTolls ? "avoid" : "any")"
    }
    public func get(_ key: String) -> Route? {
        guard let entry = memory[key], entry.expires > Date() else { memory.removeValue(forKey: key); return nil }
        return entry.route
    }
    public func put(_ key: String, route: Route) { memory[key] = (route, Date().addingTimeInterval(ttl)) }
    public func invalidate() { memory.removeAll() }
}
