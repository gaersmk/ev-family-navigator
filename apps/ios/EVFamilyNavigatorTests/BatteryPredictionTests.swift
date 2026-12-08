import XCTest
@testable import EVFamilyNavigator
final class BatteryPredictionTests: XCTestCase {
    func testArrivalSocDropsWithDistance() {
        let v = Vehicle(userId: UUID(), make: "Test", model: "EV", batteryKwh: 60, efficiencyWhPerKm: 160, connectorTypes: [.ccs], maxChargeKw: 120)
        let arrival = BatteryPredictionEngine.arrivalSoc(startSoc: Soc(80), distanceKm: 100, whPerKm: 160, vehicle: v)
        XCTAssertTrue((50...55).contains(arrival.percent))
    }
    func testChargeMinutesTapersAbove80() {
        let fast = BatteryPredictionEngine.chargeMinutes(from: Soc(10), to: Soc(50), maxKw: 120, batteryKwh: 57)
        let slow = BatteryPredictionEngine.chargeMinutes(from: Soc(80), to: Soc(95), maxKw: 120, batteryKwh: 57)
        XCTAssertTrue(slow > fast / 2)
    }
    func testFamilyComfortLowWhenDrivingTooLong() {
        let score = FamilyComfortEngine.score(timeSinceLastStopMinutes: 150, continuousDrivingMinutes: 180, hourOfDay: 12, isRaining: false, distanceRemainingKm: 250, youngestAge: 4)
        XCTAssertLessThan(score.overall, 0.7)
        XCTAssertNotNil(score.recommendation)
    }
}
