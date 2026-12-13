import SwiftUI

/// Editable "My car" form, shared by Plan (Vehicle & battery) and Profile.
/// Draft state only; nothing changes until Save. Cancel discards.
struct VehicleEditorFields: View {
    @EnvironmentObject var container: AppContainer
    var onDone: () -> Void
    @State private var make = ""
    @State private var model = ""
    @State private var batteryKwh = 58.35
    @State private var efficiency = 160.0
    @State private var maxChargeKw = 200.0
    @State private var currentSoc = 82.0
    @State private var reserveSoc = 20.0
    @State private var connectors: Set<ConnectorType> = [.ccs, .type2]
    @State private var loaded = false
    @State private var showResetConfirm = false

    private var validationMessage: String? {
        if make.trimmingCharacters(in: .whitespaces).isEmpty { return "Enter the make." }
        if model.trimmingCharacters(in: .whitespaces).isEmpty { return "Enter the model." }
        if connectors.isEmpty { return "Pick at least one connector." }
        if reserveSoc >= currentSoc { return "Reserve must be below current charge." }
        return nil
    }

    var body: some View {
        Group {
            TextField("Make", text: $make)
            TextField("Model", text: $model)
            Stepper("Battery: \(batteryKwh, specifier: "%.2f") kWh", value: $batteryKwh, in: 20...150, step: 0.01)
            Stepper("Consumption: \(efficiency, specifier: "%.0f") Wh/km", value: $efficiency, in: 80...350, step: 1)
            Stepper("Max charge: \(maxChargeKw, specifier: "%.0f") kW", value: $maxChargeKw, in: 20...400, step: 5)
            ForEach(ConnectorType.allCases, id: \.self) { type in
                Toggle(type.displayName, isOn: Binding(
                    get: { connectors.contains(type) },
                    set: { on in if on { connectors.insert(type) } else { connectors.remove(type) } }))
            }
            Stepper("Current charge: \(currentSoc, specifier: "%.0f")%", value: $currentSoc, in: 5...100, step: 1)
            Stepper("Reserve (min arrival): \(reserveSoc, specifier: "%.0f")%", value: $reserveSoc, in: 5...50, step: 1)
            if let message = validationMessage {
                Text(message).font(.footnote).foregroundStyle(.red)
            }
            HStack {
                Button("Save car") { save() }
                    .buttonStyle(.borderedProminent)
                    .disabled(validationMessage != nil)
                Spacer()
                Button("Cancel", role: .cancel) { onDone() }
            }
            Button("Reset to defaults", role: .destructive) { showResetConfirm = true }
                .confirmationDialog("Reset car to Dongfeng 007 Standard Range defaults (58.35 kWh)?", isPresented: $showResetConfirm) {
                    Button("Reset to defaults", role: .destructive) {
                        container.vehicleService.resetToDefaults()
                        loaded = false
                        loadDraft()
                        onDone()
                    }
                    Button("Keep my edits", role: .cancel) {}
                }
        }
        .onAppear { if !loaded { loadDraft(); loaded = true } }
    }

    private func loadDraft() {
        let v = container.vehicleService.defaultVehicle ?? LocalData.vehicle
        make = v.make; model = v.model
        batteryKwh = v.batteryKwh
        efficiency = v.efficiencyWhPerKm
        maxChargeKw = v.maxChargeKw
        connectors = Set(v.connectorTypes)
        currentSoc = container.vehicleService.currentSocPercent
        reserveSoc = container.vehicleService.reserveSocPercent
    }

    private func save() {
        let old = container.vehicleService.defaultVehicle ?? LocalData.vehicle
        var v = old
        v.make = make; v.model = model
        // Keep the usable/total ratio (e.g. 95%) when battery size changes.
        let ratio = old.batteryKwh > 0 ? old.usableBatteryKwh / old.batteryKwh : 0.95
        v.batteryKwh = batteryKwh
        v.usableBatteryKwh = batteryKwh * ratio
        v.efficiencyWhPerKm = efficiency
        v.maxChargeKw = maxChargeKw
        // CCS first so the charging filter prefers fast charging.
        v.connectorTypes = ConnectorType.allCases.filter { connectors.contains($0) }
        container.vehicleService.update(v, currentSocPercent: currentSoc, reserveSocPercent: reserveSoc)
        onDone()
    }
}
