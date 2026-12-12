import SwiftUI
import MapKit

struct MapView: View {
    @EnvironmentObject var container: AppContainer
    @StateObject private var vm: MapViewModel
    @State private var showReport = false
    @State private var showSteps = false
    @State private var selectedAlert: TrafficAlert?
    init() { _vm = StateObject(wrappedValue: MapViewModel()) }
    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $vm.cameraPosition) {
                MapUserLocation()
                ForEach(container.chargingService.stations) { s in
                    Annotation(s.name, coordinate: s.coordinate.clLocation) {
                        Image(systemName: "bolt.circle.fill").foregroundStyle(.teal).font(.title3)
                    }
                }
                ForEach(container.trafficService.activeAlerts) { alert in
                    Annotation(alert.title, coordinate: alert.coordinate.clLocation) {
                        Button { selectedAlert = alert } label: {
                            Image(systemName: alert.kind.systemImage)
                                .foregroundStyle(.white)
                                .padding(6)
                                .background(Color.orange)
                                .clipShape(Circle())
                        }
                    }
                }
                if let trip = container.activeTrip {
                    Annotation(trip.destination.name, coordinate: trip.destination.coordinate.clLocation) {
                        Image(systemName: "mappin.circle.fill").foregroundStyle(.red).font(.title2)
                    }
                    ForEach(trip.waypoints.filter { $0.kind == .chargingStop }) { w in
                        Annotation("Charging stop", coordinate: w.coordinate.clLocation) {
                            Image(systemName: "bolt.circle.fill").foregroundStyle(.orange).font(.title3)
                        }
                    }
                    if let route = trip.route, route.polyline.count > 1 {
                        MapPolyline(coordinates: route.polyline.map { $0.clLocation }).stroke(.blue, lineWidth: 5)
                    }
                }
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    TextField("Where to?", text: $vm.searchText)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.go)
                        .onSubmit { Task { await vm.searchAndNavigate() } }
                    Button(vm.isSearching ? "…" : "Go") { Task { await vm.searchAndNavigate() } }
                        .buttonStyle(.borderedProminent)
                        .disabled(vm.isSearching)
                }
                .padding(10)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))

                ForEach(container.trafficService.activeAlerts) { alert in
                    Annotation(alert.title, coordinate: alert.coordinate.clLocation) {
                        Button { selectedAlert = alert } label: {
                            Image(systemName: alert.kind.systemImage)
                                .foregroundStyle(.white)
                                .padding(6)
                                .background(Color.orange)
                                .clipShape(Circle())
                        }
                    }
                }
                if let trip = container.activeTrip {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("To \(trip.destination.name)").font(.headline)
                        Text("Arrival \(trip.arrivalSoc.map { String(Int($0.percent)) } ?? "—")% • \(trip.totalMinutes.map { String($0) } ?? "—") min total\(trip.chargingMinutes.map { $0 > 0 ? " • \($0) min charging" : "" } ?? "")")
                            .font(.subheadline).foregroundStyle(.secondary)
                        HStack {
                            Button("Steps") { showSteps = true }
                            Button("Open in Apple Maps") { openInAppleMaps(trip) }
                            Spacer()
                            Button("End", role: .destructive) { container.activeTrip = nil }
                        }.font(.subheadline)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
                }
                if let m = vm.message {
                    Text(m).font(.footnote)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
                }
                HStack(spacing: 8) {
                    Button("My location") { vm.centreOnUser() }
                    Button("Nearest charger") {
                        Task {
                            let c = container.locationService.coordinate ?? LocalData.defaultCoordinate
                            await container.chargingService.nearby(c)
                            if let first = container.chargingService.stations.first {
                                vm.cameraPosition = .region(MKCoordinateRegion(center: first.coordinate.clLocation,
                                    span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)))
                                vm.message = "Nearest: \(first.name)"
                            }
                        }
                    }
                    Button("Traffic") { Task { await vm.loadTraffic() } }
                    Button("Report") { showReport = true }
                }
                .buttonStyle(.bordered)
                .font(.subheadline)
                .padding(8)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
        .navigationTitle("Navigate")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            vm.configure(container)
            container.locationService.requestPermission()
            container.locationService.start()
            if let trip = container.activeTrip { vm.showTrip(trip) }
            Task { _ = await container.trafficService.loadLiveIncidents() }
        }
        .onChange(of: container.activeTrip?.id) { _, _ in
            if let trip = container.activeTrip { vm.showTrip(trip) }
            Task { _ = await container.trafficService.loadLiveIncidents() }
        }
        .sheet(item: $selectedAlert) { alert in
            NavigationStack {
                List {
                    Label(alert.title, systemImage: alert.kind.systemImage).font(.headline)
                    if let d = alert.detail, !d.isEmpty { Text(d) }
                    Text("Reported \(alert.createdAt.formatted(date: .omitted, time: .shortened)) • \(alert.confirmations) confirmations")
                        .font(.footnote).foregroundStyle(.secondary)
                    Button("Still there") {
                        Task { await container.trafficService.confirm(alert, stillThere: true) }
                        selectedAlert = nil
                    }
                    Button("It's gone", role: .destructive) {
                        Task { await container.trafficService.confirm(alert, stillThere: false) }
                        selectedAlert = nil
                    }
                }
                .navigationTitle("Traffic report")
                .toolbar { Button("Done") { selectedAlert = nil } }
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showReport) {
            ReportSheet { kind in Task { await vm.report(kind: kind) } }
        }
        .sheet(isPresented: $showSteps) {
            NavigationStack {
                List {
                    ForEach(container.trafficService.activeAlerts) { alert in
                    Annotation(alert.title, coordinate: alert.coordinate.clLocation) {
                        Button { selectedAlert = alert } label: {
                            Image(systemName: alert.kind.systemImage)
                                .foregroundStyle(.white)
                                .padding(6)
                                .background(Color.orange)
                                .clipShape(Circle())
                        }
                    }
                }
                if let trip = container.activeTrip {
                        Section("Trip") {
                            Text("To \(trip.destination.name)")
                            Text("Arrival \(trip.arrivalSoc.map { String(Int($0.percent)) } ?? "—")% • \(trip.totalMinutes.map { String($0) } ?? "—") min")
                            ForEach(trip.waypoints.filter { $0.kind == .chargingStop }) { w in
                                Label(w.name, systemImage: "bolt.fill")
                            }
                        }
                        Section("Directions") {
                            let steps = trip.route?.legs.flatMap { $0.instructions } ?? []
                            if steps.isEmpty {
                                Text("Turn-by-turn steps unavailable for this route. Use Open in Apple Maps for live guidance.")
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(Array(steps.enumerated()), id: \.offset) { _, step in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(step.text)
                                    Text(step.distanceMetres >= 1000
                                         ? String(format: "%.1f km", step.distanceMetres / 1000)
                                         : "\(Int(step.distanceMetres)) m")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                .navigationTitle("Route")
                .toolbar { Button("Done") { showSteps = false } }
            }
        }
    }
    private func openInAppleMaps(_ trip: Trip) {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: trip.destination.coordinate.clLocation))
        item.name = trip.destination.name
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
}
struct ReportSheet: View {
    let onReport: (TrafficAlertKind) -> Void
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            List(TrafficAlertKind.allCases, id: \.self) { kind in
                Button { onReport(kind); dismiss() } label: { Label(kind.displayTitle, systemImage: kind.systemImage) }
            }.navigationTitle("Report").toolbar { Button("Cancel") { dismiss() } }
        }
    }
}
