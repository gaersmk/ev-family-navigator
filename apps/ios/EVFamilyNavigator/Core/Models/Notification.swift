import Foundation

public enum NotificationKind: String, Codable, CaseIterable, Sendable {
    case chargingComplete, lowBattery, trafficAlert, chargerAvailable, tripReminder, priceDrop, familyStopSuggestion, system
}
public struct AppNotification: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userId: UUID
    public var kind: NotificationKind
    public var title: String
    public var body: String
    public var deepLink: String?
    public var isRead: Bool
    public var createdAt: Date
    public init(id: UUID = UUID(), userId: UUID, kind: NotificationKind, title: String, body: String, deepLink: String? = nil, isRead: Bool = false, createdAt: Date = Date()) {
        self.id = id; self.userId = userId; self.kind = kind; self.title = title; self.body = body
        self.deepLink = deepLink; self.isRead = isRead; self.createdAt = createdAt
    }
}
