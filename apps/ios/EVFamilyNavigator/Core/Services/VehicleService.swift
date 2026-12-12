import Foundation
@MainActor
final class VehicleService: ObservableObject {
    @Published var vehicles: [Vehicle] = [LocalData.vehicle]
    @Published var selected: Vehicle? = LocalData.vehicle
    @Published var isLoading = false
    @Published var error: String?
    private let api: APIClientProtocol
    private let cache: DiskCache
    init(api: APIClientProtocol, cache: DiskCache) { self.api = api; self.cache = cache }
    var defaultVehicle: Vehicle? { vehicles.first(where: { $0.isDefault }) ?? vehicles.first }
    func load() async {
        isLoading = true; defer { isLoading = false }
        do {
            let fetched: [Vehicle] = try await api.get("v1/vehicles", query: [:])
            if !fetched.isEmpty { vehicles = fetched }
            selected = defaultVehicle
        } catch {
            // Backend not reachable yet: keep the local demo vehicle so
            // planning works in guest mode.
            if vehicles.isEmpty { vehicles = [LocalData.vehicle] }
            selected = defaultVehicle
        }
    }
    func add(_ vehicle: Vehicle) async {
        do { let created: Vehicle = try await api.post("v1/vehicles", body: vehicle); vehicles.append(created); selected = created }
        catch { vehicles.append(vehicle); selected = vehicle }
    }
}
