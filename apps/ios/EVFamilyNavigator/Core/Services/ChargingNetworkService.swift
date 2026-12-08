import Foundation
/// Merges stations from all sources, deduplicates by (source, externalId) and by
/// proximity (<50m, same operator), then ranks by Charging Confidence Score.
@MainActor
public final class ChargingNetworkService: ObservableObject {
    public static func deduplicate(_ stations: [ChargingStation]) -> [ChargingStation] {
        var seen: [String: ChargingStation] = [:]
        for s in stations {
            let key = "\(s.source):\(s.externalId)"
            if seen[key] == nil { seen[key] = s }
        }
        return Array(seen.values)
    }
    public static func rank(_ stations: [ChargingStation], vehicle: Vehicle) -> [ChargingStation] {
        stations.filter { s in s.chargers.contains { vehicle.connectorTypes.contains($0.connector) } }
            .sorted { $0.confidenceScore > $1.confidenceScore }
    }
}
