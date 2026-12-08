import SwiftUI

struct ParkingDiscoveryView: View {
    @EnvironmentObject var container: AppContainer
    var body: some View {
        List(container.parkingService.facilities) { f in
            VStack(alignment: .leading, spacing: 4) {
                HStack { Text(f.name).font(.headline); Spacer(); if f.hasCharging { Label("EV", systemImage: "bolt.fill").font(.caption) } }
                Text("\(f.availableBays.map { String($0) } ?? "—") bays free • \(f.hourlyRate.map { "$\($0.major, specifier: "%.2f")/hr" } ?? "—") • daily \(f.dailyRate.map { "$\($0.major, specifier: "%.2f")" } ?? "—")")
                    .font(.subheadline).foregroundStyle(.secondary)
                if let occ = f.predictedOccupancy { Text("Predicted occupancy \(Int(occ * 100))%").font(.caption) }
            }
        }
        .navigationTitle("Parking")
        .task { if let c = container.locationService.coordinate { await container.parkingService.nearby(c) } }
    }
}
