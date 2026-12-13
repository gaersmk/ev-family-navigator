import Foundation
import MapKit

@MainActor
final class FamilyService: ObservableObject {
    @Published var stops: [FamilyStop] = []
    @Published var addedStops: [FamilyStop] = []
    @Published var comfort: FamilyComfortScore?
    @Published var isLoading = false
    @Published var error: String?
    private let api: APIClientProtocol
    private var destinationKey = "general"
    init(api: APIClientProtocol) { self.api = api }

    static func key(for trip: Trip?) -> String {
        guard let t = trip else { return "general" }
        return t.destination.name.lowercased().trimmingCharacters(in: .whitespaces)
    }
    func loadAdded(for trip: Trip?) {
        destinationKey = Self.key(for: trip)
        let all = (try? JSONDecoder().decode([String: [FamilyStop]].self,
                    from: UserDefaults.standard.data(forKey: "familyStops.v1") ?? Data())) ?? [:]
        addedStops = all[destinationKey] ?? []
    }
    private func persist() {
        var all = (try? JSONDecoder().decode([String: [FamilyStop]].self,
                    from: UserDefaults.standard.data(forKey: "familyStops.v1") ?? Data())) ?? [:]
        all[destinationKey] = addedStops
        if let data = try? JSONEncoder().encode(all) {
            UserDefaults.standard.set(data, forKey: "familyStops.v1")
        }
    }
    func add(_ stop: FamilyStop) {
        guard !addedStops.contains(where: { $0.name.lowercased() == stop.name.lowercased()
            && $0.coordinate.distance(to: stop.coordinate) < 100 }) else { return }
        addedStops.append(stop); persist()
    }
    func remove(at offsets: IndexSet) { addedStops.remove(atOffsets: offsets); persist() }
    func move(from: IndexSet, to: Int) { addedStops.move(fromOffsets: from, toOffset: to); persist() }

    func loadSuggestions(trip: Trip?) async {
        isLoading = true; defer { isLoading = false }
        loadAdded(for: trip)
        var centres: [GeoCoordinate] = []
        if let trip {
            centres.append(trip.destination.coordinate)
            if let poly = trip.route?.polyline, poly.count > 2 {
                centres.append(poly[poly.count / 2])
                centres.append(poly[poly.count / 4])
                centres.append(poly[(poly.count * 3) / 4])
            } else { centres.append(trip.origin.coordinate) }
        } else { centres = [LocalData.defaultCoordinate] }
        let queries: [(String, FamilyStopKind, Bool?)] = [
            ("halal restaurant", .halalFood, true),
            ("rest area R&R", .restArea, nil),
            ("playground", .playground, nil),
            ("masjid prayer room surau", .prayerRoom, nil),
            ("electric vehicle charging station halal food", .chargingFood, true)
        ]
        var found: [FamilyStop] = []
        for centre in centres {
            for (q, kind, halal) in queries {
                let req = MKLocalSearch.Request()
                req.naturalLanguageQuery = q
                req.region = MKCoordinateRegion(center: centre.clLocation,
                    span: MKCoordinateSpan(latitudeDelta: 0.35, longitudeDelta: 0.35))
                req.resultTypes = .pointOfInterest
                guard let resp = try? await MKLocalSearch(request: req).start() else { continue }
                for item in resp.mapItems.prefix(4) {
                    guard let name = item.name else { continue }
                    let c = item.placemark.coordinate
                    let coord = GeoCoordinate(latitude: c.latitude, longitude: c.longitude)
                    if found.contains(where: { $0.name.lowercased() == name.lowercased()
                        && $0.coordinate.distance(to: coord) < 150 }) { continue }
                    found.append(FamilyStop(kind: kind, name: name, coordinate: coord,
                        address: item.placemark.title, isHalal: halal,
                        distanceFromRouteMetres: coord.distance(to: centre),
                        durationMinutes: kind == .halalFood ? 45 : 20))
                }
            }
        }
        stops = found.sorted { ($0.distanceFromRouteMetres ?? 1e9) < ($1.distanceFromRouteMetres ?? 1e9) }
        if let trip { await comfortScore(tripId: trip.id) }
    }
    func stopsAlongRoute(tripId: UUID, childAges: [Int]) async {}
    func comfortScore(tripId: UUID) async {
        comfort = try? await api.get("v1/family/comfort/\(tripId.uuidString)", query: [:])
    }
}
