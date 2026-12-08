import SwiftUI
struct NotificationsView: View {
    @EnvironmentObject var container: AppContainer
    var body: some View {
        List(container.notificationService.notifications) { n in
            HStack(alignment: .top) {
                Image(systemName: n.kind == .lowBattery ? "battery.25" : n.kind == .trafficAlert ? "exclamationmark.triangle" : "bell")
                    .foregroundStyle(n.isRead ? .secondary : .green)
                VStack(alignment: .leading) {
                    Text(n.title).font(.headline)
                    Text(n.body).font(.subheadline).foregroundStyle(.secondary)
                    Text(n.createdAt, style: .relative).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if !n.isRead { Circle().fill(Color.green).frame(width: 8, height: 8) }
            }
            .contentShape(Rectangle())
            .onTapGesture { Task { await container.notificationService.markRead(n) } }
        }
        .navigationTitle("Notifications")
        .task { await container.notificationService.load() }
    }
}
