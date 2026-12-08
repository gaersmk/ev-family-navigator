import SwiftUI
import MapKit

struct MapView: View {
    @EnvironmentObject var container: AppContainer
    @StateObject private var vm: MapViewModel
    @State private var showReport = false
    init() { _vm = StateObject(wrappedValue: MapViewModel()) }
    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $vm.cameraPosition) {
                ForEach(container.chargingService.stations) { s in
                    Annotation(s.name, coordinate: s.coordinate.clLocation) {
                        Image(systemName: "bolt.circle.fill").foregroundStyle(.teal).font(.title2)
                    }
                }
                ForEach(vm.alerts) { a in
                    Annotation(a.title, coordinate: a.coordinate.clLocation) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    }
                }
                if let trip = vm.activeTrip, let route = trip.route {
                    MapPolyline(coordinates: route.polyline.map { $0.clLocation }).stroke(.blue, lineWidth: 4)
                }
            }
            VStack(spacing: 12) {
                if vm.isNavigating, let trip = vm.activeTrip {
                    VStack(alignment: .leading) {
                        Text("To \(trip.destination.name)").font(.headline)
                        Text("Arrival SoC \(trip.arrivalSoc.map { String(Int($0.percent)) } ?? "—")% • \(trip.totalMinutes.map { String($0) } ?? "—") min")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Button("End navigation", role: .destructive) { vm.endNavigation() }
                    }.padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: EVTheme.corner))
                }
                HStack {
                    Button("Report") { showReport = true }
                    Button("Nearest charger") { Task { if let c = container.locationService.coordinate { await container.chargingService.nearby(c) } } }
                    NavigationLink("Plan") { TripPlannerView() }
                }.buttonStyle(.bordered)
            }.padding()
        }
        .navigationTitle("Navigate")
        .onAppear { vm.configure(container) }
        .sheet(isPresented: $showReport) {
            ReportSheet { kind in Task { await vm.report(kind: kind) } }
        }
    }
}
struct ReportSheet: View {
    let onReport: (TrafficAlertKind) -> Void
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            List(TrafficAlertKind.allCases, id: \.self) { kind in
                Button(kind.rawValue) { onReport(kind); dismiss() }
            }.navigationTitle("Report").toolbar { Button("Cancel") { dismiss() } }
        }
    }
}
