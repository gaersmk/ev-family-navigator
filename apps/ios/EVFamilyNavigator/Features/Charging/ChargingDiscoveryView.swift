import SwiftUI
import MapKit

struct ChargingDiscoveryView: View {
    @EnvironmentObject var container: AppContainer
    @State private var searchText = ""
    @State private var searchCentre: GeoCoordinate?
    @State private var searchName: String?
    var body: some View {
        List {
            Section {
                PlaceAutocompleteField(placeholder: "Chargers near…", text: $searchText) { s in
                    if let c = s.coordinate {
                        searchCentre = c; searchName = s.title
                        container.placeHistory.record(name: s.title, coordinate: c)
                        Task { await load() }
                    }
                }
                if let searchName {
                    HStack {
                        Text("Near \(searchName)").font(.subheadline).foregroundStyle(.secondary)
                        Spacer()
                        Button("Near me") { self.searchCentre = nil; self.searchName = nil; searchText = ""; Task { await load() } }
                            .font(.subheadline)
                    }
                }
            }
            Picker("Operator", selection: $container.chargingService.selectedOperator) {
                Text("All operators").tag(String?.none)
                ForEach(OperatorRegistry.all) { op in Text("\(op.name) (\(op.country))").tag(String?.some(op.name)) }
            }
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
            Section {
                Text("All operators (SG + MY)")
                Text("Researched \(OperatorRegistry.researchedDate). Prices are typical and site-specific — check the operator app. SG live availability/price via LTA DataMall when your free key is entered in Settings. Malaysia has no public live feed, so availability there is unknown.")
                    .font(.caption).foregroundStyle(.secondary)
                ForEach(OperatorRegistry.all) { op in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(op.name) — \(op.country)").font(.subheadline.bold())
                        Text("\(op.connectors) • \(op.typicalPrice)")
                            .font(.caption).foregroundStyle(.secondary)
                        Text("Typical price \(op.priceDate), site-specific — check operator app. \(op.liveAvailability ? "Live availability/price via LTA DataMall when key entered in Settings." : "No public live feed — availability unknown, check operator app.")")
                            .font(.caption).foregroundStyle(.secondary)
                        if let w = op.website, let url = URL(string: w) {
                            Link("Operator site / app", destination: url).font(.caption)
                        }
                    }
                }
            }
            Text("SG live availability + price: LTA DataMall (enter free key in Settings). Malaysia: no public live feed exists — availability unknown, check operator app. Prices typical, site-specific.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .navigationTitle("Charging")
        .task { await load() }
        .refreshable { await load() }
    }
    private func load() async {
        await container.chargingService.nearby(searchCentre ?? container.locationService.coordinate ?? LocalData.defaultCoordinate)
    }
    private func subtitle(for s: ChargingStation) -> String {
        var parts: [String] = []
        if let op = OperatorRegistry.match(operatorName: s.operatorName, stationName: s.name) {
            parts.append(op.name)
        } else if let o = s.operatorName, !o.isEmpty { parts.append(o) }
        if s.maxKw > 0 { parts.append("\(Int(s.maxKw)) kW") }
        if s.source == "ltaDataMall" && !s.chargers.isEmpty {
            parts.append("\(s.availableCount)/\(s.chargers.count) available (live)")
            if let price = s.chargers.compactMap({ $0.pricePerKwh }).first {
                parts.append(String(format: "S$%.2f/kWh", price.major))
            }
        } else if let op = OperatorRegistry.match(operatorName: s.operatorName, stationName: s.name) {
            parts.append(op.typicalPrice)
            parts.append("Availability: check operator app")
        } else {
            parts.append("Availability unknown")
        }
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
                     : "Availability unknown unless shown live from LTA DataMall (SG, key in Settings).")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if let op = OperatorRegistry.match(operatorName: station.operatorName, stationName: station.name) {
                Section("Operator") {
                    Text("\(op.name) (\(op.country)) • \(op.connectors)")
                    Text(op.typicalPrice).font(.footnote).foregroundStyle(.secondary)
                    Text("Typical price \(op.priceDate), site-specific — check app. \(station.source == "ltaDataMall" ? "Live availability/price from LTA DataMall." : "Availability: check operator app (no public live feed).")")
                        .font(.footnote).foregroundStyle(.secondary)
                    if let w = op.website, let url = URL(string: w) { Link("Open operator site / app", destination: url) }
                }
            }
            if !station.chargers.isEmpty {
                Section("Chargers") {
                    ForEach(station.chargers) { c in
                        HStack { Text(c.connector.displayName); Spacer(); Text("\(Int(c.maxKw)) kW"); Text(c.status.displayLabel).font(.caption) }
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
                                                                    startSoc: VehicleService.storedCurrentSoc, childAges: [], avoidTolls: false) {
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
