import SwiftUI

struct TripPlannerView: View {
    @EnvironmentObject var container: AppContainer
    @StateObject private var vm: TripPlannerViewModel
    init() { _vm = StateObject(wrappedValue: TripPlannerViewModel()) }
    var body: some View {
        Form {
            Section("Route") {
                TextField("From (blank = current location)", text: $vm.originName)
                TextField("To", text: $vm.destinationName)
                Toggle("Avoid tolls", isOn: $vm.avoidTolls)
            }
            Section("Vehicle & battery") {
                Text(container.vehicleService.defaultVehicle.map { "\($0.make) \($0.model) • \($0.batteryKwh, specifier: "%.0f") kWh" } ?? "No vehicle — add one in Profile")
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
            Button(vm.isPlanning ? "Planning…" : "Plan trip") { Task { await vm.plan() } }
                .disabled(vm.isPlanning).buttonStyle(.borderedProminent)
            if let trip = vm.plannedTrip {
                Button("Start navigation") {
                    container.activeTrip = trip
                    container.selectedTab = 1
                }.buttonStyle(.borderedProminent)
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
                    Text("ERP/toll rates as of \(TollData.ratesAsOf). ERP weekdays only.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            if let trip = vm.plannedTrip {
                if let option = vm.routeOptions.indices.contains(vm.selectedOptionIndex) ? vm.routeOptions[vm.selectedOptionIndex] : nil,
                   !option.tolls.charges.isEmpty {
                    Section("ERP / tolls (rates as of \(TollData.ratesAsOf))") {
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
                        Text("\(trip.destination.name) • \(trip.totalMinutes.map { String($0) } ?? "—") min • arrival \(trip.arrivalSoc.map { String(Int($0.percent)) } ?? "—")%")
                    }
                    ShareLink(item: shareText(trip)) { Label("Share ETA", systemImage: "square.and.arrow.up") }
                    NavigationLink(destination: FamilyStopDiscoveryView(trip: trip)) { Text("Family stops along route") }
                    NavigationLink(destination: ChargingDiscoveryView()) { Text("Charging stops") }
                }
            }
        }.navigationTitle("Plan a trip")
        .onAppear { vm.configure(container) }
    }
    private func shareText(_ trip: Trip) -> String {
        let eta = Date().addingTimeInterval(Double(trip.totalMinutes ?? 0) * 60)
        let soc = trip.arrivalSoc.map { " Arrival battery about \(Int($0.percent))%." } ?? ""
        return "Heading to \(trip.destination.name). ETA \(eta.formatted(date: .omitted, time: .shortened)) (\(trip.totalMinutes ?? 0) min, estimate).\(soc)"
    }
}
