import Foundation

/// Local frequent/recent destinations, on-device only (UserDefaults).
/// Recorded on plan / search / navigation start. No backend, no sharing.
@MainActor
final class PlaceHistoryStore: ObservableObject {
    struct Entry: Codable, Identifiable, Equatable {
        var id: String { name.lowercased() }
        var name: String
        var latitude: Double
        var longitude: Double
        var count: Int
        var lastUsed: Date
        var coordinate: GeoCoordinate { GeoCoordinate(latitude: latitude, longitude: longitude) }
    }
    @Published private(set) var entries: [Entry] = []
    private let key = "placeHistory.v1"
    private let maxEntries = 30

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([Entry].self, from: data) {
            entries = decoded
        }
    }

    func record(name: String, coordinate: GeoCoordinate) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.lowercased() != "current location" else { return }
        if let i = entries.firstIndex(where: { $0.name.lowercased() == trimmed.lowercased() }) {
            entries[i].count += 1
            entries[i].lastUsed = Date()
            entries[i].latitude = coordinate.latitude
            entries[i].longitude = coordinate.longitude
        } else {
            entries.append(Entry(name: trimmed, latitude: coordinate.latitude,
                                 longitude: coordinate.longitude, count: 1, lastUsed: Date()))
        }
        entries.sort { ($0.count, $0.lastUsed) > ($1.count, $1.lastUsed) }
        entries = Array(entries.prefix(maxEntries))
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    /// Frequent first (count, then recency), filtered by query if given.
    func matching(_ query: String, limit: Int = 5) -> [Entry] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let pool = q.isEmpty ? entries : entries.filter { $0.name.lowercased().contains(q) }
        return Array(pool.prefix(limit))
    }
}
