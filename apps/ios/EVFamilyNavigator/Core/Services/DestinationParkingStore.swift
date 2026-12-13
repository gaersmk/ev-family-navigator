import Foundation
import Combine

/// Parking suggestions at the trip's end destination (1 km radius),
/// shared by Plan and Navigate so selection/applied state stays in sync.
/// The most convenient option is preselected; the route only changes
/// when the driver taps "Navigate to this parking" (no silent reroute).
@MainActor
final class DestinationParkingStore: ObservableObject {
    @Published private(set) var originalDestination: Waypoint?
    @Published private(set) var picks: ParkingPicks?
    @Published var selectedId: UUID?
    @Published private(set) var appliedFacility: ParkingFacility?
    @Published private(set) var isLoading = false
    @Published private(set) var sourceNote: String?
    private let parkingService: ParkingService
    private var loadedKey: String?
    private var loadingKey: String?

    init(parkingService: ParkingService) { self.parkingService = parkingService }

    var options: [ParkingFacility] { picks?.withinRadius ?? [] }
    var selected: ParkingFacility? { options.first { $0.id == selectedId } }
    var isAppliedSelected: Bool {
        guard let appliedFacility, let selected else { return false }
        return Self.sameFacility(appliedFacility, selected)
    }

    /// Facility identity across refetches (UUIDs are regenerated each fetch).
    static func sameFacility(_ a: ParkingFacility, _ b: ParkingFacility) -> Bool {
        if let ea = a.externalId, let eb = b.externalId, !ea.isEmpty, ea == eb { return true }
        return a.name == b.name && a.coordinate.distance(to: b.coordinate) < 50
    }

    func loadIfNeeded(for trip: Trip, force: Bool = false) async {
        // Already guiding to a chosen carpark for a known destination:
        // keep suggestions/selection as they are.
        if trip.destination.kind == .parking, originalDestination != nil, picks != nil, !force {
            return
        }
        let destination = trip.destination
        let key = String(format: "%.4f,%.4f", destination.coordinate.latitude,
                         destination.coordinate.longitude)
        if !force, loadedKey == key, picks != nil { return }
        if loadingKey == key { return }
        let destinationChanged = originalDestination.map {
            $0.coordinate.distance(to: destination.coordinate) > 100
        } ?? true
        if destinationChanged {
            appliedFacility = nil
            selectedId = nil
            picks = nil
        }
        originalDestination = destination
        loadingKey = key
        isLoading = true
        let result = await parkingService.options(near: destination.coordinate, radiusMetres: 1000)
        // A newer destination may have superseded this load meanwhile.
        guard loadingKey == key else { return }
        loadingKey = nil
        isLoading = false
        loadedKey = key
        sourceNote = result.sourceNote
        let ranked = ParkingRecommendationEngine.picks(result.facilities,
                                                       destination: destination.coordinate,
                                                       radiusMetres: 1000)
        let previousSelected = selected
        picks = ranked
        // Preserve the driver's selection/applied carpark across refetches;
        // otherwise preselect the most convenient.
        if let appliedFacility,
           let match = ranked.withinRadius.first(where: { Self.sameFacility($0, appliedFacility) }) {
            self.appliedFacility = match
            selectedId = match.id
        } else if let previousSelected,
                  let match = ranked.withinRadius.first(where: { Self.sameFacility($0, previousSelected) }) {
            selectedId = match.id
        } else {
            selectedId = ranked.mostConvenient?.id ?? ranked.cheapest?.id
        }
    }

    func markApplied(_ facility: ParkingFacility) { appliedFacility = facility }
    func clearApplied() { appliedFacility = nil }

    /// Walking estimate from a carpark to the original destination.
    func walkText(from facility: ParkingFacility) -> String? {
        guard let originalDestination else { return nil }
        let metres = facility.coordinate.distance(to: originalDestination.coordinate)
        let minutes = max(1, facility.walkMinutes(to: originalDestination.coordinate))
        let distance = metres >= 1000
            ? String(format: "%.1f km", metres / 1000)
            : "\(Int(metres / 10) * 10) m"
        return "\(distance) • \(minutes) min walk to \(originalDestination.name)"
    }
}
