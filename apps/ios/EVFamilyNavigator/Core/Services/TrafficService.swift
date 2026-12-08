import Foundation
@MainActor
final class TrafficService: ObservableObject {
    @Published var alerts: [TrafficAlert] = []
    @Published var error: String?
    private let api: APIClientProtocol
    init(api: APIClientProtocol) { self.api = api }
    func loadAlongRoute(routeId: UUID) async {
        alerts = (try? await api.get("v1/traffic/alerts", query: ["route_id": routeId.uuidString])) ?? []
    }
    func report(_ submission: TrafficReportSubmission) async -> Bool {
        struct Resp: Decodable { let id: UUID }
        return (try? await api.post("v1/traffic/reports", body: submission) as Resp) != nil
    }
    func confirm(_ alert: TrafficAlert, stillThere: Bool) async {
        struct Req: Encodable { let alertId: UUID; let stillThere: Bool }
        _ = try? await api.post("v1/traffic/reports/confirm", body: Req(alertId: alert.id, stillThere: stillThere)) as TrafficAlert
    }
}
