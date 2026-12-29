import Foundation
import XCTest

/// S-01 to S-02 happy path (PATTERNS 10 "start sprint"). Launched with "-ui-testing" so the app uses an
/// in-memory store and always starts at onboarding. Copy from SP UX 2 and 3, APP-FLOW 2.
final class OnboardingUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        return app
    }

    @MainActor
    private func element(in app: XCUIApplication, labelBeginningWith prefix: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    @MainActor
    func test_SP_AC1_AC2_AC46_acceptDefault_landsOnEmptyMySprint() throws {
        // Given a first launch (empty in-memory store);
        // Then onboarding shows with four length rows and 2 weeks selected.
        let app = launchApp()
        let twoWeeks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "2 weeks")).firstMatch
        XCTAssertTrue(twoWeeks.waitForExistence(timeout: 10), "onboarding did not show the 2 weeks row")
        XCTAssertTrue(app.staticTexts["How long are your sprints?"].exists)
        for prefix in ["1 week", "3 weeks", "4 weeks"] {
            XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch.exists, prefix)
        }
        XCTAssertTrue(twoWeeks.isSelected, "2 weeks must be preselected")
        XCTAssertFalse(app.tabBars.firstMatch.exists, "onboarding has no tab bar (cannot be skipped)")

        // When the user taps "Start my first sprint" (one tap);
        let start = app.buttons["Start my first sprint"]
        XCTAssertTrue(start.exists)
        start.tap()

        // Then My Sprint shows directly: header "Day 1 of 14, last day …" and the empty state.
        XCTAssertTrue(app.navigationBars["My Sprint"].waitForExistence(timeout: 10), "My Sprint did not appear")
        XCTAssertTrue(element(in: app, labelBeginningWith: "Day 1 of 14, last day").waitForExistence(timeout: 5),
                      "header Day 1 of 14 missing")
        let emptyTitle = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Nothing in this sprint yet")).firstMatch
        XCTAssertTrue(emptyTitle.waitForExistence(timeout: 5), "empty state missing")
        XCTAssertFalse(app.buttons["Start my first sprint"].exists, "onboarding must be gone")
    }
}
