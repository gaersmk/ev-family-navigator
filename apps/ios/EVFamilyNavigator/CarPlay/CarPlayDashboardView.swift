import SwiftUI
/// CarPlay dashboard is rendered by CarPlay templates (see CarPlaySceneDelegate),
/// not SwiftUI. This file documents the template mapping and holds the shared
/// view-model the coordinator uses, so phone and CarPlay stay in sync.
@MainActor
final class CarPlayDashboardViewModel: ObservableObject {
    @Published var nextCharger: ChargingStation?
    @Published var arrivalSoc: Soc?
    @Published var etaMinutes: Int?
    @Published var familyComfort: Double?
    func update(trip: Trip?, charger: ChargingStation?) {
        nextCharger = charger
        arrivalSoc = trip?.arrivalSoc
        etaMinutes = trip?.totalMinutes
    }
}
