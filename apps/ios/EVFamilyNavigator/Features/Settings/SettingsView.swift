import SwiftUI
struct SettingsView: View {
    @EnvironmentObject var container: AppContainer
    @AppStorage("routePreference") var routePreference = "fastest"
    @AppStorage("preferredConnector") var preferredConnector = "CCS"
    @AppStorage("avoidTolls") var avoidTolls = false
    @AppStorage("voiceGuidance") var voiceGuidance = true
    @AppStorage("lessChattyVoice") var lessChattyVoice = false
    @AppStorage("childReminder") var childReminder = false
    @AppStorage("overSpeedVoice") var overSpeedVoice = true
    @AppStorage("offlineMapsEnabled") var offlineMaps = false
    @AppStorage("unitSystem") var unitSystem = "metric"
    @AppStorage("ltaDataMallKey") var ltaDataMallKey = ""
    @AppStorage("openChargeMapKey") var openChargeMapKey = ""
    var body: some View {
        Form {
            Section("Preferred route") {
                Picker("Route preference", selection: $routePreference) {
                    Text("Fastest (live traffic)").tag("fastest")
                    Text("Avoid tolls").tag("avoidTolls")
                    Text("EV efficient").tag("evEfficient")
                    Text("Family comfort").tag("familyComfort")
                }
                Toggle("Avoid tolls", isOn: $avoidTolls)
                Toggle("Voice guidance", isOn: $voiceGuidance)
                Toggle("Less chatty voice (turns + arrival only)", isOn: $lessChattyVoice)
                Toggle("Child reminder on arrival", isOn: $childReminder)
                Toggle("Over-speed voice warning", isOn: $overSpeedVoice)
                Picker("Units", selection: $unitSystem) { Text("Metric").tag("metric"); Text("Imperial").tag("imperial") }
            }
            Section("Charging") {
                Picker("My connector", selection: $preferredConnector) {
                    Text("CCS2").tag("CCS")
                    Text("Type 2").tag("Type2")
                    Text("CHAdeMO").tag("CHAdeMO")
                    Text("NACS").tag("NACS")
                }
                Text("Chargers with known connectors are filtered to yours, like Waze plug-type search.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Live data keys (stored on this phone only)") {
                SecureField("LTA DataMall AccountKey", text: $ltaDataMallKey)
                Text("Free from datamall.lta.gov.sg — live Singapore traffic incidents, updated about every 2 minutes.")
                    .font(.caption).foregroundStyle(.secondary)
                SecureField("OpenChargeMap API key", text: $openChargeMapKey)
                Text("Free from openchargemap.org — charger connector, power and status where listed.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Offline maps") {
                Toggle("Enable offline maps", isOn: $offlineMaps)
                ForEach(container.offlineMapService.downloadedRegions) { r in Text(r.name) }
                Button("Download Singapore region") { Task { await container.offlineMapService.download(regionName: "Singapore", coordinate: GeoCoordinate(latitude: 1.3521, longitude: 103.8198)) } }
            }
            Section("Account") {
                NavigationLink(destination: ProfileView()) { Text("Profile & vehicles") }
                NavigationLink(destination: NotificationsView()) { Text("Notifications") }
                Button("Sign out", role: .destructive) {
                    Task { await container.authService.signOut(); container.session = .signedOut }
                }
            }
            Section("About") {
                Text("EV Family Navigator • Singapore launch")
                Text("Privacy: location is used only for routing and nearby search. API keys stay on this phone.")
                Text("ERP rates as of \(TollData.ratesAsOf); PLUS tolls are Class 1 segment estimates. Speed limits are estimates from LTA general rules — posted signs govern. Map data © Apple Maps.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle("Settings")
    }
}
