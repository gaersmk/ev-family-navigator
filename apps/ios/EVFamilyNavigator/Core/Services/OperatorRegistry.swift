import Foundation

/// Operator directory for Singapore + Malaysia, researched 13 Dec 2026.
/// Prices are TYPICAL published/aggregator medians, site-specific in both
/// countries — always label as typical and check operator app. Per-station
/// live price/availability in SG comes from LTA DataMall EVChargingPoints.
/// Malaysia has no documented public live availability feed (Dec 2026):
/// availability there is unknown, deep-link to operator app.
public struct ChargingOperator: Identifiable, Equatable, Sendable {
    public var id: String { name }
    public let name: String
    public let country: String // "SG" or "MY"
    public let connectors: String
    public let typicalPrice: String
    public let priceDate: String
    public let website: String?
    public let liveAvailability: Bool // true only via LTA feed (SG)
    public init(name: String, country: String, connectors: String, typicalPrice: String,
                priceDate: String, website: String?, liveAvailability: Bool) {
        self.name = name; self.country = country; self.connectors = connectors
        self.typicalPrice = typicalPrice; self.priceDate = priceDate
        self.website = website; self.liveAvailability = liveAvailability
    }
}

public enum OperatorRegistry {
    public static let researchedDate = "13 Dec 2026"
    public static let all: [ChargingOperator] = [
        // Singapore — live status/price per station via LTA DataMall.
        .init(name: "SP Mobility", country: "SG", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC ~S$0.70/kWh, DC ~S$0.95/kWh typical", priceDate: "12 Dec 2026",
              website: "https://www.spmobility.sg/", liveAvailability: true),
        .init(name: "Charge+", country: "SG", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC ~S$0.65/kWh, DC ~S$0.75/kWh typical", priceDate: "12 Dec 2026",
              website: "https://www.chargeplus.com/", liveAvailability: true),
        .init(name: "CDG Energy", country: "SG", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC ~S$0.69/kWh, DC ~S$0.76/kWh typical", priceDate: "12 Dec 2026",
              website: "https://cdg-energy.com/for-drivers/", liveAvailability: true),
        .init(name: "Shell Recharge", country: "SG", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC ~S$0.69/kWh, DC ~S$0.86/kWh typical", priceDate: "12 Dec 2026",
              website: "https://www.shell.com.sg/motorists/shell-recharge-for-ev.html", liveAvailability: true),
        .init(name: "Tesla", country: "SG", connectors: "CCS2 DC Supercharger",
              typicalPrice: "Time-of-use, site-specific (see Tesla app)", priceDate: "Dec 2026",
              website: "https://www.tesla.com/en_sg/supercharger", liveAvailability: true),
        .init(name: "EVOne", country: "SG", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC ~S$0.66/kWh, DC ~S$0.57/kWh typical", priceDate: "12 Dec 2026",
              website: nil, liveAvailability: true),
        .init(name: "Keppel Volt", country: "SG", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC ~S$0.66/kWh, DC ~S$0.70/kWh typical", priceDate: "12 Dec 2026",
              website: "https://www.keppelvolt.com/volt-charging-network/", liveAvailability: true),
        // ChargEco integrated into SP Mobility 1 Dec 2026; BlueSG charging closed 30 Sep 2025 — excluded.
        // Malaysia — no public live feed; availability unknown, check operator app.
        .init(name: "JomCharge", country: "MY", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC ~RM1.00-1.10/kWh, DC ~RM1.40/kWh typical", priceDate: "Nov 2026",
              website: "https://jomcharge.com/", liveAvailability: false),
        .init(name: "Gentari", country: "MY", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC ~RM1.00-1.15/kWh, DC ~RM1.60-1.80/kWh typical", priceDate: "Nov 2026",
              website: "https://www.gentari.com/", liveAvailability: false),
        .init(name: "chargEV", country: "MY", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC ~RM1.00/kWh, DC ~RM1.30-1.60/kWh typical", priceDate: "Nov 2026",
              website: "https://chargev.my/", liveAvailability: false),
        .init(name: "Shell Recharge MY", country: "MY", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "Price in app, site-specific (unverified reports)", priceDate: "Nov 2026",
              website: nil, liveAvailability: false),
        .init(name: "Tesla MY", country: "MY", connectors: "CCS2 DC Supercharger",
              typicalPrice: "Site/time-of-use, see Tesla app; most sites Tesla-only", priceDate: "Nov 2026",
              website: "https://www.tesla.com/en_my/supercharger", liveAvailability: false),
        .init(name: "DC Handal", country: "MY", connectors: "CCS2 DC",
              typicalPrice: "RM0.90-1.50/kWh by site (official range)", priceDate: "30 Nov 2026",
              website: "https://www.dchandal.com/", liveAvailability: false),
        .init(name: "TNB Electron", country: "MY", connectors: "CCS2 DC, some CHAdeMO",
              typicalPrice: "DC ~RM1.35-1.80/kWh typical, unverified", priceDate: "Nov 2026",
              website: "https://www.tnbx.com.my/", liveAvailability: false),
        .init(name: "ChargeSini", country: "MY", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "AC RM0.99/kWh, DC RM1.19-1.38/kWh advertised", priceDate: "30 Nov 2026",
              website: "https://www.chargesini.com/", liveAvailability: false),
        .init(name: "Charge+ MY", country: "MY", connectors: "Type 2 AC, CCS2 DC",
              typicalPrice: "Price in app, site-specific", priceDate: "Nov 2026",
              website: "https://www.chargeplus.com/", liveAvailability: false),
    ]
    public static func match(operatorName: String?, stationName: String) -> ChargingOperator? {
        let hay = ((operatorName ?? "") + " " + stationName).lowercased()
        return all.first { op in
            let key = op.name.lowercased()
                .replacingOccurrences(of: " my", with: "")
                .replacingOccurrences(of: "keppel ", with: "")
            return hay.contains(key) || (key.contains("cdg") && hay.contains("comfortdelgro"))
                || (key.contains("sp mobility") && hay.contains("sp group"))
                || (key.contains("chargeco") && hay.contains("sp"))
        }
    }
}
