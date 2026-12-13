import Foundation
@MainActor
final class VehicleService: ObservableObject {
    @Published var vehicles: [Vehicle]
    @Published var selected: Vehicle?
    @Published var currentSocPercent: Double
    @Published var reserveSocPercent: Double
    @Published var isLoading = false
    @Published var error: String?
    private let api: APIClientProtocol
    private let cache: DiskCache

    // Local persistence (guest/family mode): edited car survives relaunch
    // and takes precedence over the demo default and any API list.
    static let overrideKey = "vehicleOverride.v1"
    static let currentSocKey = "vehicleCurrentSocPercent"
    static let reserveSocKey = "vehicleReserveSocPercent"
    static var storedCurrentSoc: Soc {
        Soc((UserDefaults.standard.object(forKey: currentSocKey) as? Double) ?? 82)
    }
    static var storedReserveSoc: Soc {
        Soc((UserDefaults.standard.object(forKey: reserveSocKey) as? Double) ?? 20)
    }
    static func loadOverride() -> Vehicle? {
        guard let data = UserDefaults.standard.data(forKey: overrideKey),
              var vehicle = try? JSONDecoder().decode(Vehicle.self, from: data) else { return nil }
        // Migration: an override identical to the old wrong defaults
        // (70 kWh / 160 Wh/km / 200 kW) was never really edited — correct
        // it to the Dongfeng 007 Standard Range 58.35 kWh pack. Genuine
        // user edits are respected untouched.
        if abs(vehicle.batteryKwh - 70) < 0.001,
           abs(vehicle.efficiencyWhPerKm - 160) < 0.001,
           abs(vehicle.maxChargeKw - 200) < 0.001 {
            let ratio = vehicle.batteryKwh > 0 ? vehicle.usableBatteryKwh / vehicle.batteryKwh : 0.95
            vehicle.batteryKwh = 58.35
            vehicle.usableBatteryKwh = 58.35 * ratio
            if let migrated = try? JSONEncoder().encode(vehicle) {
                UserDefaults.standard.set(migrated, forKey: overrideKey)
            }
        }
        return vehicle
    }
    var hasOverride: Bool { Self.loadOverride() != nil }

    init(api: APIClientProtocol, cache: DiskCache) {
        self.api = api; self.cache = cache
        let initial = Self.loadOverride() ?? LocalData.vehicle
        vehicles = [initial]
        selected = initial
        currentSocPercent = Self.storedCurrentSoc.percent
        reserveSocPercent = Self.storedReserveSoc.percent
    }
    var defaultVehicle: Vehicle? { vehicles.first(where: { $0.isDefault }) ?? vehicles.first }

    func load() async {
        // An edited car is the user's car: never let demo/API data replace it.
        if let override = Self.loadOverride() {
            vehicles = [override] + vehicles.filter { $0.id != override.id && !$0.isDefault }
            selected = override
            return
        }
        isLoading = true; defer { isLoading = false }
        do {
            let fetched: [Vehicle] = try await api.get("v1/vehicles", query: [:])
            if !fetched.isEmpty { vehicles = fetched }
            selected = defaultVehicle
        } catch {
            if vehicles.isEmpty { vehicles = [LocalData.vehicle] }
            selected = defaultVehicle
        }
    }

    /// Save edited vehicle + battery settings locally (clamped to sane ranges;
    /// the editor validates before calling this).
    func update(_ vehicle: Vehicle, currentSocPercent: Double, reserveSocPercent: Double) {
        var v = vehicle
        v.make = v.make.trimmingCharacters(in: .whitespaces)
        v.model = v.model.trimmingCharacters(in: .whitespaces)
        v.batteryKwh = min(200, max(10, v.batteryKwh))
        v.usableBatteryKwh = min(v.batteryKwh, max(5, v.usableBatteryKwh))
        v.efficiencyWhPerKm = min(400, max(50, v.efficiencyWhPerKm))
        v.maxChargeKw = min(500, max(7, v.maxChargeKw))
        if v.connectorTypes.isEmpty { v.connectorTypes = [.ccs] }
        v.isDefault = true
        self.currentSocPercent = min(100, max(0, currentSocPercent))
        self.reserveSocPercent = min(80, max(0, reserveSocPercent))
        if let data = try? JSONEncoder().encode(v) {
            UserDefaults.standard.set(data, forKey: Self.overrideKey)
        }
        UserDefaults.standard.set(self.currentSocPercent, forKey: Self.currentSocKey)
        UserDefaults.standard.set(self.reserveSocPercent, forKey: Self.reserveSocKey)
        // Charging filter follows the car's first (fastest) connector.
        if let first = v.connectorTypes.first {
            UserDefaults.standard.set(first.rawValue, forKey: "preferredConnector")
        }
        vehicles = [v] + vehicles.filter { $0.id != v.id && !$0.isDefault }
        selected = v
    }

    func resetToDefaults() {
        UserDefaults.standard.removeObject(forKey: Self.overrideKey)
        UserDefaults.standard.removeObject(forKey: Self.currentSocKey)
        UserDefaults.standard.removeObject(forKey: Self.reserveSocKey)
        currentSocPercent = 82
        reserveSocPercent = 20
        vehicles = [LocalData.vehicle]
        selected = LocalData.vehicle
    }

    func add(_ vehicle: Vehicle) async {
        do { let created: Vehicle = try await api.post("v1/vehicles", body: vehicle); vehicles.append(created); selected = created }
        catch { vehicles.append(vehicle); selected = vehicle }
    }
}
