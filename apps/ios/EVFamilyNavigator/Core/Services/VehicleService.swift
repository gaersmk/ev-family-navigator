import Foundation
@MainActor
final class VehicleService: ObservableObject {
    @Published var vehicles: [Vehicle] = []
    @Published var selected: Vehicle?
    @Published var isLoading = false
    @Published var error: String?
    private let api: APIClientProtocol
    private let cache: DiskCache
    init(api: APIClientProtocol, cache: DiskCache) { self.api = api; self.cache = cache }
    var defaultVehicle: Vehicle? { vehicles.first(where: { $0.isDefault }) ?? vehicles.first }
    func load() async {
        isLoading = true; defer { isLoading = false }
        do { vehicles = try await api.get("v1/vehicles", query: [:]); selected = defaultVehicle }
        catch { self.error = error.localizedDescription }
    }
    func add(_ vehicle: Vehicle) async {
        do { let created: Vehicle = try await api.post("v1/vehicles", body: vehicle); vehicles.append(created); selected = created }
        catch { self.error = error.localizedDescription }
    }
}
