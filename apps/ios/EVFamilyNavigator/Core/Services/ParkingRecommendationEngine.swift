import Foundation
public struct ParkingRecommendationEngine {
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
