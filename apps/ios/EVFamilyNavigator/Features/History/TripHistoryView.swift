import SwiftUI
struct TripHistoryView: View {
    @EnvironmentObject var container: AppContainer
    @State private var trips: [Trip] = []
    var body: some View {
        List(trips) { t in
            NavigationLink(destination: TripDetailView(trip: t)) {
                VStack(alignment: .leading) {
                    Text("\(t.origin.name) → \(t.destination.name)").font(.headline)
                    Text("\(t.createdAt, style: .date) • \(t.totalMinutes.map { String($0) } ?? "—") min • \(t.status.rawValue)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Trip history")
        .task { trips = await container.tripService.loadHistory() }
    }
}
