import Foundation

/// Ranking for parking at the trip destination (within 1 km by default).
///
/// - Cheapest: lowest known hourly rate, then nearest. Facilities with
///   unknown rates (malls, Apple Maps places) never win "cheapest" — a
///   known rate always ranks ahead of an unknown one.
/// - Most convenient: lowest convenience score, a metres-equivalent of
///   walking distance plus an availability penalty:
///   lots unknown +150, full (0 lots) +600, nearly full (1-9) +200,
///   10+ lots free +0. So a full carpark 100 m away loses to one with
///   lots 400 m away, but a slightly farther carpark with unknown lots
///   does not beat a much nearer one.
public struct ParkingPicks {
    public let withinRadius: [ParkingFacility]
    public let cheapest: ParkingFacility?
    public let mostConvenient: ParkingFacility?
    /// Remaining options, best convenience first (excludes the two picks).
    public let others: [ParkingFacility]
}

public struct ParkingRecommendationEngine {
    public static func picks(_ facilities: [ParkingFacility],
                             destination: GeoCoordinate,
                             radiusMetres: Double = 1000) -> ParkingPicks {
        let within = facilities
            .filter { $0.coordinate.distance(to: destination) <= radiusMetres }
            .sorted { convenienceScore($0, destination: destination)
                    < convenienceScore($1, destination: destination) }
        let cheapest = within
            .filter { $0.hourlyRate != nil }
            .sorted {
                let a = $0.hourlyRate!.minorUnits, b = $1.hourlyRate!.minorUnits
                if a != b { return a < b }
                return $0.coordinate.distance(to: destination)
                     < $1.coordinate.distance(to: destination)
            }
            .first
        let convenient = within.first
        let pickIds = Set([cheapest?.id, convenient?.id].compactMap { $0 })
        return ParkingPicks(withinRadius: within,
                            cheapest: cheapest,
                            mostConvenient: convenient,
                            others: within.filter { !pickIds.contains($0.id) })
    }

    public static func convenienceScore(_ f: ParkingFacility,
                                        destination: GeoCoordinate) -> Double {
        let distance = f.coordinate.distance(to: destination)
        let penalty: Double
        switch f.availableBays {
        case .none: penalty = 150          // lots unknown (no live feed)
        case .some(0): penalty = 600       // full
        case .some(1...9): penalty = 200   // nearly full
        default: penalty = 0               // 10+ lots free
        }
        return distance + penalty
    }

    public static func recommend(_ facilities: [ParkingFacility], destination: GeoCoordinate, needsCharging: Bool) -> [ParkingFacility] {
        facilities
            .filter { !needsCharging || $0.hasCharging }
            .sorted { score($0, destination: destination) > score($1, destination: destination) }
    }
    private static func score(_ f: ParkingFacility, destination: GeoCoordinate) -> Double {
        let walk = max(0, 1 - Double(f.walkMinutes(to: destination)) / 20)
        let price = f.hourlyRate.map { max(0, 1 - Double($0.minorUnits) / 1000) } ?? 0.5
        let avail = f.availableBays.map { Double($0) / Double(max(1, f.totalBays ?? 1)) } ?? 0.5
        return 0.4 * walk + 0.3 * price + 0.2 * avail + 0.1 * (f.hasCharging ? 1 : 0)
    }
}
