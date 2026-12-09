import Foundation
import MapKit
import SwiftUI
@MainActor
final class MapViewModel: ObservableObject {
    @Published var cameraPosition = MapCameraPosition.region(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 1.3521, longitude: 103.8198), span: MKCoordinateSpan(latitudeDelta: 0.2, longitudeDelta: 0.2)))
    @Published var activeTrip: Trip?
    @Published var alerts: [TrafficAlert] = []
    @Published var selectedStation: ChargingStation?
    @Published var isNavigating = false
    private var container: AppContainer?
    init(container: AppContainer? = nil) { self.container = container }
    func configure(_ container: AppContainer) { self.container = container }
    func startNavigation(_ trip: Trip) { activeTrip = trip; isNavigating = true }
    func endNavigation() { activeTrip = nil; isNavigating = false }
    func report(kind: TrafficAlertKind) async {
        guard let container, let coord = container.locationService.coordinate else { return }
        _ = await container.trafficService.report(TrafficReportSubmission(kind: kind, coordinate: coord, roadName: nil, detail: nil))
    }
}
