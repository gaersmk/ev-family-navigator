import XCTest
final class TripPlannerUITests: XCTestCase {
    func testPlanTripFlow() {
                let app = XCUIApplication()
        app.launchArguments = ["-uiTestSignedIn"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Plan"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Plan"].tap()
        XCTAssertTrue(app.textFields["To"].waitForExistence(timeout: 5))
    }
}
