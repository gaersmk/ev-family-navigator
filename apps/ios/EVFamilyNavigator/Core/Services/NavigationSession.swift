import Foundation
import CoreLocation

/// Turn-by-turn session: current instruction, distance to next manoeuvre, and
/// arrival SoC projection. Drives MapView, CarPlay navigation template, and voice.
@MainActor
public final class NavigationSession: ObservableObject {
    @Published public private(set) var trip: Trip?
    @Published public private(set) var currentInstruction: RouteInstruction?
    @Published public private(set) var distanceToNextMetres: Double = 0
    @Published public private(set) var isActive = false
    private let etaService: ETAService
    private let rerouteService: TrafficRerouteService
    public init(etaService: ETAService, rerouteService: TrafficRerouteService) {
        self.etaService = etaService; self.rerouteService = rerouteService
    }
    public func start(trip: Trip) {
        self.trip = trip; isActive = true
        currentInstruction = trip.route?.legs.first?.instructions.first
        if let route = trip.route, let coord = trip.origin.coordinate as GeoCoordinate? {
            etaService.startTracking(route: route, from: coord)
        }
    }
    public func updateLocation(_ coordinate: GeoCoordinate) {
        guard let route = trip?.route else { return }
        let remaining = etaService.remainingDistance(route: route, from: coordinate)
        distanceToNextMetres = remaining
        let flat = route.legs.flatMap { $0.instructions }
        currentInstruction = flat.first
    }
    public func end() {
        isActive = false; trip = nil; currentInstruction = nil
        etaService.stop()
    }
}
