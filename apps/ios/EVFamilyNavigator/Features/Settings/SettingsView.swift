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
    @AppStorage("googlePlacesKey") var googlePlacesKey = ""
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
                Picker(selection: $preferredConnector) {
                    Text("CCS2").tag("CCS")
                    Text("Type 2").tag("Type2")
                    Text("CHAdeMO").tag("CHAdeMO")
                    Text("NACS").tag("NACS")
                } label: {
                    HStack(spacing: 6) {
                        Text("My connector")
                        InfoButton(title: "My connector", message: "Chargers with known connectors are sorted/filtered to yours, like Waze plug-type search. Unknown-connector stations still show.")
                    }
                }
            }
            Section("Live data keys (stored on this phone only)") {
                HStack(spacing: 6) {
                    SecureField("LTA DataMall AccountKey", text: $ltaDataMallKey)
                    InfoButton(title: "LTA DataMall AccountKey", message: "Free from datamall.lta.gov.sg — live Singapore traffic incidents (about every 2 minutes), parking lots and EV charging availability/prices. Stored on this phone only.")
                }
                HStack(spacing: 6) {
                    SecureField("OpenChargeMap API key", text: $openChargeMapKey)
                    InfoButton(title: "OpenChargeMap API key", message: "Free from openchargemap.org — charger connector, power, status and exact station photos where listed. Stored on this phone only.")
                }
                HStack(spacing: 6) {
                    SecureField("Google Places API key (photos)", text: $googlePlacesKey)
                    InfoButton(title: "Google Places API key", message: "Optional, for charging-station photos where OpenChargeMap has none. Needs a Google Cloud billing account with Places API (New) enabled and a restricted API key. First 1,000 photo requests/month free, then US$7 per 1,000; the app caps lookups and caches photos to stay in the free tier. Stored on this phone only — never sent to Muse or committed.")
                }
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
                HStack(spacing: 6) {
                    Text("EV Family Navigator • Singapore launch")
                    Spacer()
                    InfoButton(title: "About", message: "Location is used only for routing and nearby search. API keys stay on this phone. ERP rates as of \(TollData.ratesAsOf); PLUS tolls are Class 1 segment estimates. Speed limits are estimates from LTA general rules — posted signs govern. Map data © Apple Maps.")
                }
            }
        }.navigationTitle("Settings")
    }
}
