import Foundation
@MainActor
final class ChargingService: ObservableObject {
    @Published var stations: [ChargingStation] = LocalData.chargers(near: LocalData.defaultCoordinate)
    @Published var isLoading = false
    @Published var error: String?
    @Published var filter: ChargeFilter = .all
    enum ChargeFilter: String, CaseIterable { case all = "All", fastest = "Fastest", cheapest = "Cheapest", mostReliable = "Most reliable" }
    private let api: APIClientProtocol
    init(api: APIClientProtocol) { self.api = api }
    func nearby(_ coordinate: GeoCoordinate, radiusMetres: Int = 5000) async {
        isLoading = true; defer { isLoading = false }
        do {
            let fetched: [ChargingStation] = try await api.get("v1/charging/stations/nearby", query: ["lat": "\(coordinate.latitude)", "lng": "\(coordinate.longitude)", "radius_m": "\(radiusMetres)"])
            stations = fetched.isEmpty ? LocalData.chargers(near: coordinate) : fetched
        } catch {
            // Demo chargers, nearest first. Not live availability.
            stations = LocalData.chargers(near: coordinate)
        }
    }
    var filtered: [ChargingStation] {
        switch filter {
        case .all: return stations
        case .fastest: return stations.sorted { $0.maxKw > $1.maxKw }
        case .cheapest: return stations.sorted { ($0.chargers.first?.pricePerKwh?.minorUnits ?? .max) < ($1.chargers.first?.pricePerKwh?.minorUnits ?? .max) }
        case .mostReliable: return stations.sorted { $0.confidenceScore > $1.confidenceScore }
        }
    }
    func startSession(station: ChargingStation, vehicle: Vehicle, startSoc: Soc, targetSoc: Soc) async -> ChargingSession? {
        struct Req: Encodable { let stationId: UUID; let startSocPercent: Double; let targetSocPercent: Double }
        return try? await api.post("v1/charging/sessions", body: Req(stationId: station.id, startSocPercent: startSoc.percent, targetSocPercent: targetSoc.percent))
    }
}
