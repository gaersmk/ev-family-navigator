import CarPlay
/// Parking template: nearest parking with EV bays first, price, and walk time.
/// Reservation is NOT offered while driving — only before departure / when parked.
final class CarPlayParkingTemplate {
    static func listTemplate(facilities: [ParkingFacility], destination: GeoCoordinate) -> CPListTemplate {
        let items = facilities.sorted { $0.hasCharging && !$1.hasCharging }.prefix(8).map { f -> CPListItem in
            CPListItem(text: f.name, detailText: "\(f.walkMinutes(to: destination)) min walk • \(f.hourlyRate.map { "$" + String(format: "%.2f", $0.major) + "/hr" } ?? "—")")        }
        return CPListTemplate(title: "Parking", sections: [CPListSection(items: Array(items))])
    }
}
