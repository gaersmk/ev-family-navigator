import Foundation
@MainActor
final class TripPlannerViewModel: ObservableObject {
    @Published var originName = ""
    @Published var destinationName = ""
    @Published var startSoc = Soc(80)
    @Published var childAges: [Int] = []
    @Published var avoidTolls = false
    @Published var plannedTrip: Trip?
    @Published var isPlanning = false
    @Published var error: String?
    private var container: AppContainer?
    init(container: AppContainer? = nil) { self.container = container }
    func configure(_ container: AppContainer) { self.container = container }
    func plan() async {
        guard let container else { error = "Not ready."; return }
        guard let vehicle = container.vehicleService.defaultVehicle else { error = "Add a vehicle first."; return }
        guard !destinationName.isEmpty else { error = "Enter a destination."; return }
        let originCoord = container.locationService.coordinate ?? LocalData.defaultCoordinate
        let origin = Waypoint(kind: .origin, name: originName.isEmpty ? "Current location" : originName, coordinate: originCoord)
        // Coordinate is resolved by name in TripPlannerService (MapKit search).
        let dest = Waypoint(kind: .destination, name: destinationName, coordinate: originCoord)
        isPlanning = true; defer { isPlanning = false }
        plannedTrip = await container.tripService.plan(origin: origin, destination: dest, vehicle: vehicle, startSoc: startSoc, childAges: childAges, avoidTolls: avoidTolls || UserDefaults.standard.string(forKey: "routePreference") == "avoidTolls")
        error = container.tripService.error
    }
}
