import Foundation
import SwiftUI

/// Waze-inspired traffic, built on our own data:
/// - Crowdsourced reports (accident, hazard, police, closure...) stored on
///   device now, synced to the backend when it is deployed. Reports expire
///   and can be confirmed "still there" or marked gone, like Waze.
/// - Live Singapore incidents from LTA DataMall when the user has entered
///   their free AccountKey in Settings. Key is stored on the phone only.
@MainActor
final class TrafficService: ObservableObject {
    @Published var alerts: [TrafficAlert] = []
    @Published var error: String?
    private let api: APIClientProtocol
    private let localKey = "localTrafficReports.v1"
    init(api: APIClientProtocol) {
        self.api = api
        alerts = loadLocal()
    }
    var activeAlerts: [TrafficAlert] { alerts.filter { !$0.isExpired && $0.status == .active } }

    func loadAlongRoute(routeId: UUID) async {
        if let fetched: [TrafficAlert] = try? await api.get("v1/traffic/alerts", query: ["route_id": routeId.uuidString]),
           !fetched.isEmpty {
            alerts = fetched
        }
    }

    @discardableResult
    func report(_ submission: TrafficReportSubmission) async -> Bool {
        let alert = TrafficAlert(kind: submission.kind,
                                 title: submission.kind.displayTitle,
                                 detail: submission.detail,
                                 coordinate: submission.coordinate,
                                 roadName: submission.roadName,
                                 expiresAt: Date().addingTimeInterval(60 * 60))
        alerts.insert(alert, at: 0)
        saveLocal()
        struct Resp: Decodable { let id: UUID }
        return (try? await api.post("v1/traffic/reports", body: submission) as Resp) != nil
    }

    func confirm(_ alert: TrafficAlert, stillThere: Bool) async {
        if stillThere {
            if let i = alerts.firstIndex(where: { $0.id == alert.id }) {
                alerts[i].confirmations += 1
                alerts[i].trustScore = min(100, alerts[i].trustScore + 10)
                alerts[i].expiresAt = Date().addingTimeInterval(60 * 60)
            }
        } else {
            alerts.removeAll { $0.id == alert.id }
        }
        saveLocal()
        struct Req: Encodable { let alertId: UUID; let stillThere: Bool }
        _ = try? await api.post("v1/traffic/reports/confirm", body: Req(alertId: alert.id, stillThere: stillThere)) as TrafficAlert
    }

    /// Live incidents from LTA DataMall (updates about every 2 minutes).
    /// Returns the number loaded, or nil when no key is set / request fails.
    func loadLiveIncidents() async -> Int? {
        guard let key = UserDefaults.standard.string(forKey: "ltaDataMallKey"),
              !key.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        var req = URLRequest(url: URL(string: "https://datamall2.mytransport.sg/ltaodataservice/TrafficIncidents")!)
        req.setValue(key, forHTTPHeaderField: "AccountKey")
        req.setValue("application/json", forHTTPHeaderField: "accept")
        req.timeoutInterval = 10
        struct Payload: Decodable {
            struct Item: Decodable {
                let type: String
                let latitude: Double
                let longitude: Double
                let message: String
                enum CodingKeys: String, CodingKey {
                    case type = "Type"
                    case latitude = "Latitude"
                    case longitude = "Longitude"
                    case message = "Message"
                }
            }
            let value: [Item]
        }
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else { return nil }
        let live = payload.value.map { item in
            TrafficAlert(kind: Self.kind(forLtaType: item.type),
                         title: item.type,
                         detail: item.message,
                         coordinate: GeoCoordinate(latitude: item.latitude, longitude: item.longitude),
                         trustScore: 90,
                         expiresAt: Date().addingTimeInterval(30 * 60))
        }
        // Keep the user's own reports, replace previous live incidents.
        alerts = alerts.filter { $0.trustScore < 90 } + live
        saveLocal()
        return live.count
    }
    private static func kind(forLtaType type: String) -> TrafficAlertKind {
        switch type.lowercased() {
        case let t where t.contains("breakdown"): return .breakdown
        case let t where t.contains("accident"): return .accident
        case let t where t.contains("roadwork") || t.contains("construction"): return .construction
        case let t where t.contains("heavy"): return .congestion
        case let t where t.contains("block") || t.contains("diversion") || t.contains("closure"): return .closure
        case let t where t.contains("weather") || t.contains("flood"): return .flood
        default: return .hazard
        }
    }
    private func loadLocal() -> [TrafficAlert] {
        guard let data = UserDefaults.standard.data(forKey: localKey),
              let decoded = try? JSONDecoder().decode([TrafficAlert].self, from: data) else { return [] }
        return decoded.filter { !$0.isExpired }
    }
    private func saveLocal() {
        if let data = try? JSONEncoder().encode(activeAlerts) {
            UserDefaults.standard.set(data, forKey: localKey)
        }
    }
}

extension TrafficAlertKind {
    var displayTitle: String {
        switch self {
        case .congestion: return "Heavy traffic"
        case .accident: return "Accident"
        case .hazard: return "Hazard"
        case .roadblock: return "Roadblock"
        case .police: return "Police"
        case .speedCamera: return "Speed camera"
        case .construction: return "Roadworks"
        case .flood: return "Flooding"
        case .closure: return "Road closed"
        case .breakdown: return "Vehicle breakdown"
        }
    }
    var systemImage: String {
        switch self {
        case .congestion: return "car.2.fill"
        case .accident: return "car.side.rear.and.collision.and.car.side.front"
        case .hazard: return "exclamationmark.triangle.fill"
        case .roadblock: return "hand.raised.fill"
        case .police: return "shield.fill"
        case .speedCamera: return "camera.fill"
        case .construction: return "cone.fill"
        case .flood: return "water.waves"
        case .closure: return "xmark.octagon.fill"
        case .breakdown: return "wrench.and.screwdriver.fill"
        }
    }
    /// Distinct pin colour per kind so alerts are told apart at a glance.
    var tintColor: Color {
        switch self {
        case .congestion: return .purple
        case .accident: return .red
        case .hazard: return .orange
        case .roadblock: return .indigo
        case .police: return .blue
        case .speedCamera: return .pink
        case .construction: return .yellow
        case .flood: return .cyan
        case .closure: return .black
        case .breakdown: return .brown
        }
    }
    /// Icon colour on top of tintColor (black on yellow/cyan for contrast).
    var pinForeground: Color {
        switch self {
        case .construction, .flood: return .black
        default: return .white
        }
    }
}
