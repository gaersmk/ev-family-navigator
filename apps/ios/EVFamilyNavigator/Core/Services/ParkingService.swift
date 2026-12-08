import Foundation
@MainActor
final class ParkingService: ObservableObject {
    @Published var facilities: [ParkingFacility] = []
    @Published var isLoading = false
    @Published var error: String?
    private let api: APIClientProtocol
    init(api: APIClientProtocol) { self.api = api }
    func nearby(_ coordinate: GeoCoordinate, destination: GeoCoordinate? = nil, radiusMetres: Int = 2000) async {
        isLoading = true; defer { isLoading = false }
        do { facilities = try await api.get("v1/parking/nearby", query: ["lat": "\(coordinate.latitude)", "lng": "\(coordinate.longitude)", "radius_m": "\(radiusMetres)"]) }
        catch { self.error = error.localizedDescription }
    }
}
