import Foundation

public enum TrafficAlertKind: String, Codable, CaseIterable, Sendable {
    case congestion, accident, hazard, roadblock, police, speedCamera, construction, flood, closure, breakdown
}
public enum TrafficAlertStatus: String, Codable, Sendable {
    case active, expired, rejected, confirmed
}
public struct TrafficAlert: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var reporterId: UUID?
    public var kind: TrafficAlertKind
    public var title: String
    public var detail: String?
    public var coordinate: GeoCoordinate
    public var roadName: String?
    public var direction: String?
    public var trustScore: Int
    public var confirmations: Int
    public var reports: Int
    public var status: TrafficAlertStatus
    public var createdAt: Date
    public var expiresAt: Date
    public init(id: UUID = UUID(), reporterId: UUID? = nil, kind: TrafficAlertKind, title: String, detail: String? = nil, coordinate: GeoCoordinate, roadName: String? = nil, direction: String? = nil, trustScore: Int = 50, confirmations: Int = 0, reports: Int = 1, status: TrafficAlertStatus = .active, createdAt: Date = Date(), expiresAt: Date) {
        self.id = id; self.reporterId = reporterId; self.kind = kind; self.title = title; self.detail = detail
        self.coordinate = coordinate; self.roadName = roadName; self.direction = direction; self.trustScore = trustScore
        self.confirmations = confirmations; self.reports = reports; self.status = status; self.createdAt = createdAt; self.expiresAt = expiresAt
    }
    public var isExpired: Bool { Date() > expiresAt }
}
public struct TrafficReportSubmission: Codable, Sendable {
    public var kind: TrafficAlertKind
    public var coordinate: GeoCoordinate
    public var roadName: String?
    public var detail: String?
}
