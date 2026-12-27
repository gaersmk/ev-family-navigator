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
            if let idx = deduped.firstIndex(where: { $0.coordinate.distance(to: st.coordinate) < 80 }) {
                deduped[idx] = Self.merged(deduped[idx], st)
            } else {
                deduped.append(st)
            }
        }
        deduped = await enrichWithGooglePhotos(deduped, near: coordinate)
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
        guard let (data, _) = try? await URLSession.shared.data(for: req) else { return nil }
        let result = Self.parseLTA(data)
        return result.isEmpty ? nil : result
    }
    /// Parse LTA DataMall EVChargingPoints (guide v6.7+). Real schema:
    /// root object (or value[]) of locations {name,address,latitude,
    /// longtitude [sic],locationId,status,chargingPoints[] {status,
    /// operator,position ("L1 Lot 123"),name,id,plugTypes[] {plugType,
    /// powerRating,chargingSpeed,price,priceType,evIds[] {status}}}}.
    /// Old flexible shapes (value[], connectors[]) still accepted.
    nonisolated static func parseLTA(_ data: Data) -> [ChargingStation] {
        guard let json = try? JSONSerialization.jsonObject(with: data) else { return [] }
        func dicts(_ v: Any?) -> [[String: Any]] { (v as? [[String: Any]]) ?? [] }
        func num(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue ?? Double((v as? String) ?? "") }
        func str(_ v: Any?) -> String? {
            if let s = v as? String, !s.trimmingCharacters(in: .whitespaces).isEmpty { return s }
            if let n = v as? NSNumber { return n.stringValue }
            return nil
        }
        var locations: [[String: Any]] = []
        if let root = json as? [String: Any] {
            if let value = root["value"] { locations = dicts(value) }
            else if root["chargingPoints"] != nil || root["latitude"] != nil { locations = [root] }
        } else if let arr = json as? [[String: Any]] { locations = arr }
        var result: [ChargingStation] = []
        for loc in locations {
            guard let lat = num(loc["latitude"] ?? loc["Latitude"]),
                  let lng = num(loc["longtitude"] ?? loc["longitude"] ?? loc["Longitude"]) else { continue }
            var chargers: [Charger] = []
            var positions: [String] = []
            var operatorName = str(loc["operator"] ?? loc["Operator"])
            for cp in dicts(loc["chargingPoints"] ?? loc["ChargingPoints"]) {
                if operatorName == nil { operatorName = str(cp["operator"] ?? cp["Operator"]) }
                if let pos = str(cp["position"] ?? cp["Position"]), !positions.contains(pos) {
                    positions.append(pos)
                }
                let plugTypes = dicts(cp["plugTypes"] ?? cp["PlugTypes"])
                if plugTypes.isEmpty {
                    // Legacy fallback: connectors[] directly on the point.
                    for conn in dicts(cp["connectors"] ?? cp["Connectors"]) {
                        let code = num(conn["status"] ?? conn["Status"] ?? cp["status"]) ?? -1
                        chargers.append(Charger(
                            connector: connector(forTitle: str(conn["plugType"] ?? conn["PlugType"])),
                            maxKw: num(conn["chargingSpeed"] ?? conn["ChargingSpeed"]) ?? 0,
                            status: code == 1 ? .available : (code == 0 ? .inUse : .unknown),
                            pricePerKwh: num(conn["price"] ?? conn["Price"]).map {
                                Money(minorUnits: Int(($0 * 100).rounded()), currency: "SGD") }))
                    }
                    continue
                }
                for plug in plugTypes {
                    let price = num(plug["price"] ?? plug["Price"])
                    let evIds = dicts(plug["evIds"] ?? plug["EvIds"] ?? plug["evIDs"])
                    if evIds.isEmpty {
                        let code = num(cp["status"] ?? cp["Status"]) ?? -1
                        chargers.append(Charger(
                            connector: connector(forTitle: str(plug["plugType"] ?? plug["PlugType"])),
                            maxKw: num(plug["chargingSpeed"] ?? plug["ChargingSpeed"]) ?? 0,
                            status: code == 1 ? .available : (code == 0 ? .inUse : .unknown),
                            pricePerKwh: price.map { Money(minorUnits: Int(($0 * 100).rounded()), currency: "SGD") }))
                    } else {
                        for ev in evIds {
                            // evId status: "1" free, "0" occupied, "" unavailable.
                            let s = str(ev["status"] ?? ev["Status"])
                            let status: ChargerStatus = s == "1" ? .available : (s == "0" ? .inUse : .unknown)
                            chargers.append(Charger(
                                connector: connector(forTitle: str(plug["plugType"] ?? plug["PlugType"])),
                                maxKw: num(plug["chargingSpeed"] ?? plug["ChargingSpeed"]) ?? 0,
                                status: status,
                                pricePerKwh: price.map { Money(minorUnits: Int(($0 * 100).rounded()), currency: "SGD") }))
                        }
                    }
                }
            }
            result.append(ChargingStation(source: "ltaDataMall",
                externalId: str(loc["locationId"] ?? loc["LocationId"]) ?? "\(lat)-\(lng)",
                name: str(loc["name"] ?? loc["Name"]) ?? "EV charging point",
                coordinate: GeoCoordinate(latitude: lat, longitude: lng),
                address: str(loc["address"] ?? loc["Address"]),
                operatorName: operatorName,
                chargers: chargers, reliabilityScore: 0.9, confidenceScore: 0.9,
                lotInfo: positions.isEmpty ? nil : positions.joined(separator: " · ")))
        }
        return result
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
            // includecomments=true also returns MediaItems (station photos).
            URLQueryItem(name: "includecomments", value: "true"),
            URLQueryItem(name: "key", value: key)
        ]
        var req = URLRequest(url: comps.url!)
        req.timeoutInterval = 10
        guard let (data, _) = try? await URLSession.shared.data(for: req) else { return nil }
        let result = Self.parseOCM(data)
        return result.isEmpty ? nil : result.sorted {
            $0.coordinate.distance(to: coordinate) < $1.coordinate.distance(to: coordinate) }
    }
    /// Parse OpenChargeMap POIs incl. MediaItems photos (featured first)
    /// and AccessComments (finding-it notes; lot/level/bay extracted).
    nonisolated static func parseOCM(_ data: Data) -> [ChargingStation] {
        struct POI: Decodable {
            struct Address: Decodable {
                let Title: String?; let AddressLine1: String?; let Town: String?
                let Latitude: Double; let Longitude: Double; let AccessComments: String?
            }
            struct Connection: Decodable {
                struct ConnType: Decodable { let Title: String? }
                struct Status: Decodable { let IsOperational: Bool? }
                let ConnectionType: ConnType?
                let PowerKW: Double?
                let StatusType: Status?
            }
            struct MediaItem: Decodable {
                let ItemURL: String?
                let ItemThumbnailURL: String?
                let IsFeaturedItem: Bool?
                let IsEnabled: Bool?
                let IsVideo: Bool?
            }
            let ID: Int
            let AddressInfo: Address
            let Connections: [Connection]?
            let UsageCost: String?
            struct Operator: Decodable { let Title: String? }
            let OperatorInfo: Operator?
            let MediaItems: [MediaItem]?
            let GeneralComments: String?
        }
        guard let pois = try? JSONDecoder().decode([POI].self, from: data) else { return [] }
        return pois.map { poi in
            let chargers = (poi.Connections ?? []).map { c in
                Charger(connector: connector(forTitle: c.ConnectionType?.Title),
                        maxKw: c.PowerKW ?? 0,
                        status: .unknown, // OCM IsOperational is not live availability
                        pricePerKwh: nil)
            }
            let media = (poi.MediaItems ?? [])
                .filter { $0.IsEnabled != false && $0.IsVideo != true }
                .sorted { ($0.IsFeaturedItem == true) && !($1.IsFeaturedItem == true) }
            var photos: [String] = []
            for m in media {
                if let u = m.ItemURL ?? m.ItemThumbnailURL, !photos.contains(u) { photos.append(u) }
            }
            let notes = [poi.AddressInfo.AccessComments, poi.GeneralComments]
                .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }.joined(separator: " ")
            return ChargingStation(source: "openChargeMap",
                                   externalId: "\(poi.ID)",
                                   name: poi.AddressInfo.Title ?? "Charging station",
                                   coordinate: GeoCoordinate(latitude: poi.AddressInfo.Latitude, longitude: poi.AddressInfo.Longitude),
                                   address: [poi.AddressInfo.AddressLine1, poi.AddressInfo.Town].compactMap { $0 }.joined(separator: ", "),
                                   operatorName: poi.OperatorInfo?.Title, chargers: chargers,
                                   reliabilityScore: 0.7, confidenceScore: 0.7,
                                   photoUrls: photos,
                                   photoSourceLabel: photos.isEmpty ? nil : "Exact station photo (OpenChargeMap)",
                                   lotInfo: extractLotInfo(from: notes),
                                   accessNotes: notes.isEmpty ? nil : notes)
        }
    }
    /// Extract a lot/level/bay phrase from free text, e.g.
    /// "Level B2, lots 123-124 near lift" -> "Level B2 · Lots 123-124".
    /// Returns nil rather than inventing a lot.
    nonisolated static func extractLotInfo(from text: String?) -> String? {
        guard let text, !text.isEmpty else { return nil }
        var parts: [String] = []
        let patterns = [
            #"(?i)\b(?:level|lvl|deck|basement)\s*[A-Za-z]?\d+\b"#,
            #"(?i)\b[BbLl]\d+\b"#,
            #"(?i)\b(?:lots?|bays?|stalls?)\s*[A-Za-z]?\d+(?:\s*[-–/&]\s*[A-Za-z]?\d+)*"#,
        ]
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let range = NSRange(text.startIndex..., in: text)
            for match in regex.matches(in: text, range: range) {
                if let r = Range(match.range, in: text) {
                    let found = String(text[r]).trimmingCharacters(in: .whitespaces)
                    if !parts.contains(where: { $0.lowercased() == found.lowercased() }) {
                        parts.append(found)
                    }
                }
            }
            if parts.count >= 2 { break }
        }
        return parts.isEmpty ? nil : parts.prefix(2).joined(separator: " · ")
    }
    /// Merge two records of the same place: keep the richer base, fill
    /// photos/lot/notes/chargers/operator from the other source.
    nonisolated static func merged(_ base: ChargingStation, _ other: ChargingStation) -> ChargingStation {
        var out = base
        for url in other.photoUrls where !out.photoUrls.contains(url) { out.photoUrls.append(url) }
        if out.photoSourceLabel == nil { out.photoSourceLabel = other.photoSourceLabel }
        if out.lotInfo == nil { out.lotInfo = other.lotInfo }
        if out.accessNotes == nil { out.accessNotes = other.accessNotes }
        if out.operatorName == nil { out.operatorName = other.operatorName }
        if out.address == nil { out.address = other.address }
        if out.chargers.isEmpty { out.chargers = other.chargers }
        out.reliabilityScore = max(out.reliabilityScore, other.reliabilityScore)
        out.confidenceScore = max(out.confidenceScore, other.confidenceScore)
        return out
    }
    // MARK: - Google Places photos (optional, user key in Settings)
    /// For stations still lacking a photo, look up a Google Places photo.
    /// Capped per load and cached, to stay inside the free tier
    /// (1,000 photo requests/month, then US$7/1,000). Key stays on phone.
    private func enrichWithGooglePhotos(_ stationsIn: [ChargingStation],
                                        near coordinate: GeoCoordinate) async -> [ChargingStation] {
        guard let key = UserDefaults.standard.string(forKey: "googlePlacesKey"),
              !key.trimmingCharacters(in: .whitespaces).isEmpty else { return stationsIn }
        var stations = stationsIn
        var lookups = 0
        let order = stations.indices.sorted {
            stations[$0].coordinate.distance(to: coordinate) < stations[$1].coordinate.distance(to: coordinate) }
        for idx in order {
            if !stations[idx].photoUrls.isEmpty || stations[idx].source == "demo" { continue }
            let cacheKey = "googlePhoto.\(stations[idx].source).\(stations[idx].externalId)"
            if let cached = UserDefaults.standard.string(forKey: cacheKey), !cached.isEmpty {
                stations[idx].photoUrls = [cached]
                stations[idx].photoSourceLabel = "Google Places photo"
                continue
            }
            if lookups >= 12 { break }
            lookups += 1
            if let url = await googlePhotoURL(for: stations[idx], key: key) {
                stations[idx].photoUrls = [url]
                stations[idx].photoSourceLabel = "Google Places photo"
                UserDefaults.standard.set(url, forKey: cacheKey)
            }
        }
        return stations
    }
    private func googlePhotoURL(for station: ChargingStation, key: String) async -> String? {
        struct SearchBody: Encodable {
            struct Bias: Encodable {
                struct Circle: Encodable {
                    struct Centre: Encodable { let latitude: Double; let longitude: Double }
                    let center: Centre; let radius: Double
                }
                let circle: Circle
            }
            let textQuery: String
            let locationBias: Bias
            let maxResultCount: Int
        }
        struct SearchResponse: Decodable {
            struct Place: Decodable {
                struct Location: Decodable { let latitude: Double; let longitude: Double }
                struct Photo: Decodable { let name: String }
                let id: String?
                let location: Location?
                let photos: [Photo]?
            }
            let places: [Place]?
        }
        let query = [station.name, station.address].compactMap { $0 }.joined(separator: " ")
        let body = SearchBody(
            textQuery: query,
            locationBias: .init(circle: .init(
                center: .init(latitude: station.coordinate.latitude,
                              longitude: station.coordinate.longitude),
                radius: 500)),
            maxResultCount: 5)
        guard let url = URL(string: "https://places.googleapis.com/v1/places:searchText"),
              let payload = try? JSONEncoder().encode(body) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.httpBody = payload
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(key, forHTTPHeaderField: "X-Goog-Api-Key")
        req.setValue("places.id,places.displayName,places.location,places.photos",
                     forHTTPHeaderField: "X-Goog-FieldMask")
        req.timeoutInterval = 10
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let decoded = try? JSONDecoder().decode(SearchResponse.self, from: data),
              let places = decoded.places else { return nil }
        // Only accept a place within 300 m so the photo is this station.
        let match = places.first { place in
            guard let loc = place.location, !(place.photos ?? []).isEmpty else { return false }
            return GeoCoordinate(latitude: loc.latitude, longitude: loc.longitude)
                .distance(to: station.coordinate) <= 300
        }
        guard let photoName = match?.photos?.first?.name else { return nil }
        var comps = URLComponents(string: "https://places.googleapis.com/v1/\(photoName)/media")!
        comps.queryItems = [URLQueryItem(name: "maxWidthPx", value: "800"),
                            URLQueryItem(name: "key", value: key)]
        return comps.url?.absoluteString
    }
    private nonisolated static func connector(forTitle title: String?) -> ConnectorType {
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
