import CarPlay
/// Charging template: a short list (max 8) of nearest compatible chargers with
/// confidence score and kW. Tapping one starts navigation to it. While driving,
/// only "nearest charger" is offered, via Siri or one tap.
final class CarPlayChargingTemplate {
    static func listTemplate(stations: [ChargingStation], onSelect: @escaping (ChargingStation) -> Void) -> CPListTemplate {
        let items = stations.prefix(8).map { s -> CPListItem in
            let item = CPListItem(text: s.name, detailText: "\(Int(s.maxKw)) kW • confidence \(Int(s.confidenceScore * 100))% • \(s.availableCount) free")
            item.handler = { _, completion in onSelect(s); completion() }
            return item
        }
        return CPListTemplate(title: "Charging", sections: [CPListSection(items: Array(items))])
    }
}
