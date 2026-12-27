import SwiftUI
import MapKit

/// Small translucent glass lot pill, bottom-left of the photo.
/// Caption-size so it never obstructs the station photo (28 Dec 2026).
struct LotPill: View {
    let station: ChargingStation
    private var compactText: String {
        if let lot = station.lotInfo, !lot.trimmingCharacters(in: .whitespaces).isEmpty {
            return lot
        }
        return "Lot not listed"
    }
    var body: some View {
        Text(compactText)
            .font(.caption.bold())
            .lineLimit(1)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.green.opacity(0.55), lineWidth: 1))
            .foregroundStyle(.primary)
            .accessibilityLabel(station.lotInfo.map { "Lot \($0)" }
                ?? "Lot not listed, check signage")
    }
}

/// Station photo with lot pill overlay. No licensed photo yet shows a
/// clearly labelled placeholder — never a fake/example photo.
struct StationPhotoView: View {
    let station: ChargingStation
    var height: CGFloat = 144
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let first = station.photoUrls.first, let url = URL(string: first) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        placeholder
                    default:
                        ZStack { placeholder; ProgressView() }
                    }
                }
            } else {
                placeholder
            }
            LotPill(station: station).padding(8)
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .clipped()
    }
    private var placeholder: some View {
        ZStack {
            LinearGradient(colors: [EVTheme.ambientTop, EVTheme.mysticPurple.opacity(0.55)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(spacing: 8) {
                PulsingBolt().font(.title)
                Text("No exact photo yet")
                    .font(.caption.bold()).foregroundStyle(.white)
                Text("Photo pending — check signage on arrival")
                    .font(.caption).foregroundStyle(.white.opacity(0.85))
            }.padding(16)
        }
    }
}


/// Locked charging-card format (28 Dec 2026, preview widget-c75919f6):
/// photo container relative, small translucent lot pill absolute
/// bottom-left INSIDE photo (8pt inset), 16pt card padding, name left /
/// distance right same baseline, 12pt sub line, badge left /
/// availability right, green bar below, 8pt grid, max 4 type sizes
/// (32 hero / 16 name / 12 sub+chip), no cut-off at phone width.
struct ChargingStationCard: View {
    let station: ChargingStation
    let distanceMetres: Double?
    private var distanceText: String {
        guard let d = distanceMetres else { return "" }
        return d < 1000 ? "\(Int(d.rounded())) m"
            : String(format: "%.1f km", d / 1000)
    }
    private var subLine: String {
        var parts: [String] = []
        if let op = OperatorRegistry.match(operatorName: station.operatorName,
                                           stationName: station.name) {
            parts.append(op.name)
        } else if let o = station.operatorName, !o.isEmpty { parts.append(o) }
        if station.maxKw > 0 { parts.append("\(Int(station.maxKw)) kW") }
        if let price = station.chargers.compactMap({ $0.pricePerKwh }).first {
            parts.append(String(format: "S$%.2f/kWh", price.major))
        } else if let op = OperatorRegistry.match(operatorName: station.operatorName,
                                                  stationName: station.name) {
            parts.append(op.typicalPrice)
        }
        if station.source == "demo" { parts.append("Demo data") }
        return parts.joined(separator: " · ")
    }
    private var badgeText: String {
        if station.photoUrls.isEmpty { return "Photo pending" }
        if station.photoSourceLabel?.contains("Google") == true { return "Google photo" }
        return "Exact photo"
    }
    private var availabilityText: String {
        if station.source == "ltaDataMall" && !station.chargers.isEmpty {
            return "\(station.availableCount)/\(station.chargers.count) available"
        }
        if station.source == "demo" { return "Demo" }
        return "Check operator app"
    }
    private var availabilityFraction: Double {
        guard !station.chargers.isEmpty else { return 0 }
        return Double(station.availableCount) / Double(station.chargers.count)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            StationPhotoView(station: station, height: 144)
                .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(station.name)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(distanceText)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.green)
                    .lineLimit(1)
            }
            Text(subLine)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(badgeText)
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.purple.opacity(0.35), in: Capsule())
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(availabilityText)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.15))
                    Capsule().fill(
                        LinearGradient(colors: [.green, Color(red: 0.2, green: 1, blue: 0.67)],
                                       startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * availabilityFraction)
                }
            }
            .frame(height: 8)
            .accessibilityLabel(availabilityText)
        }
        .padding(16)
        .background(Color.white.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24)
            .stroke(Color.white.opacity(0.16), lineWidth: 1))
    }
}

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
                    ChargingStationCard(
                        station: s,
                        distanceMetres: s.coordinate.distance(
                            to: searchCentre ?? container.locationService.coordinate
                                ?? LocalData.defaultCoordinate))
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            Section {
                Text("All operators (SG + MY)")
                Text("Researched \(OperatorRegistry.researchedDate). Prices are typical and site-specific — check the operator app. SG live availability/price and lot/level via LTA DataMall when your free key is entered in Settings. Station photos: OpenChargeMap, then Google Places if your key is entered; no photo yet is labelled, never faked. Malaysia has no public live feed, so availability there is unknown.")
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
        .scrollContentBackground(.hidden)
        .background(AmbientBackground())
        .navigationTitle("Charging")
        .task { await load() }
        .refreshable { await load() }
    }
    private func load() async {
        await container.chargingService.nearby(searchCentre ?? container.locationService.coordinate ?? LocalData.defaultCoordinate)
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
                if station.photoUrls.isEmpty {
                    StationPhotoView(station: station, height: 192)
                        .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
                        .listRowInsets(EdgeInsets())
                } else {
                    TabView {
                        ForEach(Array(station.photoUrls.enumerated()), id: \.offset) { _, urlString in
                            ZStack(alignment: .bottomLeading) {
                                if let url = URL(string: urlString) {
                                    AsyncImage(url: url) { phase in
                                        switch phase {
                                        case .success(let image):
                                            image.resizable().scaledToFill()
                                        case .failure:
                                            StationPhotoView(station: station, height: 224)
                                        default:
                                            ZStack {
                                                StationPhotoView(station: station, height: 224)
                                                ProgressView()
                                            }
                                        }
                                    }
                                }
                                LotPill(station: station).padding(8)
                            }
                            .frame(height: 224)
                            .clipped()
                        }
                    }
                    .tabViewStyle(.page)
                    .frame(height: 224)
                    .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
                    .listRowInsets(EdgeInsets())
                }
                if let label = station.photoSourceLabel {
                    Text(label).font(.caption).foregroundStyle(.secondary)
                }
                LabeledContent {
                    Text(station.lotInfo ?? "Not listed — check signage")
                        .multilineTextAlignment(.trailing)
                } label: { Label("Level / lot", systemImage: "parkingsign.square.fill") }
                if let notes = station.accessNotes, !notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Finding it", systemImage: "signpost.right.fill").font(.headline)
                        Text(notes).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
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
        }
        .scrollContentBackground(.hidden)
        .background(AmbientBackground())
        .navigationTitle(station.name)
    }
}
