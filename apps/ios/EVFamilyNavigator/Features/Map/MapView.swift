import SwiftUI
import MapKit

struct MapView: View {
    @EnvironmentObject var container: AppContainer
    @StateObject private var vm: MapViewModel
    @State private var showReport = false
    @State private var showSteps = false
    @State private var selectedAlert: TrafficAlert?
    @State private var navTick = 0
    init() { _vm = StateObject(wrappedValue: MapViewModel()) }
    var body: some View {
        let _ = navTick
        ZStack(alignment: .bottom) {
            Map(position: $vm.cameraPosition) {
                UserAnnotation()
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
            .overlay(alignment: .top) {
                if container.navigationSession.isActive {
                    VStack(spacing: 6) {
                    HStack(spacing: 12) {
                        Image(systemName: maneuverIcon(container.navigationSession.nextInstruction?.text ?? container.navigationSession.currentInstruction?.text ?? ""))
                            .font(.largeTitle).foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(distanceText(container.navigationSession.distanceToNextMetres))
                                .font(.title2.bold())
                            Text(container.navigationSession.nextInstruction?.text
                                 ?? container.navigationSession.currentInstruction?.text
                                 ?? "Continue")
                                .font(.headline).lineLimit(2)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
                    .padding(.horizontal, 12)
                    if container.navigationSession.distanceToNextMetres < 500,
                       let cue = LaneCue.parse(container.navigationSession.nextInstruction?.text
                                               ?? container.navigationSession.currentInstruction?.text ?? "") {
                        Label(cue.text, systemImage: cue.icon)
                            .font(.headline)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(.thinMaterial)
                            .clipShape(Capsule())
                    }
                    }
                    .padding(.top, 8)
                }
            }
            .overlay(alignment: .topTrailing) {
                if container.navigationSession.isActive {
                    speedometer
                        .padding(.trailing, 12)
                        .padding(.top, 118)
                }
            }
            VStack(spacing: 10) {
                if !container.navigationSession.isActive {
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
                }

                if let trip = container.activeTrip {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("To \(trip.destination.name)").font(.headline)
                        if !container.navigationSession.isActive {
                        Text("Arrival \(trip.arrivalSoc.map { String(Int($0.percent)) } ?? "—")% • \(trip.totalMinutes.map { String($0) } ?? "—") min total\(trip.chargingMinutes.map { $0 > 0 ? " • \($0) min charging" : "" } ?? "")")
                            .font(.subheadline).foregroundStyle(.secondary)
                        if let option = selectedOption {
                            Text("\(option.tolls.headline) • rates as of \(TollData.ratesAsOf)")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        }
                        if container.tripService.routeOptions.count > 1, !container.navigationSession.isActive {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(Array(container.tripService.routeOptions.enumerated()), id: \.offset) { index, option in
                                        Button("Route \(index + 1): \(option.label)") {
                                            container.tripService.selectOption(index)
                                            container.activeTrip = option.trip
                                            vm.showTrip(option.trip)
                                        }
                                        .buttonStyle(.bordered)
                                        .tint(index == container.tripService.selectedOptionIndex ? .green : .gray)
                                        .font(.footnote)
                                    }
                                }
                            }
                        }
                        if container.navigationSession.isActive {
                            Text(liveSummary).font(.subheadline).foregroundStyle(.secondary)
                            HStack {
                                Button("Steps") { showSteps = true }
                                Spacer()
                                Button("End navigation", role: .destructive) {
                                    container.navigationSession.end()
                                    container.activeTrip = nil
                                }
                            }.font(.subheadline)
                        } else {
                            HStack {
                                Button("Start live navigation") { startLive(trip) }
                                    .buttonStyle(.borderedProminent)
                                Button("Steps") { showSteps = true }
                                ShareLink(item: shareText(trip)) { Text("Share ETA") }
                                Spacer()
                                Button("End", role: .destructive) { container.activeTrip = nil }
                            }.font(.subheadline)
                        }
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
                if !container.navigationSession.isActive {
                HStack(spacing: 8) {
                    Button("Locate") { vm.centreOnUser() }
                    Button("Charger") {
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
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(8)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
                }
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
            if container.navigationSession.isActive {
                followCamera()
            } else if let trip = container.activeTrip { vm.showTrip(trip) }
            Task { _ = await container.trafficService.loadLiveIncidents() }
            container.navigationSession.onOffRoute = { here in
                Task { await reroute(from: here) }
            }
        }
        .onReceive(container.navigationSession.objectWillChange) { _ in
            navTick += 1
            DispatchQueue.main.async { if container.navigationSession.isActive { followCamera() } }
        }
        .onReceive(container.tripService.objectWillChange) { _ in navTick += 1 }
        .alert("Check the back seat", isPresented: Binding(
            get: { container.navigationSession.showChildReminder },
            set: { container.navigationSession.showChildReminder = $0 })) {
            Button("Done", role: .cancel) { container.navigationSession.showChildReminder = false }
        } message: {
            Text("Child reminder: check the back seat before leaving the car.")
        }
        .onChange(of: container.navigationSession.coordinate) { _, _ in
            if container.navigationSession.isActive { followCamera() }
        }
        .onChange(of: container.activeTrip?.id) { _, _ in
            if container.navigationSession.isActive {
                followCamera()
            } else if let trip = container.activeTrip { vm.showTrip(trip) }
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
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { selectedAlert = nil } } }
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showReport) {
            ReportSheet { kind in Task { await vm.report(kind: kind) } }
        }
        .sheet(isPresented: $showSteps) {
            NavigationStack {
                List {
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
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showSteps = false } } }
            }
        }
    }
    private var selectedOption: RouteOption? {
        let options = container.tripService.routeOptions
        let i = container.tripService.selectedOptionIndex
        return options.indices.contains(i) ? options[i] : nil
    }
    private func shareText(_ trip: Trip) -> String {
        let s = container.navigationSession
        let mins = s.isActive ? s.remainingMinutes : (trip.totalMinutes ?? 0)
        let eta = Date().addingTimeInterval(Double(mins) * 60)
        let soc = trip.arrivalSoc.map { " Arrival battery about \(Int($0.percent))%." } ?? ""
        return "Heading to \(trip.destination.name). ETA \(eta.formatted(date: .omitted, time: .shortened)) (\(mins) min, estimate).\(soc)"
    }
    private var speedometer: some View {
        let s = container.navigationSession
        let limit = SpeedLimitEstimator.estimate(
            instruction: s.currentInstruction?.text, coordinate: s.coordinate)
        let over = s.speedKph > Double(limit.kph) + 5
        return VStack(spacing: 2) {
            Text("\(Int(s.speedKph.rounded()))")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(over ? .red : .primary)
            Text("km/h").font(.caption2).foregroundStyle(.secondary)
            Text("\(limit.kph)")
                .font(.headline.bold())
                .padding(6)
                .overlay(Circle().stroke(.red, lineWidth: 3))
            Text("limit est.").font(.caption2).foregroundStyle(.secondary)
        }
        .padding(10)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
    }
    private var liveSummary: String {
        let s = container.navigationSession
        if s.hasArrived { return "Arrived" }
        let km = s.remainingMetres / 1000
        return String(format: "%.1f km • %d min • %.0f km/h", km, s.remainingMinutes, s.speedKph)
    }
    private func distanceText(_ metres: Double) -> String {
        metres >= 1000 ? String(format: "%.1f km", metres / 1000) : "\(Int(metres / 10) * 10) m"
    }
    private func maneuverIcon(_ text: String) -> String {
        let t = text.lowercased()
        if t.contains("left") { return "arrow.turn.up.left" }
        if t.contains("right") { return "arrow.turn.up.right" }
        if t.contains("roundabout") { return "arrow.trianglehead.2.clockwise.rotate.90" }
        if t.contains("u-turn") || t.contains("u turn") { return "arrow.uturn.up" }
        if t.contains("arriv") || t.contains("destination") { return "mappin.circle.fill" }
        return "arrow.up"
    }
    /// Heading-up follow camera. Fallback chain so the map zooms to the
    /// start even before the first GPS fix (stationary phone may not emit
    /// location updates, which previously left the whole-route overview).
    private func followCamera() {
        let s = container.navigationSession
        let coord = s.coordinate
            ?? container.locationService.coordinate
            ?? container.activeTrip?.origin.coordinate
            ?? LocalData.defaultCoordinate
        withAnimation(.easeInOut(duration: 0.6)) {
            vm.cameraPosition = .camera(MapCamera(centerCoordinate: coord.clLocation,
                                                 distance: 800,
                                                 heading: s.heading,
                                                 pitch: 45))
        }
    }
    private func startLive(_ trip: Trip) {
        container.locationService.requestPermission()
        container.locationService.start()
        container.navigationSession.start(trip: trip)
        followCamera()
    }
    private func reroute(from here: GeoCoordinate) async {
        guard let trip = container.activeTrip else { return }
        if let newTrip = await container.tripService.plan(
            origin: Waypoint(kind: .origin, name: "Current location", coordinate: here),
            destination: trip.destination,
            vehicle: container.vehicleService.defaultVehicle ?? LocalData.vehicle,
            startSoc: Soc(80), childAges: trip.childAges, avoidTolls: trip.avoidTolls) {
            container.activeTrip = newTrip
            container.navigationSession.start(trip: newTrip)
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
            }
            .navigationTitle("Report")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
