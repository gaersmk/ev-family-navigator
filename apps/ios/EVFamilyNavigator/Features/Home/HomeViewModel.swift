import Foundation
@MainActor
final class HomeViewModel: ObservableObject {
    @Published var vehicle: Vehicle?
    @Published var currentSoc = VehicleService.storedCurrentSoc
    @Published var upcomingTrip: Trip?
    @Published var nearbyChargers: [ChargingStation] = []
    @Published var unreadNotifications = 0
    @Published var isLoading = false
    private var container: AppContainer?
    init(container: AppContainer? = nil) { self.container = container }
    func configure(_ container: AppContainer) { self.container = container }
    func load() async {
        guard let container else { return }
        isLoading = true; defer { isLoading = false }
        await container.vehicleService.load()
        vehicle = container.vehicleService.defaultVehicle
        currentSoc = Soc(container.vehicleService.currentSocPercent)
        await container.notificationService.load()
        unreadNotifications = container.notificationService.unreadCount
        let coord = container.locationService.coordinate ?? LocalData.defaultCoordinate
        await container.chargingService.nearby(coord)
        nearbyChargers = Array(container.chargingService.stations.prefix(3))
    }
}
