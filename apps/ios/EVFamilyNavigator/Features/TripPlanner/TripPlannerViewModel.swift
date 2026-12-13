import Foundation
import UserNotifications
@MainActor
final class TripPlannerViewModel: ObservableObject {
    @Published var originName = ""
    @Published var destinationName = ""
    @Published var startSoc = VehicleService.storedCurrentSoc
    @Published var childAges: [Int] = []
    @Published var avoidTolls = false
    @Published var plannedTrip: Trip?
    @Published var isPlanning = false
    @Published var error: String?
    @Published var routeOptions: [RouteOption] = []
    @Published var selectedOptionIndex = 0
    @Published var leaveLaterEnabled = false
    @Published var arrivalTime = Date().addingTimeInterval(3600)
    @Published var bufferMinutes = 15
    @Published var leaveLaterMessage: String?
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
        if let t = plannedTrip {
            container.placeHistory.record(name: t.destination.name, coordinate: t.destination.coordinate)
            // Destination parking suggestions (cheapest + most convenient
            // within 1 km); loads in background so Start navigation is
            // not blocked.
            Task { await container.destinationParking.loadIfNeeded(for: t) }
        }
        routeOptions = container.tripService.routeOptions
        selectedOptionIndex = container.tripService.selectedOptionIndex
        error = container.tripService.error
    }
    func selectOption(_ index: Int) {
        guard routeOptions.indices.contains(index), let container else { return }
        selectedOptionIndex = index
        container.tripService.selectOption(index)
        plannedTrip = routeOptions[index].trip
    }
    /// Estimated departure for the chosen arrival time (estimate only:
    /// uses planned duration, no historical traffic prediction).
    var estimatedDeparture: Date? {
        guard let mins = plannedTrip?.totalMinutes else { return nil }
        return arrivalTime.addingTimeInterval(-Double(mins + bufferMinutes) * 60)
    }
    func scheduleLeaveLaterReminder() async {
        guard let departure = estimatedDeparture, let trip = plannedTrip else {
            leaveLaterMessage = "Plan a trip first."
            return
        }
        guard departure > Date() else {
            leaveLaterMessage = "Estimated departure \(departure.formatted(date: .omitted, time: .shortened)) has passed — leave now or pick a later arrival."
            return
        }
        let centre = UNUserNotificationCenter.current()
        let granted = (try? await centre.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else {
            leaveLaterMessage = "Notifications are off. Enable them in iPhone Settings to get the leave-by alert. Estimated departure: \(departure.formatted(date: .omitted, time: .shortened))."
            return
        }
        centre.removePendingNotificationRequests(withIdentifiers: ["leaveLater"])
        let content = UNMutableNotificationContent()
        content.title = "Time to leave"
        content.body = "Leave now for \(trip.destination.name) to arrive by \(arrivalTime.formatted(date: .omitted, time: .shortened)) (estimate, includes \(bufferMinutes) min buffer)."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: departure),
            repeats: false)
        do {
            try await centre.add(UNNotificationRequest(identifier: "leaveLater", content: content, trigger: trigger))
            leaveLaterMessage = "Reminder set for \(departure.formatted(date: .abbreviated, time: .shortened)) (estimate)."
        } catch {
            leaveLaterMessage = "Could not set reminder: \(error.localizedDescription)"
        }
    }
}
