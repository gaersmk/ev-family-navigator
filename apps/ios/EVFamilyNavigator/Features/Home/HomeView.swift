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
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading) {
                        Text(greeting).font(.title2.bold())
                        Text(container.vehicleService.defaultVehicle.map { "\($0.make) \($0.model)" } ?? "Add your vehicle")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    SocRing(soc: vm.currentSoc)
                }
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
                VStack(alignment: .leading, spacing: 12) {
                    Text("Nearest chargers").font(.headline)
                    ForEach(vm.nearbyChargers) { s in
                        NavigationLink(destination: ChargingStationDetailView(station: s)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name).foregroundStyle(.primary)
                                    Text(s.source == "demo" ? "Demo data" : (s.address ?? "Apple Maps"))
                                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                }
                                Spacer()
                                if s.maxKw > 0 {
                                    Text("\(Int(s.maxKw)) kW").font(.caption).foregroundStyle(.secondary)
                                }
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                            }
                        }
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
            }.padding()
        }
        .navigationTitle("Home")
        .task { vm.configure(container); await vm.load() }
        .onAppear { container.locationService.requestPermission(); container.locationService.start() }
    }
}
struct TripDetailView: View {
    let trip: Trip
    @EnvironmentObject var container: AppContainer
    var body: some View {
        List {
            Text("Destination: \(trip.destination.name)")
            Text("Start SoC: \(Int(trip.startSoc.percent))%")
            Text("Arrival SoC: \(trip.arrivalSoc.map { String(Int($0.percent)) } ?? "—")%")
            Text("Total: \(trip.totalMinutes.map { String($0) } ?? "—") min")
            if let d = trip.drivingMinutes { Text("Driving: \(d) min") }
            if let c = trip.chargingMinutes, c > 0 { Text("Charging: \(c) min") }
            Text("Estimated cost: S$\(String(format: "%.2f", trip.totalCost.major))")
            ForEach(trip.waypoints) { w in Text("\(w.kind.rawValue): \(w.name)") }
            Button("Start navigation") {
                container.activeTrip = trip
                container.selectedTab = 1
            }.buttonStyle(.borderedProminent)
        }.navigationTitle(trip.name ?? "Trip")
    }
}
