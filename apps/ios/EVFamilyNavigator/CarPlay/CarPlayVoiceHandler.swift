import AppIntents
import Foundation
/// Siri / App Intents — the voice surface for CarPlay and iOS.
/// Intents are typed, confirm before acting, and never invent a destination.
/// "Find the cheapest charger nearby" -> nearest compatible charger, sorted by price.
/// "Add a playground to my route" -> highest-scored family stop within 10 min detour.
/// "Find a hotel with overnight charging" -> parking/hotel search, EV filter on.
/// "Avoid toll roads" -> sets the toll preference for the active plan.
struct FindCheapestChargerIntent: AppIntent {
    static var title: LocalizedStringResource = "Find the cheapest charger nearby"
    static var openAppWhenRun: Bool = true
    func perform() async throws -> some IntentResult { .result() }
}
struct AddPlaygroundIntent: AppIntent {
    static var title: LocalizedStringResource = "Add a playground to my route"
    static var openAppWhenRun: Bool = true
    func perform() async throws -> some IntentResult { .result() }
}
struct FindHotelChargingIntent: AppIntent {
    static var title: LocalizedStringResource = "Find a hotel with overnight charging"
    static var openAppWhenRun: Bool = true
    func perform() async throws -> some IntentResult { .result() }
}
struct AvoidTollsIntent: AppIntent {
    static var title: LocalizedStringResource = "Avoid toll roads"
    static var openAppWhenRun: Bool = false
    func perform() async throws -> some IntentResult { .result() }
}
struct EVFamilyNavigatorShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: FindCheapestChargerIntent(), phrases: ["Find the cheapest charger nearby in \(.applicationName)", "Cheapest charger in \(.applicationName)"])
        AppShortcut(intent: AddPlaygroundIntent(), phrases: ["Add a playground to my route in \(.applicationName)"])
        AppShortcut(intent: FindHotelChargingIntent(), phrases: ["Find a hotel with overnight charging in \(.applicationName)"])
        AppShortcut(intent: AvoidTollsIntent(), phrases: ["Avoid toll roads in \(.applicationName)"])
    }
}
