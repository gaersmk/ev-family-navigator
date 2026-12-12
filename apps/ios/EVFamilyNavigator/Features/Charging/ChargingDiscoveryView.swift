import SwiftUI
import MapKit

struct ChargingDiscoveryView: View {
    @EnvironmentObject var container: AppContainer
    var body: some View {
        List {
            Picker("Sort", selection: $container.chargingService.filter) {
                ForEach(ChargingService.ChargeFilter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.pickerStyle(.segmented)
            ForEach(container.chargingService.filtered) { s in
                NavigationLink(destination: ChargingStationDetailView(station: s)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(s.name).font(.headline)
                        Text(subtitle(for: s))
                            .font(.subheadline).foregroundStyle(.secondary)
                        if let w = s.predictedWaitMinutes { Text("Predicted wait ~\(w) min").font(.caption).foregroundStyle(.orange) }
                    }
                }
            }
            Text("Locations from Apple Maps. Live availability, connector type and price need a charging-network feed.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .navigationTitle("Charging")
        .task { await container.chargingService.nearby(container.locationService.coordinate ?? LocalData.defaultCoordinate) }
        .refreshable { await container.chargingService.nearby(container.locationService.coordinate ?? LocalData.defaultCoordinate) }
    }
    private func subtitle(for s: ChargingStation) -> String {
        var parts: [String] = []
        if s.maxKw > 0 { parts.append("\(Int(s.maxKw)) kW") }
        if !s.chargers.isEmpty { parts.append("\(s.availableCount)/\(s.chargers.count) available") }
        if s.source == "demo" { parts.append("Demo data") }
        else if let a = s.address, !a.isEmpty { parts.append(a) }
        else if s.source == "appleMaps" { parts.append("Apple Maps") }
        return parts.joined(separator: " • ")
    }
}
struct ChargingStationDetailView: View {
    let station: ChargingStation
    @EnvironmentObject var container: AppContainer
    @State private var reviews: [Review] = []
    @State private var message: String?
    var body: some View {
        List {
            Section {
                if let a = station.address, !a.isEmpty { Text(a) }
                Text(station.source == "demo"
                     ? "Demo data — not a real charger listing."
                     : "Location from Apple Maps. Live availability is not shown yet.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if !station.chargers.isEmpty {
                Section("Chargers") {
                    ForEach(station.chargers) { c in
                        HStack { Text(c.connector.displayName); Spacer(); Text("\(Int(c.maxKw)) kW"); Text(c.status.rawValue).font(.caption) }
                    }
                }
            }
            Section("Reviews") {
                ForEach(reviews) { r in VStack(alignment: .leading) { Text("★ \(r.rating)"); if let b = r.body { Text(b).font(.subheadline) } } }
                if reviews.isEmpty { Text("No reviews yet.").foregroundStyle(.secondary) }
            }
            Button("Navigate here") {
                Task {
                    guard let vehicle = container.vehicleService.defaultVehicle else { return }
                    let originCoord = container.locationService.coordinate ?? LocalData.defaultCoordinate
                    let origin = Waypoint(kind: .origin, name: "Current location", coordinate: originCoord)
                    let dest = Waypoint(kind: .chargingStop, name: station.name, coordinate: station.coordinate)
                    // Plan by coordinate: use the station name so search resolves nearby,
                    // then hand the trip to the Navigate tab.
                    if let trip = await container.tripService.plan(origin: origin, destination: dest, vehicle: vehicle,
                                                                    startSoc: Soc(80), childAges: [], avoidTolls: false) {
                        container.activeTrip = trip
                        container.selectedTab = 1
                    } else {
                        message = container.tripService.error ?? "Could not plan to this charger."
                    }
                }
            }.buttonStyle(.borderedProminent)
            Button("Open in Apple Maps") {
                let item = MKMapItem(placemark: MKPlacemark(coordinate: station.coordinate.clLocation))
                item.name = station.name
                item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
            }
            if let m = message { Text(m).font(.footnote).foregroundStyle(.red) }
        }.navigationTitle(station.name)
    }
}
