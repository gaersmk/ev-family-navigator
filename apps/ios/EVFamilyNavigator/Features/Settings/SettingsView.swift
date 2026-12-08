import SwiftUI
struct SettingsView: View {
    @EnvironmentObject var container: AppContainer
    @AppStorage("avoidTolls") var avoidTolls = false
    @AppStorage("voiceGuidance") var voiceGuidance = true
    @AppStorage("offlineMapsEnabled") var offlineMaps = false
    @AppStorage("unitSystem") var unitSystem = "metric"
    var body: some View {
        Form {
            Section("Navigation") {
                Toggle("Avoid tolls", isOn: $avoidTolls)
                Toggle("Voice guidance", isOn: $voiceGuidance)
                Picker("Units", selection: $unitSystem) { Text("Metric").tag("metric"); Text("Imperial").tag("imperial") }
            }
            Section("Offline maps") {
                Toggle("Enable offline maps", isOn: $offlineMaps)
                ForEach(container.offlineMapService.downloadedRegions, id: \.self) { r in Text(r) }
                Button("Download Singapore region") { Task { await container.offlineMapService.download(regionName: "Singapore", coordinate: GeoCoordinate(latitude: 1.3521, longitude: 103.8198)) } }
            }
            Section("Account") {
                NavigationLink(destination: ProfileView()) { Text("Profile & vehicles") }
                NavigationLink(destination: NotificationsView()) { Text("Notifications") }
                Button("Sign out", role: .destructive) {
                    Task { await container.authService.signOut(); container.session = .signedOut }
                }
            }
            Section("About") { Text("EV Family Navigator 1.0 (Phase 3) • Singapore launch"); Text("Privacy: location is used only for routing and nearby search.") }
        }.navigationTitle("Settings")
    }
}
