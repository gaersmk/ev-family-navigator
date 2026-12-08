import Foundation

/// Traffic rerouting: when a TrafficAlert on the active route has trust >= 70 and
/// the detour saves >= 5 minutes, propose (never silently apply) a reroute.
/// While driving, the proposal is voice-read and accepted by voice / one tap.
@MainActor
public final class TrafficRerouteService: ObservableObject {
    @Published public private(set) var proposal: RerouteProposal?
    public struct RerouteProposal: Identifiable {
        public let id = UUID()
        public let reason: String
        public let savedSeconds: Int
        public let newRoute: Route
        public let alert: TrafficAlert
    }
    private let routing: RoutingService
    public init(routing: RoutingService) { self.routing = routing }
    public func check(route: Route, alerts: [TrafficAlert], current: GeoCoordinate, destination: Waypoint) async {
        let relevant = alerts.filter { $0.trustScore >= 70 && !$0.isExpired }
        guard let alert = relevant.first else { proposal = nil; return }
        let from = Waypoint(kind: .origin, name: "Current location", coordinate: current)
        guard let newRoute = try? await routing.calculate(origin: from, destination: destination, avoidTolls: false, alternatives: false) else { return }
        let saved = route.durationSeconds - newRoute.durationSeconds
        guard saved >= 300 else { proposal = nil; return }
        proposal = RerouteProposal(reason: alert.title, savedSeconds: saved, newRoute: newRoute, alert: alert)
    }
    public func accept() -> Route? { defer { proposal = nil }; return proposal?.newRoute }
    public func dismiss() { proposal = nil }
}
