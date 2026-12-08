import SwiftUI

struct FamilyStopDiscoveryView: View {
    var trip: Trip? = nil
    @EnvironmentObject var container: AppContainer
    @State private var kind: FamilyStopKind? = nil
    var body: some View {
        List {
            if let c = container.familyService.comfort {
                Section("Family Comfort Score") {
                    HStack { ScoreBadge(score: c.overall); Text(c.recommendation ?? "On track").font(.subheadline) }
                    Text("Driver fatigue \(Int(c.driverFatigue * 100))% • last stop \(c.timeSinceLastStopMinutes) min ago")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            ForEach(filtered) { s in
                VStack(alignment: .leading, spacing: 4) {
                    HStack { Text(s.name).font(.headline); Spacer(); ScoreBadge(score: s.score) }
                    Text("\(s.kind.rawValue) • detour \(s.detourMinutes.map(String.init) ?? "—") min")
                        .font(.subheadline).foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        if s.hasNursingRoom { Label("Nursing", systemImage: "figure.and.child.holdinghands").font(.caption) }
                        if s.hasBabyChanging { Label("Changing", systemImage: "repeat").font(.caption) }
                        if s.hasPlayground { Label("Playground", systemImage: "figure.play").font(.caption) }
                        if s.isHalal == true { Text("Halal").font(.caption).padding(4).background(Color.green.opacity(0.15)).clipShape(Capsule()) }
                    }
                }
            }
        }
        .navigationTitle("Family stops")
        .task { if let t = trip { await container.familyService.stopsAlongRoute(tripId: t.id, childAges: t.childAges); await container.familyService.comfortScore(tripId: t.id) } }
    }
    var filtered: [FamilyStop] {
        guard let k = kind else { return container.familyService.stops }
        return container.familyService.stops.filter { $0.kind == k }
    }
}
