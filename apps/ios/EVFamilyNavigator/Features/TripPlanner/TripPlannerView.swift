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
                Section("Plan") {
                    NavigationLink(destination: TripDetailView(trip: trip)) {
                        Text("\(trip.destination.name) • \(trip.totalMinutes.map { String($0) } ?? "—") min • arrival \(trip.arrivalSoc.map { String(Int($0.percent)) } ?? "—")%")
                    }
                    Button("Start navigation") {
                        container.activeTrip = trip
                        container.selectedTab = 1
                    }.buttonStyle(.borderedProminent)
                    NavigationLink(destination: FamilyStopDiscoveryView(trip: trip)) { Text("Family stops along route") }
                    NavigationLink(destination: ChargingDiscoveryView()) { Text("Charging stops") }
                }
            }
        }.navigationTitle("Plan a trip")
        .onAppear { vm.configure(container) }
    }
}
