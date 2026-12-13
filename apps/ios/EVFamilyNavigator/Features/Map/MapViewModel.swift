import Foundation
import MapKit
import SwiftUI
@MainActor
final class MapViewModel: ObservableObject {
    @Published var cameraPosition = MapCameraPosition.region(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 1.3404, longitude: 103.7090), span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)))
    @Published var alerts: [TrafficAlert] = []
    @Published var searchText = ""
    @Published var isSearching = false
    @Published var message: String?
    private var container: AppContainer?
    init(container: AppContainer? = nil) { self.container = container }
    func configure(_ container: AppContainer) { self.container = container }

    func centreOnUser() {
        guard let container else { return }
        container.locationService.requestPermission()
        container.locationService.start()
        if let c = container.locationService.coordinate {
            cameraPosition = .region(MKCoordinateRegion(center: c.clLocation,
                span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)))
        } else {
            message = "Location not available yet. Allow location access, then tap again."
        }
    }

    func showTrip(_ trip: Trip) {
        let from = trip.origin.coordinate
        let to = trip.destination.coordinate
        let centre = CLLocationCoordinate2D(latitude: (from.latitude + to.latitude) / 2,
                                            longitude: (from.longitude + to.longitude) / 2)
        let span = MKCoordinateSpan(latitudeDelta: max(0.05, abs(from.latitude - to.latitude) * 1.4),
                                    longitudeDelta: max(0.05, abs(from.longitude - to.longitude) * 1.4))
        cameraPosition = .region(MKCoordinateRegion(center: centre, span: span))
    }

    func searchAndNavigate(exactDestination: Waypoint? = nil) async {
        guard let container else { return }
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return }
        guard let vehicle = container.vehicleService.defaultVehicle else {
            message = "No vehicle set up yet."
            return
        }
        isSearching = true; defer { isSearching = false }
        message = nil
        let originCoord = container.locationService.coordinate ?? LocalData.defaultCoordinate
        let origin = Waypoint(kind: .origin, name: "Current location", coordinate: originCoord)
        let dest = exactDestination ?? Waypoint(kind: .destination, name: query, coordinate: originCoord)
        if let trip = await container.tripService.plan(origin: origin, destination: dest, vehicle: vehicle,
                                                        startSoc: VehicleService.storedCurrentSoc, childAges: [], avoidTolls: UserDefaults.standard.string(forKey: "routePreference") == "avoidTolls" || UserDefaults.standard.bool(forKey: "avoidTolls"), exactDestination: exactDestination != nil) {
            container.activeTrip = trip
            container.placeHistory.record(name: trip.destination.name, coordinate: trip.destination.coordinate)
            Task { await container.destinationParking.loadIfNeeded(for: trip) }
            showTrip(trip)
        } else {
            message = container.tripService.error ?? "Could not plan that route."
        }
    }

    func loadTraffic() async {
        guard let container else { return }
        if let count = await container.trafficService.loadLiveIncidents() {
            message = count == 0 ? "No live LTA incidents right now." : "\(count) live LTA incidents on the map."
        } else {
            message = "Add your free LTA DataMall key in Home → Settings for live Singapore traffic. Your own reports still show."
        }
    }

    func report(kind: TrafficAlertKind) async {
        guard let container, let coord = container.locationService.coordinate else {
            message = "Location needed to report."
            return
        }
        _ = await container.trafficService.report(TrafficReportSubmission(kind: kind, coordinate: coord, roadName: nil, detail: nil))
        message = "\(kind.displayTitle) reported here. It shows on your map for 1 hour; other drivers see it once the backend is live."
    }
}
