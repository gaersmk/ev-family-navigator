import Foundation
@MainActor
final class TripPlannerService: ObservableObject {
    @Published var currentTrip: Trip?
    @Published var isPlanning = false
    @Published var error: String?
    private let api: APIClientProtocol
    private let location: LocationService
    init(api: APIClientProtocol, location: LocationService) { self.api = api; self.location = location }
    func plan(origin: Waypoint, destination: Waypoint, vehicle: Vehicle, startSoc: Soc, childAges: [Int], avoidTolls: Bool) async -> Trip? {
        isPlanning = true; defer { isPlanning = false }
        struct Req: Encodable {
            let originName: String; let originLat: Double; let originLng: Double
            let destinationName: String; let destLat: Double; let destLng: Double
            let vehicleId: UUID; let startSocPercent: Double; let minArrivalSocPercent: Double
            let childAges: [Int]; let avoidTolls: Bool; let connectorTypes: [String]
        }
        let req = Req(originName: origin.name, originLat: origin.coordinate.latitude, originLng: origin.coordinate.longitude,
                      destinationName: destination.name, destLat: destination.coordinate.latitude, destLng: destination.coordinate.longitude,
                      vehicleId: vehicle.id, startSocPercent: startSoc.percent, minArrivalSocPercent: 20,
                      childAges: childAges, avoidTolls: avoidTolls, connectorTypes: vehicle.connectorTypes.map { $0.rawValue })
        do {
            let trip: Trip = try await api.post("v1/trips/plan", body: req)
            currentTrip = trip; return trip
        } catch { self.error = error.localizedDescription; return nil }
    }
    func loadHistory() async -> [Trip] {
        (try? await api.get("v1/trips", query: [:])) ?? []
    }
    func cancel(_ trip: Trip) async {
        struct Empty: Encodable {}
        _ = try? await api.post("v1/trips/\(trip.id)/cancel", body: Empty()) as Trip
    }
}
