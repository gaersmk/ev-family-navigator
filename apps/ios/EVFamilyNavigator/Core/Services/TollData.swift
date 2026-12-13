import Foundation

/// ERP + Malaysia toll estimates bundled for offline route costing.
///
/// Sources (researched 13 Dec 2026):
/// - Singapore ERP: LTA rate table effective 23 Nov 2026 (school-holiday rates
///   to 31 Dec 2026; normal rates resume 4 Jan 2027), via LTA OneMotoring /
///   DataMall as summarised by carma.sg (updated 12 Dec 2026) and
///   insingapore.com. Weekdays only; no charge Sat/Sun/public holidays.
///   Bands below are car rates; shoulder 5-minute steps are simplified.
/// - Malaysia PLUS (E2): Class 1 car, closed system. Sungai Besi–Skudai
///   RM33.21 one way (PLUS Toll Fare Calculator, read 25–27 Oct 2026).
///   Per-plaza segment values below are an allocation of that total by
///   segment length, so a partial corridor sums approximately; the exact
///   charge depends on entry/exit plazas.
/// Gantry/plaza coordinates are approximate road positions for route matching.
/// Rates change quarterly (ERP) — UI must show `ratesAsOf`.
public enum TollData {
    public static let ratesAsOf = "23 Nov 2026 (ERP) / Oct 2026 (PLUS)"

    public struct Band: Sendable {
        public let startMinute: Int  // minutes from midnight, inclusive
        public let endMinute: Int    // exclusive
        public let rateSGD: Double
        public var label: String { "\(clock(startMinute))–\(clock(endMinute))" }
        func clock(_ m: Int) -> String { String(format: "%d:%02d", m / 60, m % 60) }
    }
    public struct Gantry: Sendable {
        public let name: String
        public let coordinate: GeoCoordinate
        public let bands: [Band]  // weekday car bands
    }
    public struct Plaza: Sendable {
        public let name: String
        public let coordinate: GeoCoordinate
        public let segmentMYR: Double
    }
    public struct Charge: Identifiable, Sendable {
        public var id: String { name }
        public let name: String
        public let amount: Double
        public let currency: String  // "SGD" or "MYR"
        public let detail: String    // active window or plaza note
    }
    public struct Summary: Sendable {
        public let charges: [Charge]
        public var totalSGD: Double { charges.filter { $0.currency == "SGD" }.reduce(0) { $0 + $1.amount } }
        public var totalMYR: Double { charges.filter { $0.currency == "MYR" }.reduce(0) { $0 + $1.amount } }
        public var headline: String {
            var parts: [String] = []
            if totalSGD > 0 { parts.append(String(format: "ERP S$%.2f", totalSGD)) }
            if totalMYR > 0 { parts.append(String(format: "Tolls RM%.2f", totalMYR)) }
            return parts.isEmpty ? "No ERP/toll charge" : parts.joined(separator: " • ")
        }
    }

    private static func b(_ s: Int, _ e: Int, _ r: Double) -> Band { Band(startMinute: s, endMinute: e, rateSGD: r) }
    private static func g(_ name: String, _ lat: Double, _ lng: Double, _ bands: [Band]) -> Gantry {
        Gantry(name: name, coordinate: GeoCoordinate(latitude: lat, longitude: lng), bands: bands)
    }

    /// Charging ERP gantries in the 23 Nov 2026 table (others are S$0).
    public static let gantries: [Gantry] = [
        g("AYE citybound after Jurong Town Hall", 1.3320, 103.7420,
          [b(420,450,1), b(450,455,2.5), b(455,475,4), b(475,480,3), b(480,510,2), b(510,515,2.5),
           b(515,535,3), b(535,540,2.5), b(540,565,2), b(565,570,1.5), b(570,595,1), b(595,600,0.5),
           b(1050,1055,1.5), b(1055,1075,3), b(1075,1080,2), b(1080,1105,1), b(1105,1110,0.5)]),
        g("AYE between Portsdown Rd and Alexandra Rd", 1.2960, 103.8000,
          [b(480,510,1), b(510,540,2)]),
        g("AYE Tuasbound after North Buona Vista", 1.3060, 103.7860,
          [b(1020,1050,1), b(1050,1080,2), b(1080,1110,3), b(1110,1140,2), b(1140,1170,1)]),
        g("CTE southbound after Braddell Rd", 1.3420, 103.8480,
          [b(450,480,1), b(480,510,3), b(510,540,4), b(540,570,3), b(570,600,2)]),
        g("CTE slip road to PIE (Changi)", 1.3310, 103.8540,
          [b(450,480,1), b(480,510,3), b(510,540,5), b(540,570,4), b(570,600,3)]),
        g("CTE southbound Ang Mo Kio Ave 1 to Braddell Rd", 1.3550, 103.8450,
          [b(420,480,1), b(480,540,3), b(540,600,1)]),
        g("CTE northbound between PIE and Braddell Rd", 1.3370, 103.8520,
          [b(1050,1080,2), b(1080,1110,4), b(1110,1140,3), b(1140,1170,2)]),
        g("CTE northbound Jalan Bahagia to PIE", 1.3260, 103.8550,
          [b(1050,1080,1)]),
        g("KPE southbound after Defu Flyover", 1.3580, 103.8920,
          [b(450,480,3), b(480,510,4), b(510,540,5), b(540,570,1)]),
        g("PIE eastbound after Kallang Bahru", 1.3260, 103.8630,
          [b(450,480,1), b(480,510,2), b(510,540,4), b(540,570,2), b(570,600,1)]),
        g("PIE eastbound after Adam Rd", 1.3310, 103.8150,
          [b(450,510,1), b(510,540,2)]),
        g("PIE slip road into CTE", 1.3280, 103.8500,
          [b(450,480,1), b(480,510,2), b(510,540,4), b(540,570,2), b(570,600,1)]),
        g("PIE westbound before Eunos Link", 1.3230, 103.9030,
          [b(480,510,1), b(510,540,2), b(540,570,1)]),
        g("Orchard Cordon", 1.3040, 103.8320,
          [b(660,665,0.5), b(665,1135,1), b(1135,1140,0.5)]),
    ]

    /// PLUS E2 plazas, Johor–KL corridor. Segment values sum to RM33.21
    /// (Sungai Besi–Skudai Class 1, Oct 2026) over the full corridor.
    public static let plazas: [Plaza] = [
        Plaza(name: "Skudai", coordinate: GeoCoordinate(latitude: 1.558, longitude: 103.659), segmentMYR: 1.80),
        Plaza(name: "Sedenak", coordinate: GeoCoordinate(latitude: 1.630, longitude: 103.630), segmentMYR: 1.60),
        Plaza(name: "Simpang Renggam", coordinate: GeoCoordinate(latitude: 1.720, longitude: 103.560), segmentMYR: 1.40),
        Plaza(name: "Machap", coordinate: GeoCoordinate(latitude: 1.790, longitude: 103.530), segmentMYR: 2.60),
        Plaza(name: "Ayer Hitam", coordinate: GeoCoordinate(latitude: 1.918, longitude: 103.181), segmentMYR: 2.20),
        Plaza(name: "Yong Peng", coordinate: GeoCoordinate(latitude: 2.010, longitude: 103.060), segmentMYR: 4.40),
        Plaza(name: "Pagoh", coordinate: GeoCoordinate(latitude: 2.140, longitude: 102.780), segmentMYR: 3.60),
        Plaza(name: "Tangkak", coordinate: GeoCoordinate(latitude: 2.260, longitude: 102.540), segmentMYR: 1.40),
        Plaza(name: "Jasin", coordinate: GeoCoordinate(latitude: 2.310, longitude: 102.430), segmentMYR: 2.00),
        Plaza(name: "Ayer Keroh", coordinate: GeoCoordinate(latitude: 2.270, longitude: 102.290), segmentMYR: 2.40),
        Plaza(name: "Simpang Ampat", coordinate: GeoCoordinate(latitude: 2.430, longitude: 102.170), segmentMYR: 2.20),
        Plaza(name: "Pedas Linggi", coordinate: GeoCoordinate(latitude: 2.580, longitude: 102.040), segmentMYR: 1.80),
        Plaza(name: "Seremban", coordinate: GeoCoordinate(latitude: 2.700, longitude: 101.960), segmentMYR: 2.00),
        Plaza(name: "Nilai", coordinate: GeoCoordinate(latitude: 2.800, longitude: 101.820), segmentMYR: 1.90),
        Plaza(name: "Bangi", coordinate: GeoCoordinate(latitude: 2.940, longitude: 101.760), segmentMYR: 1.91),
        Plaza(name: "Sungai Besi", coordinate: GeoCoordinate(latitude: 3.060, longitude: 101.710), segmentMYR: 0),
    ]

    /// Shortest distance (metres) from a point to any polyline segment.
    /// Vertex-only matching missed PLUS plazas: highway polyline vertices
    /// can be kilometres apart and bundled plaza coordinates are
    /// approximate, so Jurong->KL matched only Skudai (RM1.80 of RM33.21).
    static func distanceToPolyline(_ point: GeoCoordinate, _ polyline: [GeoCoordinate]) -> Double {
        // Local equirectangular projection around the point (metres).
        let latRad = point.latitude * .pi / 180
        func xy(_ c: GeoCoordinate) -> (x: Double, y: Double) {
            ((c.longitude - point.longitude) * 111_320 * cos(latRad),
             (c.latitude - point.latitude) * 110_540)
        }
        var best = Double.greatestFiniteMagnitude
        for i in 1..<polyline.count {
            let a = xy(polyline[i - 1]), b = xy(polyline[i])
            let dx = b.x - a.x, dy = b.y - a.y
            let lenSq = dx * dx + dy * dy
            let t = lenSq == 0 ? 0 : max(0, min(1, -(a.x * dx + a.y * dy) / lenSq))
            let px = a.x + t * dx, py = a.y + t * dy
            best = min(best, (px * px + py * py).squareRoot())
        }
        return best
    }

    /// Match gantries within 200 m of the route line, plazas within 2 km
    /// (plazas are >10 km apart, so 2 km cannot double-match; coordinates
    /// are approximate). Each charged once.
    /// ERP cost uses the band active at `departure` (weekdays only; public
    /// holidays not modelled). Gantries passed outside their windows are
    /// listed at S$0 with the window, so timings are visible either way.
    public static func summary(polyline: [GeoCoordinate], departure: Date = Date()) -> Summary {
        guard polyline.count > 1 else { return Summary(charges: []) }
        var charges: [Charge] = []
        let cal = Calendar(identifier: .gregorian)
        var sgCal = cal
        sgCal.timeZone = TimeZone(identifier: "Asia/Singapore") ?? .current
        let weekday = sgCal.component(.weekday, from: departure)  // 1 Sun … 7 Sat
        let minute = sgCal.component(.hour, from: departure) * 60 + sgCal.component(.minute, from: departure)
        let isWeekday = (2...6).contains(weekday)
        for gantry in gantries where distanceToPolyline(gantry.coordinate, polyline) <= 200 {
            let window = gantry.bands.first.map { "\($0.label)" } ?? ""
            let last = gantry.bands.last.map { "\($0.label)" } ?? ""
            let span = gantry.bands.count > 1 ? "\(window) … \(last)" : window
            if isWeekday, let band = gantry.bands.first(where: { minute >= $0.startMinute && minute < $0.endMinute }) {
                charges.append(Charge(name: gantry.name, amount: band.rateSGD, currency: "SGD",
                                      detail: "Active \(band.label) weekdays"))
            } else {
                charges.append(Charge(name: gantry.name, amount: 0, currency: "SGD",
                                      detail: "No charge now • active \(span) weekdays"))
            }
        }
        for plaza in plazas where plaza.segmentMYR > 0
            && distanceToPolyline(plaza.coordinate, polyline) <= 2000 {
            charges.append(Charge(name: "PLUS \(plaza.name)", amount: plaza.segmentMYR, currency: "MYR",
                                  detail: "Segment estimate, Class 1 car"))
        }
        return Summary(charges: charges)
    }
}
