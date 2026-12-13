import Foundation
import MapKit
@MainActor
final class ChargingService: ObservableObject {
    @Published var stations: [ChargingStation] = LocalData.chargers(near: LocalData.defaultCoordinate)
    @Published var isLoading = false
    @Published var error: String?
    @Published var filter: ChargeFilter = .all
    @Published var selectedOperator: String? = nil // nil = all operators
    enum ChargeFilter: String, CaseIterable { case all = "All", fastest = "Fastest", cheapest = "Cheap", mostReliable = "Reliable" }
    private let api: APIClientProtocol
    init(api: APIClientProtocol) { self.api = api }
    func nearby(_ coordinate: GeoCoordinate, radiusMetres: Int = 25000) async {
        isLoading = true; defer { isLoading = false }
        // Merge ALL sources; never early-return, which hid available
        // stations when one sparse source (e.g. OpenChargeMap SG: ~17
        // stations) replaced Apple Maps results entirely.
        var merged: [ChargingStation] = []
        if let fetched: [ChargingStation] = try? await api.get("v1/charging/stations/nearby", query: ["lat": "\(coordinate.latitude)", "lng": "\(coordinate.longitude)", "radius_m": "\(radiusMetres)"]) {
            merged += fetched
        }
        // Singapore live availability + price: LTA DataMall EVChargingPoints
        // (5-min updates, status 0 occupied / 1 available / 100 not available).
        if let lta = await ltaChargers(near: coordinate) { merged += lta }
        if let ocm = await openChargeMapChargers(near: coordinate) { merged += ocm }
        if let live = await appleMapsChargers(near: coordinate) { merged += live }
        if merged.isEmpty { merged = LocalData.chargers(near: coordinate) }
        // Dedupe same place from multiple sources (within 80 m, similar name),
        // preferring entries with live chargers/operator data.
        var deduped: [ChargingStation] = []
        for st in merged.sorted(by: { $0.chargers.count > $1.chargers.count }) {
            if deduped.contains(where: { $0.coordinate.distance(to: st.coordinate) < 80 }) { continue }
            deduped.append(st)
        }
        stations = deduped
            .filter { $0.coordinate.distance(to: coordinate) <= Double(radiusMetres) || $0.source == "demo" }
            .sorted { $0.coordinate.distance(to: coordinate) < $1.coordinate.distance(to: coordinate) }
    }
    /// LTA DataMall EV charging points by postal code (reverse-geocoded).
    /// Live per-connector status and price incl. GST. Needs user's free
    /// AccountKey in Settings; without it SG availability stays unknown.
    private func ltaChargers(near coordinate: GeoCoordinate) async -> [ChargingStation]? {
        guard let key = UserDefaults.standard.string(forKey: "ltaDataMallKey"),
              !key.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        let placemarks = try? await CLGeocoder().reverseGeocodeLocation(
            CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
        guard let postal = placemarks?.first?.postalCode, !postal.isEmpty,
              let url = URL(string: "https://datamall2.mytransport.sg/ltaodataservice/EVChargingPoints?PostalCode=\(postal)") else { return nil }
        var req = URLRequest(url: url)
        req.setValue(key, forHTTPHeaderField: "AccountKey")
        req.setValue("application/json", forHTTPHeaderField: "accept")
        req.timeoutInterval = 12
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        // Flexible parsing: value[] locations with chargingPoints[]/connectors[].
        func dicts(_ v: Any?) -> [[String: Any]] { (v as? [[String: Any]]) ?? [] }
        func num(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue ?? Double(v as? String ?? "") }
        func str(_ v: Any?) -> String? { v as? String }
        var result: [ChargingStation] = []
        for loc in dicts(root["value"]) {
            guard let lat = num(loc["latitude"] ?? loc["Latitude"]),
                  let lng = num(loc["longitude"] ?? loc["Longitude"]) else { continue }
            var chargers: [Charger] = []
            for cp in dicts(loc["chargingPoints"] ?? loc["ChargingPoints"]) {
                for conn in dicts(cp["connectors"] ?? cp["Connectors"]) {
                    let statusCode = num(conn["status"] ?? conn["Status"] ?? cp["status"]) ?? -1
                    let status: ChargerStatus = statusCode == 1 ? .available : (statusCode == 0 ? .inUse : .unknown)
                    let price = num(conn["price"] ?? conn["Price"])
                    chargers.append(Charger(id: UUID(),
                        connector: Self.connector(forTitle: str(conn["plugType"] ?? conn["PlugType"])),
                        maxKw: num(conn["chargingSpeed"] ?? conn["ChargingSpeed"]) ?? 0,
                        status: status,
                        pricePerKwh: price.map { Money(minorUnits: Int(($0 * 100).rounded()), currency: "SGD") }))
                }
            }
            result.append(ChargingStation(source: "ltaDataMall",
                externalId: str(loc["locationId"] ?? loc["LocationId"]) ?? "\(lat)-\(lng)",
                name: str(loc["name"] ?? loc["Name"]) ?? "EV charging point",
                coordinate: GeoCoordinate(latitude: lat, longitude: lng),
                address: str(loc["address"] ?? loc["Address"]),
                operatorName: str(loc["operator"] ?? loc["Operator"]),
                chargers: chargers, reliabilityScore: 0.9, confidenceScore: 0.9))
        }
        return result.isEmpty ? nil : result
    }
    private func appleMapsChargers(near coordinate: GeoCoordinate) async -> [ChargingStation]? {
        // Multiple queries: single generic phrase missed operator-named
        // stations (SP Mobility, Charge+, JomCharge...) in Apple POI search.
        let queries = ["electric vehicle charging station", "EV charging",
                       "SP Mobility", "Charge+", "CDG Energy", "Shell Recharge",
                       "JomCharge", "Gentari", "chargEV", "ChargeSini", "DC Handal"]
        var items: [MKMapItem] = []
        for q in queries {
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = q
            request.region = MKCoordinateRegion(center: coordinate.clLocation,
                                                span: MKCoordinateSpan(latitudeDelta: 0.3, longitudeDelta: 0.3))
            request.resultTypes = .pointOfInterest
            if let response = try? await MKLocalSearch(request: request).start() {
                items += response.mapItems
            }
        }
        let found = items.compactMap { item -> ChargingStation? in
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
            struct Operator: Decodable { let Title: String? }
            let OperatorInfo: Operator?
        }
        var req = URLRequest(url: comps.url!)
        req.timeoutInterval = 10
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let pois = try? JSONDecoder().decode([POI].self, from: data) else { return nil }
        return pois.map { poi in
            let chargers = (poi.Connections ?? []).map { c in
                Charger(id: UUID(), connector: Self.connector(forTitle: c.ConnectionType?.Title),
                        maxKw: c.PowerKW ?? 0,
                        status: .unknown, // OCM IsOperational is not live availability
                        pricePerKwh: nil)
            }
            return ChargingStation(source: "openChargeMap",
                                   externalId: "\(poi.ID)",
                                   name: poi.AddressInfo.Title ?? "Charging station",
                                   coordinate: GeoCoordinate(latitude: poi.AddressInfo.Latitude, longitude: poi.AddressInfo.Longitude),
                                   address: [poi.AddressInfo.AddressLine1, poi.AddressInfo.Town].compactMap { $0 }.joined(separator: ", "),
                                   operatorName: poi.OperatorInfo?.Title, chargers: chargers,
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
    /// Show ALL stations by default. Previously known-connector stations
    /// without the preferred plug were hidden (e.g. Type 2 AC hidden from
    /// CCS users, though the car accepts both). Now compatible sort first.
    private var compatible: [ChargingStation] {
        let preferred = UserDefaults.standard.string(forKey: "preferredConnector") ?? "CCS"
        let base = stations.filter { s in
            guard let op = selectedOperator else { return true }
            return OperatorRegistry.match(operatorName: s.operatorName, stationName: s.name)?.name == op
                || (s.operatorName ?? "").localizedCaseInsensitiveContains(op)
        }
        return base.sorted { a, b in
            func ok(_ s: ChargingStation) -> Bool {
                s.chargers.isEmpty || s.chargers.contains { $0.connector.rawValue == preferred || $0.connector == .type2 }
            }
            return ok(a) && !ok(b)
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
