import Foundation
@MainActor
final class FamilyService: ObservableObject {
    @Published var stops: [FamilyStop] = []
    @Published var comfort: FamilyComfortScore?
    @Published var isLoading = false
    @Published var error: String?
    private let api: APIClientProtocol
    init(api: APIClientProtocol) { self.api = api }
    func stopsAlongRoute(tripId: UUID, childAges: [Int]) async {
        isLoading = true; defer { isLoading = false }
        stops = (try? await api.get("v1/family/stops", query: ["trip_id": tripId.uuidString])) ?? []
    }
    func comfortScore(tripId: UUID) async {
        comfort = try? await api.get("v1/family/comfort/\(tripId.uuidString)", query: [:])
    }
}
