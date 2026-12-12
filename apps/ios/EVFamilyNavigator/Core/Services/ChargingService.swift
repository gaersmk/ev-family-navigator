import Foundation
import MapKit
@MainActor
final class ChargingService: ObservableObject {
    @Published var stations: [ChargingStation] = LocalData.chargers(near: LocalData.defaultCoordinate)
    @Published var isLoading = false
    @Published var error: String?
    @Published var filter: ChargeFilter = .all
    enum ChargeFilter: String, CaseIterable { case all = "All", fastest = "Fastest", cheapest = "Cheapest", mostReliable = "Most reliable" }
    private let api: APIClientProtocol
    init(api: APIClientProtocol) { self.api = api }
    func nearby(_ coordinate: GeoCoordinate, radiusMetres: Int = 5000) async {
        isLoading = true; defer { isLoading = false }
        // 1) Backend, when deployed.
        if let fetched: [ChargingStation] = try? await api.get("v1/charging/stations/nearby", query: ["lat": "\(coordinate.latitude)", "lng": "\(coordinate.longitude)", "radius_m": "\(radiusMetres)"]),
           !fetched.isEmpty {
            stations = fetched
            return
        }
        // 2) OpenChargeMap, when the user entered their free key in Settings:
        //    connector, power and status where listed.
        if let ocm = await openChargeMapChargers(near: coordinate), !ocm.isEmpty {
            stations = ocm
            return
        }
        // 3) Live places from Apple Maps. Real locations/names/addresses,
        //    but no live availability, connector, or price data.
        if let live = await appleMapsChargers(near: coordinate), !live.isEmpty {
            stations = live
            return
        }
        // 4) Demo fallback, nearest first. Not live availability.
        stations = LocalData.chargers(near: coordinate)
    }
    private func appleMapsChargers(near coordinate: GeoCoordinate) async -> [ChargingStation]? {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "electric vehicle charging station"
        request.region = MKCoordinateRegion(center: coordinate.clLocation,
                                            span: MKCoordinateSpan(latitudeDelta: 0.15, longitudeDelta: 0.15))
        request.resultTypes = .pointOfInterest
        guard let response = try? await MKLocalSearch(request: request).start() else { return nil }
        let found = response.mapItems.compactMap { item -> ChargingStation? in
            guard let name = item.name else { return nil }
            let c = item.placemark.coordinate
            let coord = GeoCoordinate(latitude: c.latitude, longitude: c.longitude)
            let address = [item.placemark.thoroughfare, item.placemark.locality]
                .compactMap { $0 }.joined(separator: ", ")
            return ChargingStation(source: "appleMaps",
                                   externalId: "\(name)-\(c.latitude)-\(c.longitude)",
                                   name: name, coordinate: coord,
                                   address: address.isEmpty ? nil : address,
                                   operatorName: nil, chargers: [],
                                   reliabilityScore: 0.5, confidenceScore: 0.5)
        }
        return found.sorted { $0.coordinate.distance(to: coordinate) < $1.coordinate.distance(to: coordinate) }
    }
    private func openChargeMapChargers(near coordinate: GeoCoordinate) async -> [ChargingStation]? {
        guard let key = UserDefaults.standard.string(forKey: "openChargeMapKey"),
              !key.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        var comps = URLComponents(string: "https://api.openchargemap.io/v3/poi/")!
        comps.queryItems = [
            URLQueryItem(name: "output", value: "json"),
            URLQueryItem(name: "latitude", value: "\(coordinate.latitude)"),
            URLQueryItem(name: "longitude", value: "\(coordinate.longitude)"),
            URLQueryItem(name: "distance", value: "15"),
            URLQueryItem(name: "distanceunit", value: "KM"),
            URLQueryItem(name: "maxresults", value: "50"),
            URLQueryItem(name: "key", value: key)
        ]
        struct POI: Decodable {
            struct Address: Decodable { let Title: String?; let AddressLine1: String?; let Town: String?; let Latitude: Double; let Longitude: Double }
            struct Connection: Decodable {
                struct ConnType: Decodable { let Title: String? }
                struct Status: Decodable { let IsOperational: Bool? }
                let ConnectionType: ConnType?
                let PowerKW: Double?
                let StatusType: Status?
            }
            let ID: Int
            let AddressInfo: Address
            let Connections: [Connection]?
            let UsageCost: String?
        }
        var req = URLRequest(url: comps.url!)
        req.timeoutInterval = 10
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let pois = try? JSONDecoder().decode([POI].self, from: data) else { return nil }
        return pois.map { poi in
            let chargers = (poi.Connections ?? []).map { c in
                Charger(id: UUID(), connector: Self.connector(forTitle: c.ConnectionType?.Title),
                        maxKw: c.PowerKW ?? 0,
                        status: (c.StatusType?.IsOperational ?? true) ? .available : .offline,
                        pricePerKwh: nil)
            }
            return ChargingStation(source: "openChargeMap",
                                   externalId: "\(poi.ID)",
                                   name: poi.AddressInfo.Title ?? "Charging station",
                                   coordinate: GeoCoordinate(latitude: poi.AddressInfo.Latitude, longitude: poi.AddressInfo.Longitude),
                                   address: [poi.AddressInfo.AddressLine1, poi.AddressInfo.Town].compactMap { $0 }.joined(separator: ", "),
                                   operatorName: nil, chargers: chargers,
                                   reliabilityScore: 0.7, confidenceScore: 0.7)
        }.sorted { $0.coordinate.distance(to: coordinate) < $1.coordinate.distance(to: coordinate) }
    }
    private static func connector(forTitle title: String?) -> ConnectorType {
        let t = (title ?? "").lowercased()
        if t.contains("chademo") { return .chademo }
        if t.contains("type 2") || t.contains("mennekes") { return .type2 }
        if t.contains("nacs") || t.contains("tesla") { return .nacs }
        return .ccs
    }
    /// Waze-style plug filter: hide stations whose known connectors don't
    /// include the user's preferred connector. Unknown-connector stations
    /// (Apple Maps) stay visible.
    private var compatible: [ChargingStation] {
        let preferred = UserDefaults.standard.string(forKey: "preferredConnector") ?? "CCS"
        return stations.filter { s in
            s.chargers.isEmpty || s.chargers.contains { $0.connector.rawValue == preferred }
        }
    }
    var filtered: [ChargingStation] {
        switch filter {
        case .all: return compatible
        case .fastest: return compatible.sorted { $0.maxKw > $1.maxKw }
        case .cheapest: return compatible.sorted { ($0.chargers.first?.pricePerKwh?.minorUnits ?? .max) < ($1.chargers.first?.pricePerKwh?.minorUnits ?? .max) }
        case .mostReliable: return compatible.sorted { $0.confidenceScore > $1.confidenceScore }
        }
    }
    func startSession(station: ChargingStation, vehicle: Vehicle, startSoc: Soc, targetSoc: Soc) async -> ChargingSession? {
        struct Req: Encodable { let stationId: UUID; let startSocPercent: Double; let targetSocPercent: Double }
        return try? await api.post("v1/charging/sessions", body: Req(stationId: station.id, startSocPercent: startSoc.percent, targetSocPercent: targetSoc.percent))
    }
}
