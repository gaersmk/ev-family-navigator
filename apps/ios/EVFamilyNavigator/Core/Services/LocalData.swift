import Foundation

/// Local-first data so the app is usable before the backend is deployed.
/// Everything here is clearly labelled demo data: it is NOT live charger
/// availability, pricing, or traffic. When the backend is live, services
/// prefer API data and only fall back to this when the API is unreachable.
enum LocalData {
    static let guestUserId = UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
    /// Jurong West, used when location is unavailable yet.
    static let defaultCoordinate = GeoCoordinate(latitude: 1.3404, longitude: 103.7090)

    /// Dongfeng 007 Cat A Standard Range: 58.35 kWh, 550 km claimed, RWD.
    /// Consumption kept at a conservative real-world 160 Wh/km (claimed
    /// 58.35/550 = 106 Wh/km is test-cycle, not highway/family driving);
    /// editable in Vehicle & battery.
    static var vehicle: Vehicle {
        Vehicle(userId: guestUserId, make: "Dongfeng", model: "007",
                batteryKwh: 58.35, efficiencyWhPerKm: 160,
                connectorTypes: [.ccs, .type2], maxChargeKw: 200, isDefault: true)
    }

    private static func station(_ name: String, _ lat: Double, _ lng: Double,
                                  kw: Double, priceMinor: Int) -> ChargingStation {
        ChargingStation(
            source: "demo", externalId: name,
            name: "\(name) (demo)",
            coordinate: GeoCoordinate(latitude: lat, longitude: lng),
            address: "Demo data — not live availability",
            operatorName: "Demo",
            chargers: [
                Charger(id: UUID(), connector: .ccs, maxKw: kw, status: .unknown,
                        pricePerKwh: Money(minorUnits: priceMinor)),
                Charger(id: UUID(), connector: .type2, maxKw: 22, status: .unknown,
                        pricePerKwh: Money(minorUnits: priceMinor))
            ],
            reliabilityScore: 0.5, confidenceScore: 0.5,
            amenities: ["Toilets", "Food nearby"], is24Hours: true)
    }

    static var chargers: [ChargingStation] {
        [
            station("Jurong East", 1.3329, 103.7436, kw: 120, priceMinor: 60),
            station("Jurong West", 1.3404, 103.7090, kw: 60, priceMinor: 55),
            station("Tuas", 1.3200, 103.6400, kw: 150, priceMinor: 60),
            station("Woodlands", 1.4382, 103.7890, kw: 120, priceMinor: 58),
            station("Ang Mo Kio", 1.3700, 103.8450, kw: 90, priceMinor: 55),
            station("Tampines", 1.3530, 103.9450, kw: 120, priceMinor: 58),
            station("Johor Bahru City", 1.4927, 103.7414, kw: 120, priceMinor: 45),
            station("Ayer Keroh, Melaka", 2.2700, 102.2900, kw: 150, priceMinor: 45),
            station("Seremban", 2.7300, 101.9400, kw: 150, priceMinor: 45),
            station("Kuala Lumpur", 3.1390, 101.6869, kw: 180, priceMinor: 45)
        ]
    }

    static func chargers(near coordinate: GeoCoordinate) -> [ChargingStation] {
        chargers.sorted { $0.coordinate.distance(to: coordinate) < $1.coordinate.distance(to: coordinate) }
    }

    static var favorites: [FavoriteLocation] {
        [
            FavoriteLocation(userId: guestUserId, kind: .home, name: "Home — Jurong West",
                             coordinate: defaultCoordinate, address: "Jurong West, Singapore"),
            FavoriteLocation(userId: guestUserId, kind: .place, name: "Kuala Lumpur",
                             coordinate: GeoCoordinate(latitude: 3.1390, longitude: 101.6869),
                             address: "Kuala Lumpur, Malaysia"),
            FavoriteLocation(userId: guestUserId, kind: .place, name: "Johor Bahru",
                             coordinate: GeoCoordinate(latitude: 1.4927, longitude: 103.7414),
                             address: "Johor Bahru, Malaysia")
        ]
    }

    // MARK: - Local favorites persistence (UserDefaults, guest mode)
    private static let favoritesKey = "localFavorites.v1"

    static func loadLocalFavorites() -> [FavoriteLocation]? {
        guard let data = UserDefaults.standard.data(forKey: favoritesKey) else { return nil }
        return try? JSONDecoder().decode([FavoriteLocation].self, from: data)
    }

    static func saveLocalFavorites(_ favorites: [FavoriteLocation]) {
        if let data = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(data, forKey: favoritesKey)
        }
    }
}
