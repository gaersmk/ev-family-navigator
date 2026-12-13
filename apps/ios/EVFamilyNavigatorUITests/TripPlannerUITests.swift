import XCTest
final class TripPlannerUITests: XCTestCase {
    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestSignedIn"]
        addUIInterruptionMonitor(withDescription: "Location permission") { alert in
            let allow = alert.buttons["Allow While Using App"]
            if allow.exists { allow.tap(); return true }
            return false
        }
        app.launch()
        app.tap() // trigger interruption monitor if the prompt is showing
        return app
    }

    private func scrollToHittable(_ app: XCUIApplication, _ element: XCUIElement) {
        for _ in 0..<6 where !element.isHittable { app.swipeUp() }
    }

    func testPlanTripAndStartNavigation() {
        let app = launchApp()
        XCTAssertTrue(app.tabBars.buttons["Plan"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Plan"].tap()
        let to = app.textFields["To"]
        XCTAssertTrue(to.waitForExistence(timeout: 5))
        to.tap()
        to.typeText("Kuala Lumpur")
        let plan = app.buttons["Plan trip"].firstMatch
        XCTAssertTrue(plan.waitForExistence(timeout: 5))
        scrollToHittable(app, plan)
        plan.tap()
        // Planning tries the backend first (8s timeout), then plans locally.
        let start = app.buttons["Start navigation"]
        XCTAssertTrue(start.waitForExistence(timeout: 60), "Trip plan did not appear")
        start.tap()
        // Lands on Navigate with the active-trip card.
        XCTAssertTrue(app.buttons["Steps"].waitForExistence(timeout: 10), "Navigation card did not appear")
        XCTAssertTrue(app.buttons["End"].exists)
        app.buttons["Start live navigation"].tap()
        XCTAssertTrue(app.buttons["End navigation"].waitForExistence(timeout: 10), "Live navigation did not start")
        app.buttons["Steps"].tap()
        XCTAssertTrue(app.navigationBars["Route"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
    }

    func testSearchAndNavigate() {
        let app = launchApp()
        XCTAssertTrue(app.tabBars.buttons["Navigate"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Navigate"].tap()
        let search = app.textFields["Where to?"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Jurong East")
        // Prefer a matching suggestion; otherwise tap the app Go button
        // (not the keyboard return key, which also reads "Go").
        let suggestion = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Jurong East")).firstMatch
        if suggestion.waitForExistence(timeout: 5), suggestion.isHittable {
            suggestion.tap()
        } else {
            let go = app.buttons["whereToGo"]
            XCTAssertTrue(go.waitForExistence(timeout: 5))
            go.tap()
        }
        let steps = app.buttons["Steps"]
        XCTAssertTrue(steps.waitForExistence(timeout: 60), "Search navigation did not produce a trip")
        scrollToHittable(app, steps)
        XCTAssertTrue(steps.isHittable, "Steps not tappable")
    }

    func testChargeSavedAndHome() {
        let app = launchApp()
        XCTAssertTrue(app.tabBars.buttons["Charge"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Charge"].tap()
        XCTAssertTrue(app.buttons["Fastest"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Parking"].tap()
        XCTAssertTrue(app.navigationBars["Parking"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Home"].tap()
        XCTAssertTrue(app.buttons["Saved places"].waitForExistence(timeout: 10))
        app.buttons["Saved places"].tap()
        XCTAssertTrue(app.staticTexts["Kuala Lumpur"].waitForExistence(timeout: 10))
    }
}
