import XCTest

/// Developer check for iteration 0 known issue 2: production dates follow the device locale.
/// Launched with en_US, the onboarding rows read month before day ("Saturday, January 12"),
/// unlike the en_GB form the unit tests pin ("Saturday 12 January").
final class OnboardingLocaleDevTests: XCTestCase {
    @MainActor
    func testOnboardingRowDatesFollowTheUSLocale() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLocale", "en_US", "-AppleLanguages", "(en)"]
        app.launch()

        let twoWeeks = app.buttons["onboarding.length.2"]
        XCTAssertTrue(twoWeeks.waitForExistence(timeout: 10))

        let usLongForm = try NSRegularExpression(pattern: "^2 weeks, last day [A-Z][a-z]+, [A-Z][a-z]+ [0-9]{1,2}$")
        let label = twoWeeks.label
        let range = NSRange(label.startIndex..., in: label)
        XCTAssertNotNil(usLongForm.firstMatch(in: label, range: range), "label: \(label)")
    }
}
