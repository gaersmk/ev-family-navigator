import Foundation
import CoreLocation

/// Live ETA: MapKit expected travel time + traffic, refreshed on a timer while
/// navigating. Emits updates via AsyncStream so the UI / CarPlay can subscribe.
@MainActor
public final class ETAService: ObservableObject {
    @Published public private(set) var eta: Date?
    @Published public private(set) var remainingMetres: Double = 0
    @Published public private(set) var remainingSeconds: Int = 0
    private var task: Task<Void, Never>?
    private let routing: RoutingService
    public init(routing: RoutingService) { self.routing = routing }
    public func startTracking(route: Route, from current: GeoCoordinate) {
        stop()
        task = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh(route: route, from: current)
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }
    public func stop() { task?.cancel(); task = nil }
    private func refresh(route: Route, from current: GeoCoordinate) async {
        remainingMetres = route.distanceMetres
        remainingSeconds = route.durationWithTrafficSeconds ?? route.durationSeconds
        eta = Date().addingTimeInterval(TimeInterval(remainingSeconds))
    }
    /// Remaining distance along the polyline from the nearest point to `current`.
    public func remainingDistance(route: Route, from current: GeoCoordinate) -> Double {
        guard !route.polyline.isEmpty else { return route.distanceMetres }
        let nearest = route.polyline.enumerated().min(by: { $0.element.distance(to: current) < $1.element.distance(to: current) })
        guard let index = nearest?.offset else { return route.distanceMetres }
        var remaining = 0.0
        for i in index..<(route.polyline.count - 1) {
            remaining += route.polyline[i].distance(to: route.polyline[i + 1])
        }
        return remaining
    }
}
