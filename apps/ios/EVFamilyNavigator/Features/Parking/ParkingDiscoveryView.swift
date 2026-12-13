import SwiftUI
import MapKit

struct ParkingDiscoveryView: View {
    @EnvironmentObject var container: AppContainer
    @State private var searchText = ""
    @State private var searchCentre: GeoCoordinate?
    @State private var searchName: String?
    var body: some View {
        List {
            Section {
                PlaceAutocompleteField(placeholder: "Parking near…", text: $searchText) { s in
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
            ForEach(container.parkingService.facilities) { f in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(f.name).font(.headline).lineLimit(2)
                        Spacer()
                        if f.hasCharging { Label("EV", systemImage: "bolt.fill").font(.caption) }
                    }
                    if let a = f.address { Text(a).font(.caption).foregroundStyle(.secondary) }
                    Text(detail(for: f)).font(.subheadline).foregroundStyle(.secondary)
                    if let r = f.restrictions { Text(r).font(.caption).foregroundStyle(.secondary) }
                    HStack {
                        Button("Navigate here") {
                            Task {
                                let origin = container.locationService.coordinate ?? LocalData.defaultCoordinate
                                if let trip = await container.tripService.plan(
                                    origin: Waypoint(kind: .origin, name: "Current location", coordinate: origin),
                                    destination: Waypoint(kind: .destination, name: f.name, coordinate: f.coordinate),
                                    vehicle: container.vehicleService.defaultVehicle ?? LocalData.vehicle,
                                    startSoc: VehicleService.storedCurrentSoc, childAges: [], avoidTolls: false) {
                                    container.activeTrip = trip
                                    container.selectedTab = 1
                                }
                            }
                        }.font(.subheadline)
                        Spacer()
                        Button("Apple Maps") {
                            let item = MKMapItem(placemark: MKPlacemark(coordinate: f.coordinate.clLocation))
                            item.name = f.name
                            item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
                        }.font(.subheadline)
                    }
                }
            }
            if container.parkingService.facilities.isEmpty && !container.parkingService.isLoading {
                Text("No parking loaded yet. Pull to refresh, or add your free LTA DataMall key in Settings for live lots.")
                    .foregroundStyle(.secondary)
            }
            if let note = container.parkingService.sourceNote {
                Text(note).font(.caption).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Parking")
        .task { await load() }
        .refreshable { await load() }
    }
    private func load() async {
        await container.parkingService.nearby(searchCentre ?? container.locationService.coordinate ?? LocalData.defaultCoordinate)
    }
    private func detail(for f: ParkingFacility) -> String {
        var parts: [String] = []
        if let bays = f.availableBays { parts.append("\(bays) lots free") }
        if let rate = f.hourlyRate { parts.append(String(format: "$%.2f/hr", rate.major)) }
        if let daily = f.dailyRate { parts.append(String(format: "cap $%.0f/day", daily.major)) }
        if parts.isEmpty { parts.append("Lots and rate not available") }
        return parts.joined(separator: " • ")
    }
}
