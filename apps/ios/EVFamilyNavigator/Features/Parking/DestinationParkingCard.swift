import SwiftUI

/// Parking suggestions at the end destination: cheapest + most convenient
/// within 1 km, other options, and "Navigate to this parking" which
/// replans the route to the carpark (original destination kept, with
/// walking estimate). Used compact in Navigate, full in Plan / sheet.
struct DestinationParkingCard: View {
    @EnvironmentObject var container: AppContainer
    let baseTrip: Trip
    var compact = false
    /// Navigate replans from the car's current position; Plan keeps the planned origin.
    var replanFromCurrentLocation = false
    var onTripChanged: (Trip) -> Void
    var onApplied: (() -> Void)? = nil
    @State private var isApplying = false
    @State private var applyError: String?
    @State private var showAll = false

    private var store: DestinationParkingStore { container.destinationParking }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Label("Parking at destination", systemImage: "parkingsign.circle.fill")
                    .font(.headline)
                Spacer()
                InfoButton(title: "Parking rates & lots",
                           message: store.sourceNote
                               ?? "Live lots and standard HDB/URA rates come from LTA DataMall with your free key in Settings. Mall rates are set by the operator and shown as unknown. Without a key, locations come from Apple Maps with no lots or rates.")
            }
            if !compact, let original = store.originalDestination {
                Text("Within 1 km of \(original.name)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if store.isLoading {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Finding parking…").font(.subheadline).foregroundStyle(.secondary)
                }
            } else if store.options.isEmpty {
                Text("No parking found within 1 km of your destination.")
                    .font(.subheadline).foregroundStyle(.secondary)
                Button("Try again") {
                    Task { await store.loadIfNeeded(for: baseTrip, force: true) }
                }.font(.subheadline)
            } else {
                picksSection
                if compact {
                    if let others = store.picks?.others, !others.isEmpty {
                        Button("All parking within 1 km (\(store.options.count))") { showAll = true }
                            .font(.subheadline)
                    }
                } else if let others = store.picks?.others, !others.isEmpty {
                    Text("Other options").font(.subheadline.bold())
                    ForEach(Array(others.prefix(6))) { facility in
                        row(facility, badges: [])
                    }
                }
                if let selected = store.selected, let walk = store.walkText(from: selected) {
                    Label(walk, systemImage: "figure.walk")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                actions
            }
            if let applyError {
                Text(applyError).font(.footnote).foregroundStyle(.red)
            }
        }
        .sheet(isPresented: $showAll) {
            NavigationStack {
                List {
                    DestinationParkingCard(baseTrip: baseTrip, compact: false,
                                           replanFromCurrentLocation: replanFromCurrentLocation,
                                           onTripChanged: onTripChanged,
                                           onApplied: { showAll = false })
                }
                .navigationTitle("Parking at destination")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showAll = false }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var picksSection: some View {
        if let picks = store.picks {
            if let cheapest = picks.cheapest, let convenient = picks.mostConvenient,
               cheapest.id == convenient.id {
                row(cheapest, badges: ["Cheapest", "Most convenient"])
            } else {
                if let cheapest = picks.cheapest {
                    row(cheapest, badges: ["Cheapest"])
                } else {
                    Text("Cheapest: rates unknown for parking here — check operator or mall rates.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                if let convenient = picks.mostConvenient {
                    row(convenient, badges: ["Most convenient"])
                }
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        if store.isAppliedSelected {
            Label("Guiding to this parking", systemImage: "checkmark.circle.fill")
                .font(.subheadline.bold()).foregroundStyle(.green)
        } else {
            Button(isApplying ? "Replanning…" : "Navigate to this parking") {
                if let selected = store.selected { Task { await apply(selected) } }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isApplying || store.selected == nil)
        }
        if store.appliedFacility != nil {
            Button("Go to destination instead") { Task { await switchBack() } }
                .font(.subheadline)
                .disabled(isApplying)
        }
    }

    private func row(_ facility: ParkingFacility, badges: [String]) -> some View {
        Button {
            store.selectedId = facility.id
        } label: {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: store.selectedId == facility.id
                      ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(store.selectedId == facility.id ? .green : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(facility.name).font(.subheadline.bold()).lineLimit(2)
                        ForEach(badges, id: \.self) { badge in
                            Text(badge)
                                .font(.caption2.bold())
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.green.opacity(0.2))
                                .clipShape(Capsule())
                        }
                    }
                    Text(detail(for: facility))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func detail(for facility: ParkingFacility) -> String {
        var parts: [String] = []
        if let original = store.originalDestination {
            let metres = facility.coordinate.distance(to: original.coordinate)
            parts.append(metres >= 1000
                         ? String(format: "%.1f km away", metres / 1000)
                         : "\(Int(metres / 10) * 10) m away")
        }
        if let bays = facility.availableBays {
            parts.append(bays == 0 ? "Full" : "\(bays) lots free")
        } else {
            parts.append("lots unknown")
        }
        if let rate = facility.hourlyRate {
            parts.append(String(format: "$%.2f/hr", rate.major))
        } else {
            parts.append("rate unknown")
        }
        if let daily = facility.dailyRate {
            parts.append(String(format: "cap $%.0f/day", daily.major))
        }
        if facility.hasCharging { parts.append("EV charging") }
        return parts.joined(separator: " • ")
    }

    private func originWaypoint() -> Waypoint {
        // Live or Navigate: replan from where the car is now.
        // Plan (not yet travelling): keep the planned origin.
        if container.navigationSession.isActive || replanFromCurrentLocation {
            let here = container.navigationSession.coordinate
                ?? container.locationService.coordinate
                ?? baseTrip.origin.coordinate
            return Waypoint(kind: .origin, name: "Current location", coordinate: here)
        }
        return baseTrip.origin
    }

    private func apply(_ facility: ParkingFacility) async {
        guard let original = store.originalDestination else { return }
        isApplying = true; defer { isApplying = false }
        applyError = nil
        let destination = Waypoint(kind: .parking, name: facility.name,
                                   coordinate: facility.coordinate,
                                   address: facility.address)
        guard let newTrip = await container.tripService.plan(
            origin: originWaypoint(), destination: destination,
            vehicle: container.vehicleService.defaultVehicle ?? LocalData.vehicle,
            startSoc: baseTrip.startSoc, childAges: baseTrip.childAges,
            avoidTolls: baseTrip.avoidTolls, exactDestination: true) else {
            applyError = container.tripService.error ?? "Could not plan a route to that parking."
            return
        }
        store.markApplied(facility)
        // Frequent history tracks the real destination, not the carpark.
        container.placeHistory.record(name: original.name, coordinate: original.coordinate)
        onTripChanged(newTrip)
        onApplied?()
    }

    private func switchBack() async {
        guard let original = store.originalDestination else { return }
        isApplying = true; defer { isApplying = false }
        applyError = nil
        guard let newTrip = await container.tripService.plan(
            origin: originWaypoint(), destination: original,
            vehicle: container.vehicleService.defaultVehicle ?? LocalData.vehicle,
            startSoc: baseTrip.startSoc, childAges: baseTrip.childAges,
            avoidTolls: baseTrip.avoidTolls, exactDestination: true) else {
            applyError = container.tripService.error ?? "Could not plan a route to your destination."
            return
        }
        store.clearApplied()
        container.placeHistory.record(name: original.name, coordinate: original.coordinate)
        onTripChanged(newTrip)
        onApplied?()
    }
}
