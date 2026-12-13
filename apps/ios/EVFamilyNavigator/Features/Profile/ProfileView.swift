import SwiftUI
struct ProfileView: View {
    @EnvironmentObject var container: AppContainer
    @State private var displayName = ""
    @State private var showAddVehicle = false
    @State private var showEditVehicle = false
    var body: some View {
        Form {
            Section("Profile") {
                TextField("Display name", text: $displayName)
                Stepper("Children: \(container.vehicleService.vehicles.count) vehicles", onIncrement: {}, onDecrement: {})
            }
            Section("Vehicles") {
                ForEach(container.vehicleService.vehicles) { v in
                    Button { showEditVehicle = true } label: {
                        HStack { Text("\(v.make) \(v.model)"); Spacer(); Text("\(v.batteryKwh, specifier: "%.0f") kWh • \(v.connectorTypes.map { $0.displayName }.joined(separator: ", "))").font(.caption).foregroundStyle(.secondary); Image(systemName: "pencil").font(.caption) }
                    }
                }
                Button("Add vehicle") { showAddVehicle = true }
            }
            Section("Charging history") {
                NavigationLink(destination: TripHistoryView()) { Text("Trips & charging sessions") }
            }
        }
        .navigationTitle("Profile")
        .task { await container.vehicleService.load() }
        .sheet(isPresented: $showAddVehicle) { AddVehicleSheet() }
        .sheet(isPresented: $showEditVehicle) {
            NavigationStack {
                Form { Section("My car") { VehicleEditorFields { showEditVehicle = false } } }
                    .navigationTitle("Edit my car")
                    .toolbar { Button("Done") { showEditVehicle = false } }
            }
        }
    }
}
struct AddVehicleSheet: View {
    @EnvironmentObject var container: AppContainer
    @Environment(\.dismiss) var dismiss
    @State private var make = ""; @State private var model = ""; @State private var battery = 60.0; @State private var efficiency = 160.0
    var body: some View {
        NavigationStack {
            Form {
                TextField("Make", text: $make); TextField("Model", text: $model)
                Stepper("Battery: \(Int(battery)) kWh", value: $battery, in: 20...150, step: 5)
                Stepper("Efficiency: \(Int(efficiency)) Wh/km", value: $efficiency, in: 100...300, step: 5)
                Button("Save vehicle") {
                    Task {
                        let v = Vehicle(userId: UUID(), make: make, model: model, batteryKwh: battery, efficiencyWhPerKm: efficiency, connectorTypes: [.ccs, .type2], maxChargeKw: 120, isDefault: container.vehicleService.vehicles.isEmpty)
                        await container.vehicleService.add(v); dismiss()
                    }
                }.disabled(make.isEmpty || model.isEmpty)
            }.navigationTitle("Add vehicle").toolbar { Button("Cancel") { dismiss() } }
        }
    }
}
