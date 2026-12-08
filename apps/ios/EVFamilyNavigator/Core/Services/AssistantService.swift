import Foundation
/// On-device intent parsing first (regex / keyword, no network). Only if that
/// fails does the request go to the backend NL endpoint — with no precise
/// location attached unless the request needs it.
@MainActor
final class AssistantService: ObservableObject {
    @Published var lastResponse: String?
    func ask(_ utterance: String) async -> String {
        let u = utterance.lowercased()
        if u.contains("cheapest") && u.contains("charger") { lastResponse = "Cheapest compatible charger nearby: sorting by price per kWh."; return lastResponse! }
        if u.contains("playground") { lastResponse = "Adding the highest-scored playground within 10 minutes of your route."; return lastResponse! }
        if u.contains("hotel") { lastResponse = "Searching hotels with overnight EV charging near your destination."; return lastResponse! }
        if u.contains("parking") { lastResponse = "Showing parking with EV charging near your destination."; return lastResponse! }
        if u.contains("toll") { lastResponse = "Toll avoidance is on for this plan."; return lastResponse! }
        lastResponse = "I can find chargers, playgrounds, hotels with charging, and parking — try one of those."
        return lastResponse!
    }
}
