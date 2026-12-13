import Foundation

/// Lane-cue inference from Apple Maps step instruction text.
/// MapKit does not expose lane counts/diagrams, so this only surfaces a cue
/// when the instruction itself mentions lanes/keeping/exit side. No cue =
/// no banner (graceful absence). Original implementation; no Waze data.
public struct LaneCue: Equatable, Sendable {
    public let icon: String   // SF Symbol
    public let text: String
    public static func parse(_ instruction: String) -> LaneCue? {
        let t = instruction.lowercased()
        // Explicit lane ordinal, e.g. "use the 2nd lane from the right"
        for (word, n) in [("1st", "1st"), ("2nd", "2nd"), ("3rd", "3rd"), ("4th", "4th"),
                          ("first", "1st"), ("second", "2nd"), ("third", "3rd")] where t.contains("\(word) lane") {
            let side = t.contains("from the right") ? " from right"
                : t.contains("from the left") ? " from left" : ""
            return LaneCue(icon: "arrow.up", text: "Use \(n) lane\(side)")
        }
        if t.contains("keep left") { return LaneCue(icon: "arrow.up.left", text: "Keep left") }
        if t.contains("keep right") { return LaneCue(icon: "arrow.up.right", text: "Keep right") }
        if t.contains("left lane") { return LaneCue(icon: "arrow.up.left", text: "Left lane") }
        if t.contains("right lane") { return LaneCue(icon: "arrow.up.right", text: "Right lane") }
        if t.contains("middle lane") { return LaneCue(icon: "arrow.up", text: "Middle lane") }
        if t.contains("exit") && t.contains("left") { return LaneCue(icon: "arrow.up.left", text: "Exit on the left") }
        if t.contains("exit") && t.contains("right") { return LaneCue(icon: "arrow.up.right", text: "Exit on the right") }
        if t.contains("slight left") { return LaneCue(icon: "arrow.up.left", text: "Bear left") }
        if t.contains("slight right") { return LaneCue(icon: "arrow.up.right", text: "Bear right") }
        return nil
    }
}

/// Speed-limit estimate for the speedometer.
///
/// Research 13 Dec 2026: OpenStreetMap carries maxspeed tags for many SG
/// expressway ways (ODbL), but extracting/bundling a reliable per-segment
/// table needs an OSM extract pipeline; not bundled in v8. Instead this uses
/// LTA's published general rules (accessed via LTA Expressways guidance,
/// Nov 2026): open expressways 90 km/h (some stretches 80), tunnels
/// 70–80 km/h, default other roads 50 km/h; Malaysia expressways 110 km/h.
/// Matched by road name in the current Apple instruction + coarse location.
/// Always labelled an estimate — posted signs govern.
public enum SpeedLimitEstimator {
    public struct Estimate: Sendable {
        public let kph: Int
        public let basis: String
    }
    private static let expressways90 = ["PIE", "AYE", "CTE", "SLE", "BKE", "KJE", "TPE", "ECP",
                                        "Pan Island", "Ayer Rajah", "Central Expressway",
                                        "Seletar Expressway", "Bukit Timah Expressway",
                                        "Kranji Expressway", "Tampines Expressway", "East Coast Parkway"]
    public static func estimate(instruction: String?, coordinate: GeoCoordinate?) -> Estimate {
        let text = instruction ?? ""
        // Tunnels first: KPE/MCE are largely tunnel, 70–80; use 80.
        if text.contains("KPE") || text.contains("Kallang") && text.contains("Paya Lebar")
            || text.contains("MCE") || text.contains("Marina Coastal") {
            return Estimate(kph: 80, basis: "Expressway tunnel estimate")
        }
        if expressways90.contains(where: { text.contains($0) }) {
            return Estimate(kph: 90, basis: "Expressway estimate (some stretches 80)")
        }
        if let c = coordinate, c.latitude > 1.55 {
            // Malaysia: expressway 110, other roads 90/60 — cannot tell apart
            // without road data; only claim 110 when instruction names a highway.
            if text.contains("E1") || text.contains("E2") || text.contains("PLUS")
                || text.contains("Lebuhraya") || text.contains("Expressway") {
                return Estimate(kph: 110, basis: "Malaysia expressway estimate")
            }
            return Estimate(kph: 90, basis: "Malaysia road estimate")
        }
        return Estimate(kph: 50, basis: "Default road estimate")
    }
}
