import SwiftUI

struct FamilyStopDiscoveryView: View {
    var trip: Trip? = nil
    var onApplied: ((Trip) -> Void)? = nil
    @EnvironmentObject var container: AppContainer
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var picked: PlaceSuggestion?
    @State private var category: FamilyStopKind = .halalFood
    @State private var note = ""
    @State private var duration = 30
    @State private var applying = false
    @State private var message: String?

    private let categories: [FamilyStopKind] = [.halalFood, .restArea, .playground, .babyChanging, .prayerRoom, .chargingFood, .other]

    var body: some View {
        List {
            Section("Add a stop") {
                PlaceAutocompleteField(placeholder: "Search place to add", text: $query) { s in picked = s }
                Picker("Category", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0.displayName).tag($0) }
                }
                TextField("Note (optional)", text: $note)
                Stepper("Stop duration: \(duration) min", value: $duration, in: 5...180, step: 5)
                Button("Add stop") { addPicked() }
                    .disabled(picked?.coordinate == nil)
                    .buttonStyle(.borderedProminent)
                if picked?.coordinate == nil {
                    Text("Pick a place from the dropdown first.").font(.caption).foregroundStyle(.secondary)
                }
            }
            Section("Your stops") {
                if container.familyService.addedStops.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No stops yet").font(.headline)
                        Text("Add a halal food, rest, playground, prayer or charging stop above, or tap Add on a suggestion below.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                ForEach(container.familyService.addedStops) { s in stopRow(s) }
                    .onDelete { container.familyService.remove(at: $0) }
                    .onMove { container.familyService.move(from: $0, to: $1) }
                if let trip, !container.familyService.addedStops.isEmpty {
                    Button(applying ? "Replanning…" : "Apply stops & replan route") {
                        Task { await apply(trip) }
                    }.disabled(applying).buttonStyle(.borderedProminent)
                }
                if let message { Text(message).font(.footnote).foregroundStyle(.secondary) }
            }
            Section("Suggested along route") {
                if container.familyService.isLoading {
                    HStack { ProgressView(); Text("Finding halal food, rest areas and playgrounds…") }
                } else if container.familyService.stops.isEmpty {
                    Text("No suggestions found nearby. Search above to add your own stop.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                ForEach(container.familyService.stops) { s in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.name).font(.headline)
                            Text("\(s.kind.displayName)\(s.isHalal == true ? " • Halal" : "")")
                                .font(.caption).foregroundStyle(.secondary)
                            if let a = s.address { Text(a).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                        }
                        Spacer()
                        Button("Add") { container.familyService.add(s) }.buttonStyle(.bordered)
                    }
                }
            }
        }
        .navigationTitle("Family stops")
        .toolbar { EditButton() }
        .task { await container.familyService.loadSuggestions(trip: trip) }
    }
    private func stopRow(_ s: FamilyStop) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(s.name).font(.headline)
            Text("\(s.kind.displayName) • \(s.durationMinutes ?? 20) min\(s.note.map { " • \($0)" } ?? "")")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
    private func addPicked() {
        guard let p = picked, let coord = p.coordinate else { return }
        container.familyService.add(FamilyStop(kind: category, name: p.title, coordinate: coord,
            address: p.subtitle, isHalal: category == .halalFood || category == .chargingFood ? true : nil,
            note: note.isEmpty ? nil : note, durationMinutes: duration))
        query = ""; picked = nil; note = ""
        message = "Stop added. Apply stops to replan the route through it."
    }
    private func apply(_ trip: Trip) async {
        guard let vehicle = container.vehicleService.defaultVehicle else { message = "Add a vehicle first."; return }
        applying = true; defer { applying = false }
        let dest = trip.destination
        if let newTrip = await container.tripService.plan(
            origin: trip.origin, destination: dest, vehicle: vehicle,
            startSoc: trip.startSoc, childAges: trip.childAges, avoidTolls: trip.avoidTolls,
            exactDestination: true, viaStops: container.familyService.addedStops) {
            container.activeTrip = newTrip
            onApplied?(newTrip)
            message = "Route replanned through \(container.familyService.addedStops.count) stop(s): \(newTrip.totalMinutes ?? 0) min total, arrive \(Int(newTrip.arrivalSoc?.percent ?? 0))%."
            dismiss()
        } else {
            message = container.tripService.error ?? "Could not replan. Try again."
        }
    }
}
