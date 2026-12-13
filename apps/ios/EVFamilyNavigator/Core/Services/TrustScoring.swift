import Foundation
/// Trust scoring for community reports. New users start at 50. Confirmations raise
/// it, rejections / expired-unconfirmed reports lower it. Reports below 30 are
/// hidden; 70+ can trigger a reroute proposal. Scores decay 5/day without activity.
public struct TrustScoring {
    public static func score(for reporterReputation: Int, confirmations: Int, reports: Int, ageMinutes: Int) -> Int {
        var score = reporterReputation
        score += min(20, confirmations * 5)
        score -= max(0, reports - confirmations) * 3
        score -= ageMinutes / 30
        return min(100, max(0, score))
    }
    public static func isTrustworthy(_ score: Int) -> Bool { score >= 50 }
    public static func canTriggerReroute(_ score: Int) -> Bool { score >= 70 }
}
public struct ReportLifecycle {
    public static func expiresAt(for kind: TrafficAlertKind, from: Date = Date()) -> Date {
        let minutes: Int
        switch kind { case .accident: minutes = 60; case .congestion: minutes = 30; case .hazard: minutes = 45; case .police, .speedCamera: minutes = 30; case .construction, .roadblock, .closure: minutes = 240; case .flood: minutes = 120; case .breakdown: minutes = 90 }
        return from.addingTimeInterval(TimeInterval(minutes * 60))
    }
    public static func shouldExpire(_ alert: TrafficAlert) -> Bool { Date() > alert.expiresAt || alert.trustScore < 20 }
}
