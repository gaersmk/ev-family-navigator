import Foundation
/// Family Comfort Score (0-1): time since last stop, driver fatigue, meal timing,
/// weather, and distance remaining. <0.5 triggers a proactive stop suggestion.
/// Driver fatigue: +0.1 per 30 min of continuous driving, capped at 1.
public struct FamilyComfortEngine {
    public static func driverFatigue(continuousDrivingMinutes: Int) -> Double {
        min(1, Double(continuousDrivingMinutes) / 30 * 0.1)
    }
    public static func score(timeSinceLastStopMinutes: Int, continuousDrivingMinutes: Int, hourOfDay: Int, isRaining: Bool, distanceRemainingKm: Double, youngestAge: Int?) -> FamilyComfortScore {
        let stopFactor = max(0, 1 - Double(timeSinceLastStopMinutes) / 120)
        let fatigue = 1 - driverFatigue(continuousDrivingMinutes: continuousDrivingMinutes)
        let meal: Double = (hourOfDay == 12 || hourOfDay == 13 || hourOfDay == 18 || hourOfDay == 19) && timeSinceLastStopMinutes > 60 ? 0.3 : 0.9
        let weather: Double = isRaining ? 0.6 : 1.0
        let distance: Double = distanceRemainingKm > 200 ? 0.6 : 0.9
        let overall = (stopFactor * 0.3 + fatigue * 0.3 + meal * 0.15 + weather * 0.1 + distance * 0.15)
        let recommendation: String? = overall < 0.5 ? "Time for a break — playground and nursing room within 10 minutes." : overall < 0.7 ? "Consider a short stop in the next 30 minutes." : nil
        return FamilyComfortScore(overall: overall, timeSinceLastStopMinutes: timeSinceLastStopMinutes, driverFatigue: driverFatigue(continuousDrivingMinutes: continuousDrivingMinutes), mealTiming: meal, weather: weather, distanceRemainingKm: distanceRemainingKm, recommendation: recommendation)
    }
    public static func scoreStop(_ stop: FamilyStop, childAges: [Int], maxDetourMinutes: Int = 15) -> Double {
        var score = stop.score
        if let detour = stop.detourMinutes, detour > maxDetourMinutes { score -= 0.3 }
        if childAges.contains(where: { $0 < 3 }) && stop.hasBabyChanging { score += 0.2 }
        if childAges.contains(where: { $0 < 3 }) && stop.hasNursingRoom { score += 0.2 }
        if childAges.contains(where: { $0 >= 3 && $0 <= 12 }) && stop.hasPlayground { score += 0.2 }
        return min(1, max(0, score))
    }
}
