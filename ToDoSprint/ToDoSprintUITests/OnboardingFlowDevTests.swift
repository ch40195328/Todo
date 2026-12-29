import XCTest

/// Developer smoke check of the iteration 0 flow (not the test-engineer's AC suite).
final class OnboardingFlowDevTests: XCTestCase {
    @MainActor
    func testStartFirstSprintShowsMySprintEmptyState() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()

        XCTAssertTrue(app.staticTexts["How long are your sprints?"].waitForExistence(timeout: 10))
        let twoWeeks = app.buttons["onboarding.length.2"]
        XCTAssertTrue(twoWeeks.exists)
        XCTAssertTrue(twoWeeks.isSelected)

        app.buttons["onboarding.length.1"].tap()
        XCTAssertTrue(app.buttons["onboarding.length.1"].isSelected)
        app.buttons["onboarding.start"].tap()

        let header = app.staticTexts["mySprint.header"]
        XCTAssertTrue(header.waitForExistence(timeout: 10))
        XCTAssertTrue(header.label.hasPrefix("Day 1 of 7, last day "))
        XCTAssertTrue(app.staticTexts["Nothing in this sprint yet"].exists)
        XCTAssertTrue(app.navigationBars["My Sprint"].exists)
    }
}
