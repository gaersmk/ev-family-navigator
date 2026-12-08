import Foundation
@MainActor
final class NotificationService: ObservableObject {
    @Published var notifications: [AppNotification] = []
    @Published var unreadCount = 0
    private let api: APIClientProtocol
    init(api: APIClientProtocol) { self.api = api }
    func load() async {
        notifications = (try? await api.get("v1/notifications", query: [:])) ?? []
        unreadCount = notifications.filter { !$0.isRead }.count
    }
    func markRead(_ n: AppNotification) async {
        struct Empty: Encodable {}
        _ = try? await api.post("v1/notifications/\(n.id)/read", body: Empty()) as AppNotification
        if let i = notifications.firstIndex(of: n) { notifications[i].isRead = true; unreadCount = max(0, unreadCount - 1) }
    }
}
