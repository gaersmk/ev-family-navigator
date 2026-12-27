import SwiftUI
import MapKit

struct HomeView: View {
    @EnvironmentObject var container: AppContainer
    @StateObject private var vm: HomeViewModel
    init() { _vm = StateObject(wrappedValue: HomeViewModel()) }
    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12: return "Good morning"
        case 12..<18: return "Good afternoon"
        default: return "Good evening"
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Planning-screen hero: Mystic Purple ambient gradient,
                // green battery ring. No hotlinked car photo (licensing);
                // a bundled/own photo can replace the gradient later.
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(greeting).font(.title2.bold()).foregroundStyle(.white)
                        Text(container.vehicleService.defaultVehicle.map { "\($0.make) \($0.model)" } ?? "Add your vehicle")
                            .font(.headline).foregroundStyle(.white)
                        if container.vehicleService.defaultVehicle?.make == "Dongfeng" {
                            Text("Mystic Purple").font(.caption.bold())
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        HStack(spacing: 8) {
                            PulsingBolt()
                            Text("Ready when you are").font(.caption)
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                    Spacer()
                    SocRing(soc: vm.currentSoc)
                }
                .padding(16)
                .background(
                    LinearGradient(colors: [EVTheme.ambientTop, EVTheme.mysticPurple.opacity(0.65)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 24))
                if let trip = container.activeTrip {
                    Button {
                        container.selectedTab = 1
                    } label: {
                        Label("Continue to \(trip.destination.name)", systemImage: "location.north.fill")
                            .frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent)
                } else {
                    Button {
                        container.selectedTab = 2
                    } label: {
                        Label("Plan a trip", systemImage: "plus").frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent)
                }
                NavigationLink(destination: FavoritesView()) {
                    Label("Saved places", systemImage: "bookmark.fill")
                        .lineLimit(1).frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Nearest chargers").font(.headline)
                    Text("Live locations from Apple Maps and, with your LTA DataMall key in Settings, live SG availability/prices. Demo data is labelled and is not a real listing.")
                        .font(.caption).foregroundStyle(.secondary)
                    ForEach(vm.nearbyChargers) { s in
                        NavigationLink(destination: ChargingStationDetailView(station: s)) {
                            ChargingStationCard(
                                station: s,
                                distanceMetres: s.coordinate.distance(
                                    to: container.locationService.coordinate
                                        ?? LocalData.defaultCoordinate))
                        }
                        .buttonStyle(.plain)
                    }
                    if vm.nearbyChargers.isEmpty { Text("No chargers nearby yet — enable location.").font(.footnote).foregroundStyle(.secondary) }
                }
                HStack(spacing: 12) {
                    NavigationLink(destination: NotificationsView()) {
                        Label("Alerts \(vm.unreadNotifications)", systemImage: "bell")
                            .lineLimit(1).frame(maxWidth: .infinity)
                    }
                    NavigationLink(destination: ProfileView()) {
                        Label("Profile", systemImage: "person")
                            .lineLimit(1).frame(maxWidth: .infinity)
                    }
                    NavigationLink(destination: SettingsView()) {
                        Label("Settings", systemImage: "gear")
                            .lineLimit(1).frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.bordered)
                .font(.subheadline)
            }.padding(16)
        }
        .background(AmbientBackground())
        .navigationTitle("Home")
        .task { vm.configure(container); await vm.load() }
        .onAppear { container.locationService.requestPermission(); container.locationService.start() }
    }
}
struct TripDetailView: View {
    let trip: Trip
    @EnvironmentObject var container: AppContainer
    private var destinationName: String { DisplayFormat.placeName(trip.destination.name) }
    var body: some View {
        List {
            Section {
                LabeledContent {
                    Text(destinationName).multilineTextAlignment(.trailing)
                } label: { Label("Destination", systemImage: "flag.checkered") }
                LabeledContent {
                    Text("\(Int(trip.startSoc.percent))%")
                } label: { Label("Start charge", systemImage: "battery.100percent") }
                LabeledContent {
                    Text(trip.arrivalSoc.map { "\(Int($0.percent))%" } ?? "—")
                } label: { Label("Arrival charge", systemImage: "battery.50percent") }
                LabeledContent {
                    Text(DisplayFormat.duration(minutes: trip.totalMinutes))
                } label: { Label("Total time", systemImage: "clock.fill") }
                if let d = trip.drivingMinutes {
                    LabeledContent {
                        Text(DisplayFormat.duration(minutes: d))
                    } label: { Label("Driving", systemImage: "car.fill") }
                }
                if let c = trip.chargingMinutes, c > 0 {
                    LabeledContent {
                        Text(DisplayFormat.duration(minutes: c))
                    } label: { Label("Charging", systemImage: "bolt.fill") }
                }
                LabeledContent {
                    Text("S$\(String(format: "%.2f", trip.totalCost.major))")
                } label: { Label("Estimated cost", systemImage: "dollarsign.circle.fill") }
            }
            if !trip.waypoints.isEmpty {
                Section("Itinerary") {
                    ForEach(trip.waypoints) { w in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: w.kind.systemImage)
                                .foregroundStyle(.green)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(w.kind.displayLabel)
                                    .font(.caption.bold())
                                    .foregroundStyle(.secondary)
                                Text(DisplayFormat.placeName(w.name))
                            }
                        }
                    }
                }
            }
            Section {
                Button {
                    container.activeTrip = trip
                    container.selectedTab = 1
                } label: {
                    Text("Start navigation")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .navigationTitle("To \(destinationName)")
        .navigationBarTitleDisplayMode(.inline)
    }
}
