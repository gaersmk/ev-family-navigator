import SwiftUI
import UIKit

struct TripPlannerView: View {
    @EnvironmentObject var container: AppContainer
    @StateObject private var vm: TripPlannerViewModel
    @State private var editCar = false
    init() { _vm = StateObject(wrappedValue: TripPlannerViewModel()) }
    var body: some View {
        Form {
            Section("Route") {
                PlaceAutocompleteField(placeholder: "From (blank = current location)", text: $vm.originName) { _ in }
                PlaceAutocompleteField(placeholder: "To", text: $vm.destinationName) { _ in }
                Toggle("Avoid tolls", isOn: $vm.avoidTolls)
                Button(vm.isPlanning ? "Planning…" : "Plan trip") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    Task { await vm.plan() }
                }
                .disabled(vm.isPlanning).buttonStyle(.borderedProminent)
            }
            Section("Vehicle & battery") {
                Text(container.vehicleService.defaultVehicle.map { "\($0.make) \($0.model) • \($0.batteryKwh, specifier: "%.2f") kWh" } ?? "No vehicle — add one in Profile")
                Toggle("Edit my car", isOn: $editCar)
                if editCar {
                    VehicleEditorFields {
                        editCar = false
                        vm.startSoc = Soc(container.vehicleService.currentSocPercent)
                    }
                }
                HStack { Text("Start SoC"); Spacer(); Text("\(Int(vm.startSoc.percent))%") }
                Slider(value: $vm.startSoc.percent, in: 10...100, step: 5)
            }
            Section("Family") {
                Stepper("Children: \(vm.childAges.count)", onIncrement: { vm.childAges.append(5) }, onDecrement: { _ = vm.childAges.popLast() })
                ForEach(vm.childAges.indices, id: \.self) { i in
                    Stepper("Child \(i + 1) age: \(vm.childAges[i])", value: $vm.childAges[i], in: 0...17)
                }
            }
            if let e = vm.error { ErrorBanner(message: e) }
            if let trip = vm.plannedTrip {
                Button("Start navigation") {
                    container.activeTrip = trip
                    container.selectedTab = 1
                }.buttonStyle(.borderedProminent)
            }
            if let trip = vm.plannedTrip {
                Section {
                    DestinationParkingCard(baseTrip: trip, compact: false) { newTrip in
                        vm.plannedTrip = newTrip
                        vm.routeOptions = container.tripService.routeOptions
                        vm.selectedOptionIndex = container.tripService.selectedOptionIndex
                        container.activeTrip = newTrip
                    }
                }
            }
            if vm.routeOptions.count > 1 {
                Section("Route options") {
                    ForEach(Array(vm.routeOptions.enumerated()), id: \.offset) { index, option in
                        Button {
                            vm.selectOption(index)
                        } label: {
                            HStack {
                                Image(systemName: index == vm.selectedOptionIndex ? "checkmark.circle.fill" : "circle")
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Route \(index + 1)").font(.headline)
                                    Text(option.label).font(.subheadline).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    HStack {
                        Text("ERP / tolls included per route").font(.caption).foregroundStyle(.secondary)
                        InfoButton(title: "ERP / toll rates",
                                   message: "Rates as of \(TollData.ratesAsOf). ERP weekdays only, in active periods. PLUS tolls are Class 1 segment estimates.")
                    }
                }
            }
            if let trip = vm.plannedTrip {
                if let option = vm.routeOptions.indices.contains(vm.selectedOptionIndex) ? vm.routeOptions[vm.selectedOptionIndex] : nil,
                   !option.tolls.charges.isEmpty {
                    Section {
                        HStack {
                            Text("ERP / tolls")
                            InfoButton(title: "ERP / toll rates",
                                       message: "Rates as of \(TollData.ratesAsOf). ERP weekdays only, in active periods. $0 outside active hours. PLUS tolls are Class 1 segment estimates; exact charge depends on entry/exit plazas.")
                        }
                        ForEach(option.tolls.charges) { charge in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(charge.name)
                                    Text(charge.detail).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(charge.amount == 0 ? "S$0" : (charge.currency == "SGD"
                                     ? String(format: "S$%.2f", charge.amount)
                                     : String(format: "RM%.2f", charge.amount)))
                            }
                        }
                    }
                }
                Section("Leave later (estimate)") {
                    Text("Estimated from planned trip duration plus your buffer. No historical traffic prediction — check live traffic before leaving, especially for the Causeway.")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle("Arrive by a set time", isOn: $vm.leaveLaterEnabled)
                    if vm.leaveLaterEnabled {
                        DatePicker("Arrive by", selection: $vm.arrivalTime, displayedComponents: [.date, .hourAndMinute])
                        Stepper("Buffer: \(vm.bufferMinutes) min", value: $vm.bufferMinutes, in: 0...60, step: 5)
                        if let departure = vm.estimatedDeparture {
                            Text("Leave by \(departure.formatted(date: .abbreviated, time: .shortened)) (estimate)")
                        }
                        Button("Remind me to leave") { Task { await vm.scheduleLeaveLaterReminder() } }
                        if let m = vm.leaveLaterMessage {
                            Text(m).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Plan") {
                    NavigationLink(destination: TripDetailView(trip: trip)) {
                        Text("\(DisplayFormat.placeName(trip.destination.name)) • \(DisplayFormat.duration(minutes: trip.totalMinutes)) • arrival \(trip.arrivalSoc.map { String(Int($0.percent)) } ?? "—")%")
                    }
                    ShareLink(item: shareText(trip)) { Label("Share ETA", systemImage: "square.and.arrow.up") }
                    NavigationLink(destination: FamilyStopDiscoveryView(trip: trip) { newTrip in
                        vm.plannedTrip = newTrip
                        vm.routeOptions = container.tripService.routeOptions
                        vm.selectedOptionIndex = container.tripService.selectedOptionIndex
                    }) { Text("Family stops along route") }
                    ForEach(container.familyService.addedStops) { s in
                        Label("\(s.name) • \(s.kind.displayName) • \(s.durationMinutes ?? 20) min", systemImage: "mappin.circle")
                            .font(.subheadline)
                    }
                    NavigationLink(destination: ChargingDiscoveryView()) { Text("Charging stops") }
                }
            }
        }.navigationTitle("Plan a trip")
        .scrollDismissesKeyboard(.interactively)
        .onAppear { vm.configure(container); if let t = vm.plannedTrip { container.familyService.loadAdded(for: t) } }
    }
    private func shareText(_ trip: Trip) -> String {
        let eta = Date().addingTimeInterval(Double(trip.totalMinutes ?? 0) * 60)
        let soc = trip.arrivalSoc.map { " Arrival battery about \(Int($0.percent))%." } ?? ""
        return "Heading to \(DisplayFormat.placeName(trip.destination.name)). ETA \(eta.formatted(date: .omitted, time: .shortened)) (\(DisplayFormat.duration(minutes: trip.totalMinutes)), estimate).\(soc)"
    }
}
