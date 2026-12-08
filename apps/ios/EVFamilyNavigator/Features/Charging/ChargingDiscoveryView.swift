import SwiftUI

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
                        HStack { Text(s.name).font(.headline); Spacer(); ScoreBadge(score: s.confidenceScore) }
                        Text("\(Int(s.maxKw)) kW • \(s.availableCount)/\(s.chargers.count) available • \(s.operatorName ?? "")")
                            .font(.subheadline).foregroundStyle(.secondary)
                        if let w = s.predictedWaitMinutes { Text("Predicted wait ~\(w) min").font(.caption).foregroundStyle(.orange) }
                    }
                }
            }
        }
        .navigationTitle("Charging")
        .task { if let c = container.locationService.coordinate { await container.chargingService.nearby(c) } }
        .refreshable { if let c = container.locationService.coordinate { await container.chargingService.nearby(c) } }
    }
}
struct ChargingStationDetailView: View {
    let station: ChargingStation
    @EnvironmentObject var container: AppContainer
    @State private var reviews: [Review] = []
    var body: some View {
        List {
            Section { Text(station.address ?? ""); Text("Reliability \(Int(station.reliabilityScore * 100))% • Confidence \(Int(station.confidenceScore * 100))%") }
            Section("Chargers") {
                ForEach(station.chargers) { c in
                    HStack { Text(c.connector.displayName); Spacer(); Text("\(Int(c.maxKw)) kW"); Text(c.status.rawValue).font(.caption) }
                }
            }
            Section("Reviews") {
                ForEach(reviews) { r in VStack(alignment: .leading) { Text("★ \(r.rating)"); if let b = r.body { Text(b).font(.subheadline) } } }
                if reviews.isEmpty { Text("No reviews yet.").foregroundStyle(.secondary) }
            }
            Button("Start charging session") {
                Task {
                    guard let v = container.vehicleService.defaultVehicle else { return }
                    _ = await container.chargingService.startSession(station: station, vehicle: v, startSoc: Soc(30), targetSoc: Soc(80))
                }
            }.buttonStyle(.borderedProminent)
        }.navigationTitle(station.name)
    }
}
