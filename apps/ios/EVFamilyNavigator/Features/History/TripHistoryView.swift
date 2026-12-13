import SwiftUI
struct TripHistoryView: View {
    @EnvironmentObject var container: AppContainer
    @State private var trips: [Trip] = []
    var body: some View {
        List(trips) { t in
            NavigationLink(destination: TripDetailView(trip: t)) {
                VStack(alignment: .leading) {
                    Text("\(DisplayFormat.placeName(t.origin.name)) → \(DisplayFormat.placeName(t.destination.name))").font(.headline)
                    Text("\(t.createdAt, style: .date) • \(DisplayFormat.duration(minutes: t.totalMinutes)) • \(t.status.displayLabel)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Trip history")
        .task { trips = await container.tripService.loadHistory() }
    }
}
