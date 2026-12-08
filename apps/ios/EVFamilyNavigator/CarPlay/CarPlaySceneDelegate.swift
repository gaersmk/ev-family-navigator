import CarPlay
import UIKit

/// CarPlay: voice-first, max 3 taps to start navigation, no typing while driving,
/// no lists > ~12 rows, no video, no web. All templates are CPTemplate subclasses.
/// Safety: charging/parking search is Siri or pre-trip only; while driving only
/// "nearest charger" / "add stop" via voice, with confirmation read aloud.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    var interfaceController: CPInterfaceController?
    var coordinator: CarPlayCoordinator?

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene, didConnect interfaceController: CPInterfaceController) {
        self.interfaceController = interfaceController
        self.coordinator = CarPlayCoordinator(interfaceController: interfaceController)
        coordinator?.start()
    }
    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene, didDisconnectInterfaceController interfaceController: CPInterfaceController) {
        coordinator = nil; self.interfaceController = nil
    }
    // Siri: INGetAvailableRestaurantOptionsIntent etc. are NOT used; navigation uses
    // INStartNavigationIntent / custom App Intents (Phase 10) routed via AppIntents.
}

final class CarPlayCoordinator {
    private let interfaceController: CPInterfaceController
    init(interfaceController: CPInterfaceController) { self.interfaceController = interfaceController }
    func start() {
        let home = CPListTemplate(title: "EV Family Navigator", sections: [
            CPListSection(items: [
                CPListItem(text: "Navigate home", detailText: "Jurong West • 82% battery"),
                CPListItem(text: "Nearest fast charger", detailText: "CCS • 120 kW • 0.8 km"),
                CPListItem(text: "Plan a trip", detailText: "Family comfort aware"),
            ])
        ])
        interfaceController.setRootTemplate(home, animated: true, completion: nil)
    }
}
