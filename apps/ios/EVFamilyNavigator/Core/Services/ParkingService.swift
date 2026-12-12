import Foundation
import MapKit

/// Parking: backend when deployed; else LTA DataMall CarParkAvailabilityv2
/// (live lots for HDB/URA/LTA carparks, updates ~1 min, free key in Settings);
/// else Apple Maps parking places (locations only, no lots/price).
/// Prices: LTA feed has no rates, so HDB/URA show the standard short-term
/// rate ($0.60/30 min outside Central Area, $1.20/30 min inside; day caps
/// $12/$20, night cap $5) labelled as standard rate. Mall (LTA agency)
/// rates vary by operator and are shown as unknown.
@MainActor
final class ParkingService: ObservableObject {
    @Published var facilities: [ParkingFacility] = []
    @Published var isLoading = false
    @Published var error: String?
    @Published var sourceNote: String?
    private let api: APIClientProtocol
    init(api: APIClientProtocol) { self.api = api }

    func nearby(_ coordinate: GeoCoordinate, destination: GeoCoordinate? = nil, radiusMetres: Int = 2000) async {
        isLoading = true; defer { isLoading = false }
        if let fetched: [ParkingFacility] = try? await api.get("v1/parking/nearby", query: ["lat": "\(coordinate.latitude)", "lng": "\(coordinate.longitude)", "radius_m": "\(radiusMetres)"]),
           !fetched.isEmpty {
            facilities = fetched
            sourceNote = "Live from EV Family Navigator"
            return
        }
        if let live = await fetchLTA(near: coordinate), !live.isEmpty {
            facilities = live
            sourceNote = "Live lots from LTA DataMall (updates ~1 min). HDB/URA price is the standard rate; mall rates vary."
            return
        }
        let places = await fetchAppleMaps(near: coordinate)
        if !places.isEmpty {
            facilities = places
            sourceNote = "Locations from Apple Maps. Add your free LTA DataMall key in Settings for live lots and standard HDB/URA rates."
            return
        }
        sourceNote = "No parking found nearby. Add your free LTA DataMall key in Settings for live lots."
    }

    private func fetchLTA(near coordinate: GeoCoordinate) async -> [ParkingFacility]? {
        guard let key = UserDefaults.standard.string(forKey: "ltaDataMallKey"), !key.isEmpty else { return nil }
        struct Response: Decodable { let value: [Item] }
        struct Item: Decodable {
            let carParkId: String
            let area: String
            let development: String
            let location: String
            let availableLots: Int
            let lotType: String
            let agency: String
            enum CodingKeys: String, CodingKey {
                case carParkId = "CarParkID"
                case area = "Area"
                case development = "Development"
                case location = "Location"
                case availableLots = "AvailableLots"
                case lotType = "LotType"
                case agency = "Agency"
            }
        }
        var all: [Item] = []
        for skip in stride(from: 0, to: 3000, by: 500) {
            guard let url = URL(string: "https://datamall2.mytransport.sg/ltaodataservice/CarParkAvailabilityv2?$skip=\(skip)") else { break }
            var req = URLRequest(url: url)
            req.setValue(key, forHTTPHeaderField: "AccountKey")
            req.setValue("application/json", forHTTPHeaderField: "accept")
            req.timeoutInterval = 15
            guard let (data, _) = try? await URLSession.shared.data(for: req),
                  let decoded = try? JSONDecoder().decode(Response.self, from: data) else { break }
            all += decoded.value
            if decoded.value.count < 500 { break }
        }
        let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let mapped: [(Double, ParkingFacility)] = all.compactMap { item in
            guard item.lotType == "C" else { return nil }
            let parts = item.location.split(separator: " ").compactMap { Double($0) }
            guard parts.count == 2 else { return nil }
            let coord = GeoCoordinate(latitude: parts[0], longitude: parts[1])
            let distance = origin.distance(from: CLLocation(latitude: parts[0], longitude: parts[1]))
            guard distance <= 3000 else { return nil }
            let central = (1.27...1.31).contains(parts[0]) && (103.83...103.87).contains(parts[1])
            let isPublic = item.agency == "HDB" || item.agency == "URA"
            let hourly: Money? = isPublic ? Money(minorUnits: central ? 240 : 120, currency: "SGD") : nil
            let daily: Money? = isPublic ? Money(minorUnits: central ? 2000 : 1200, currency: "SGD") : nil
            let facility = ParkingFacility(
                source: "ltaDataMall",
                externalId: item.carParkId,
                name: item.development.isEmpty ? item.carParkId : item.development,
                coordinate: coord,
                address: item.area.isEmpty ? item.agency : "\(item.agency) • \(item.area)",
                availableBays: item.availableLots,
                hourlyRate: hourly,
                dailyRate: daily,
                restrictions: isPublic ? "Standard \(item.agency) rate\(central ? " (Central Area)" : ""); night cap $5 (10.30pm–7am)" : "Mall rate set by operator",
                updatedAt: Date())
            return (distance, facility)
        }
        return mapped.sorted { $0.0 < $1.0 }.prefix(30).map { $0.1 }
    }

    private func fetchAppleMaps(near coordinate: GeoCoordinate) async -> [ParkingFacility] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "parking"
        request.region = MKCoordinateRegion(center: coordinate.clLocation,
                                            span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03))
        guard let response = try? await MKLocalSearch(request: request).start() else { return [] }
        let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return response.mapItems
            .sorted { origin.distance(from: $0.placemark.location ?? origin) < origin.distance(from: $1.placemark.location ?? origin) }
            .prefix(30)
            .map { item in
                ParkingFacility(source: "appleMaps",
                                name: item.name ?? "Parking",
                                coordinate: GeoCoordinate(latitude: item.placemark.coordinate.latitude,
                                                          longitude: item.placemark.coordinate.longitude),
                                address: item.placemark.title,
                                restrictions: "Rate not available from Apple Maps",
                                updatedAt: Date())
            }
    }
}
