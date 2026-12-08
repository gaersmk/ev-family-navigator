import SwiftUI
import MapKit

struct HomeView: View {
    @EnvironmentObject var container: AppContainer
    @StateObject private var vm: HomeViewModel
    init() { _vm = StateObject(wrappedValue: HomeViewModel()) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Good morning").font(.title2.bold())
                        Text(container.vehicleService.defaultVehicle.map { "\($0.make) \($0.model)" } ?? "Add your vehicle")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    SocRing(soc: vm.currentSoc)
                }
                if let trip = vm.upcomingTrip {
                    NavigationLink(destination: TripDetailView(trip: trip)) {
                        Label("Next trip: \(trip.destination.name)", systemImage: "route").frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent)
                } else {
                    NavigationLink(destination: TripPlannerView()) {
                        Label("Plan a trip", systemImage: "plus").frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent)
                }
                Section("Nearest chargers") {
                    ForEach(vm.nearbyChargers) { s in
                        NavigationLink(destination: ChargingStationDetailView(station: s)) {
                            HStack { Text(s.name); Spacer(); ScoreBadge(score: s.confidenceScore); Text("\(Int(s.maxKw)) kW").font(.caption) }
                        }
                    }
                    if vm.nearbyChargers.isEmpty { Text("No chargers nearby yet — enable location.").font(.footnote).foregroundStyle(.secondary) }
                }
                HStack(spacing: 12) {
                    NavigationLink(destination: NotificationsView()) { Label("Alerts \(vm.unreadNotifications)", systemImage: "bell") }
                    NavigationLink(destination: ProfileView()) { Label("Profile", systemImage: "person") }
                    NavigationLink(destination: SettingsView()) { Label("Settings", systemImage: "gear") }
                }.buttonStyle(.bordered)
            }.padding()
        }
        .navigationTitle("Home")
        .task { vm.configure(container); await vm.load() }
        .onAppear { container.locationService.requestPermission(); container.locationService.start() }
    }
}
struct TripDetailView: View {
    let trip: Trip
    var body: some View {
        List {
            Text("Destination: \(trip.destination.name)")
            Text("Start SoC: \(Int(trip.startSoc.percent))%")
            Text("Arrival SoC: \(trip.arrivalSoc.map { String(Int($0.percent)) } ?? "—")%")
            Text("Total: \(trip.totalMinutes.map { String($0) } ?? "—") min")
            ForEach(trip.waypoints) { w in Text("\(w.kind.rawValue): \(w.name)") }
        }.navigationTitle(trip.name ?? "Trip")
    }
}
