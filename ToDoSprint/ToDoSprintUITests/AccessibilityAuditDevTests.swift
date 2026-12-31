import XCTest

/// Developer diagnostics (not the AC suite): prints every accessibility audit issue with its element,
/// and the onboarding footer height per text size (it scales from about 46pt to 267pt, so the
/// "Dynamic Type partially unsupported" issue reported on that List section footer is not a real clipping).
final class AccessibilityAuditDevTests: XCTestCase {
    private let footer = "Today is day 1 of your first sprint. You can change the length later in Sprint settings."

    @MainActor
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"] + extra
        app.launch()
        XCTAssertTrue(app.staticTexts["How long are your sprints?"].waitForExistence(timeout: 10))
        return app
    }

    @MainActor
    private func printIssues(_ app: XCUIApplication, screen: String) throws {
        var issues: [String] = []
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .dynamicType]) { issue in
            let element = issue.element.map { "\($0.debugDescription)" } ?? "nil"
            issues.append("AUDIT ISSUE \(screen): \(issue.compactDescription) | \(issue.detailedDescription) | \(element)")
            return true
        }
        issues.forEach { print($0) }
        print("AUDIT ISSUE COUNT \(screen): \(issues.count)")
    }

    @MainActor
    func test_printOnboardingAndMySprintAuditIssues() throws {
        let app = launch()
        try printIssues(app, screen: "onboarding")
        app.buttons["onboarding.start"].tap()
        XCTAssertTrue(app.navigationBars["My Sprint"].waitForExistence(timeout: 10))
        try printIssues(app, screen: "mySprint")
    }

    @MainActor
    func test_printFooterHeightPerTextSize() throws {
        var heights: [CGFloat] = []
        for size in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryXXXL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            let app = launch(["-UIPreferredContentSizeCategoryName", size])
            let text = app.staticTexts[footer]
            for _ in 0..<6 where !text.isHittable { app.swipeUp() }
            print("FOOTER FRAME \(size): \(text.frame)")
            heights.append(text.frame.height)
            app.terminate()
        }
        XCTAssertEqual(heights.count, 3)
        XCTAssertTrue(heights[0] < heights[1] && heights[1] < heights[2], "the footer does not grow with the text size")
    }
}
