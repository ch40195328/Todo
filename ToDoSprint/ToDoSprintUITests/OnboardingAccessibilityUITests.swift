import Foundation
import UIKit
import XCTest

/// S-01 and S-02 accessibility (DESIGN rule 6 "checked in tests"; APP-FLOW S-01 accessibility; SP UX 2 and 3.2).
/// Launched with "-ui-testing" (in-memory store, always onboarding first). Copy from APP-FLOW 2.1 and SP UX 2.
final class OnboardingAccessibilityUITests: XCTestCase {

    private let rowPrefixes = ["1 week", "2 weeks", "3 weeks", "4 weeks"]
    private let startTitle = "Start my first sprint"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchApp(contentSize: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        if let contentSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize]
        }
        app.launch()
        return app
    }

    @MainActor
    private func row(_ prefix: String, in app: XCUIApplication) -> XCUIElement {
        // "1 week" must not match "1 weeks"; every label continues with ", last day …".
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(prefix),")).firstMatch
    }

    /// Drags the onboarding content up by about a third of the screen.
    @MainActor
    private func scrollUp(_ app: XCUIApplication) {
        let window = app.windows.firstMatch
        let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        let to = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.40))
        from.press(forDuration: 0.05, thenDragTo: to)
    }

    // MARK: Accessibility text size (flow review Blocking 2)

    @MainActor
    func test_SP_AC1_accessibilityXXXL_rowsAtLeast44pt_startButtonAfterLastRow_reachable() throws {
        // Given the largest accessibility text size (AX XXXL);
        // When onboarding opens and the user scrolls down;
        // Then every length row is at least 44pt tall, "Start my first sprint" comes after the last row
        // (it moved into the scroll content, below "4 weeks"), is at least 44pt tall and can be reached and tapped.
        let app = launchApp(contentSize: "UICTContentSizeCategoryAccessibilityXXXL")
        XCTAssertTrue(app.staticTexts["How long are your sprints?"].waitForExistence(timeout: 10), "onboarding did not show")

        let start = app.buttons[startTitle]
        var seenRows: Set<String> = []
        var lastRowMaxY: CGFloat?
        var lastRowScrolledAway = false
        var compared = false

        for _ in 0..<20 {
            for prefix in rowPrefixes where !seenRows.contains(prefix) {
                let element = row(prefix, in: app)
                if element.exists && !element.frame.isEmpty {
                    XCTAssertGreaterThanOrEqual(element.frame.height, 44, "\(prefix) row is shorter than 44pt")
                    seenRows.insert(prefix)
                }
            }
            let lastRow = row("4 weeks", in: app)
            if lastRow.exists { lastRowMaxY = lastRow.frame.maxY } else if seenRows.contains("4 weeks") { lastRowScrolledAway = true }

            if start.exists && start.isHittable {
                XCTAssertTrue(seenRows.contains("4 weeks"),
                              "the start button was reachable before the last row was ever shown")
                if lastRow.exists, let maxY = lastRowMaxY {
                    XCTAssertGreaterThanOrEqual(start.frame.minY, maxY, "the start button is not below the 4 weeks row")
                    compared = true
                } else {
                    // The last row scrolled off the top before the button appeared: the button is below it.
                    XCTAssertTrue(lastRowScrolledAway, "could not place the start button relative to the 4 weeks row")
                    compared = true
                }
                break
            }
            scrollUp(app)
        }

        XCTAssertEqual(seenRows, Set(rowPrefixes), "not every length row was found")
        XCTAssertTrue(start.exists && start.isHittable, "\"\(startTitle)\" is not reachable by scrolling")
        XCTAssertTrue(compared, "the button position was never checked")
        XCTAssertGreaterThanOrEqual(start.frame.height, 44, "the start button is shorter than 44pt")

        // When the user taps it; Then My Sprint shows (the button works at this size).
        start.tap()
        XCTAssertTrue(app.navigationBars["My Sprint"].waitForExistence(timeout: 10), "My Sprint did not appear")
    }

    @MainActor
    func test_SP_AC1_accessibilityXXXL_startButtonNotPinnedBelowList_beforeScrolling() throws {
        // Given AX XXXL; When onboarding opens (not scrolled);
        // Then the start button is not pinned in a bottom inset over the content: if it is on screen at all,
        // every length row on screen ends above it (the button follows the rows in the scroll content).
        let app = launchApp(contentSize: "UICTContentSizeCategoryAccessibilityXXXL")
        XCTAssertTrue(app.staticTexts["How long are your sprints?"].waitForExistence(timeout: 10), "onboarding did not show")
        let start = app.buttons[startTitle]
        guard start.exists, start.isHittable else { return }

        for prefix in rowPrefixes {
            let element = row(prefix, in: app)
            XCTAssertTrue(element.exists, "\(prefix) row missing while the start button is already on screen")
            if element.exists {
                XCTAssertLessThanOrEqual(element.frame.maxY, start.frame.minY, "\(prefix) row is not above the start button")
            }
        }
    }

    @MainActor
    func test_SP_AC1_standardSize_rowsAndStartButtonAtLeast44pt() throws {
        // Given the default text size; When onboarding opens;
        // Then the four rows and "Start my first sprint" are each at least 44pt tall.
        let app = launchApp()
        XCTAssertTrue(row("2 weeks", in: app).waitForExistence(timeout: 10), "onboarding did not show")

        for prefix in rowPrefixes {
            let element = row(prefix, in: app)
            XCTAssertTrue(element.exists, prefix)
            XCTAssertGreaterThanOrEqual(element.frame.height, 44, "\(prefix) row is shorter than 44pt")
        }
        let start = app.buttons[startTitle]
        XCTAssertTrue(start.isHittable)
        XCTAssertGreaterThanOrEqual(start.frame.height, 44, "the start button is shorter than 44pt")
    }

    // MARK: Accessibility audit (optional per the flow review)

    @MainActor
    func test_SP_AC1_AC46_accessibilityAudit_onboardingAndMySprint() throws {
        // Given onboarding; When the system accessibility audit runs (hit regions, descriptions, Dynamic Type);
        // Then no issue is found; the same on My Sprint after "Start my first sprint".
        let app = launchApp()
        XCTAssertTrue(row("2 weeks", in: app).waitForExistence(timeout: 10), "onboarding did not show")
        let types: XCUIAccessibilityAuditType = [.hitRegion, .sufficientElementDescription, .dynamicType]
        try app.performAccessibilityAudit(for: types)

        app.buttons[startTitle].tap()
        XCTAssertTrue(app.navigationBars["My Sprint"].waitForExistence(timeout: 10), "My Sprint did not appear")
        try app.performAccessibilityAudit(for: types)
    }

    // MARK: Cannot be skipped (AC-1, flow review Should fix 3)

    @MainActor
    func test_SP_AC1_onboarding_cannotBeSkipped_noSkipCloseCancel_noNavigationBar_noTabBar() throws {
        // Given a first launch; When onboarding shows;
        // Then there is no Skip, Close or Cancel button, no navigation bar and no tab bar (full screen, APP-FLOW 2.1).
        let app = launchApp()
        XCTAssertTrue(row("2 weeks", in: app).waitForExistence(timeout: 10), "onboarding did not show")

        for title in ["Skip", "Close", "Cancel", "Not now", "Later"] {
            let match = app.buttons.matching(NSPredicate(format: "label ==[c] %@ OR identifier ==[c] %@", title, title))
            XCTAssertEqual(match.count, 0, "onboarding must not offer a \"\(title)\" button")
        }
        XCTAssertEqual(app.navigationBars.count, 0, "onboarding has no navigation bar")
        XCTAssertFalse(app.tabBars.firstMatch.exists, "onboarding has no tab bar")
    }

    @MainActor
    func test_SP_AC1_onboarding_swipeDownAndEdgeSwipe_doNotLeave() throws {
        // Given onboarding shows; When the user swipes down and swipes in from the leading edge (Back);
        // Then onboarding is still shown and My Sprint did not appear (SP UX 2: no swipe or Back leaves it).
        let app = launchApp()
        XCTAssertTrue(row("2 weeks", in: app).waitForExistence(timeout: 10), "onboarding did not show")

        app.swipeDown()
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))

        XCTAssertTrue(app.buttons[startTitle].waitForExistence(timeout: 2), "onboarding was left by a gesture")
        XCTAssertFalse(app.navigationBars["My Sprint"].exists)
        XCTAssertFalse(app.tabBars.firstMatch.exists)
    }

    // MARK: S-02 header is list content (DS-1, flow review Should fix 2)

    @MainActor
    private func startDefaultSprint() -> XCUIApplication {
        let app = launchApp()
        let start = app.buttons[startTitle]
        XCTAssertTrue(start.waitForExistence(timeout: 10), "onboarding did not show")
        start.tap()
        XCTAssertTrue(app.navigationBars["My Sprint"].waitForExistence(timeout: 10), "My Sprint did not appear")
        return app
    }

    @MainActor
    private func headerPredicate() -> NSPredicate {
        NSPredicate(format: "label BEGINSWITH %@", "Day 1 of 14, last day")
    }

    @MainActor
    func test_SP_AC5_header_isInsideTheList_notInTheNavigationBar() throws {
        // Given onboarding finished with 2 weeks; When My Sprint shows;
        // Then the header "Day 1 of 14, last day …" is inside the list (a collection view or table),
        // it is not inside the "My Sprint" navigation bar, and it sits below that bar (not a navigation subtitle).
        let app = startDefaultSprint()
        let navigationBar = app.navigationBars["My Sprint"]

        let inCollection = app.collectionViews.firstMatch.descendants(matching: .any).matching(headerPredicate()).firstMatch
        let inTable = app.tables.firstMatch.descendants(matching: .any).matching(headerPredicate()).firstMatch
        let header = inCollection.waitForExistence(timeout: 5) ? inCollection : inTable
        XCTAssertTrue(header.exists, "the header is not inside the list")

        let inNavigationBar = navigationBar.descendants(matching: .any).matching(headerPredicate()).firstMatch
        XCTAssertFalse(inNavigationBar.exists, "the header must not be in the navigation bar")
        XCTAssertGreaterThanOrEqual(header.frame.minY, navigationBar.frame.maxY - 1, "the header is not below the navigation bar")
    }

    @MainActor
    func test_SP_AC5_header_hasHeaderTrait() throws {
        // Given My Sprint after onboarding; Then the header element carries the header trait (SP UX 3.2).
        // XCUITest has no public trait API; the element snapshot's traits are read when available.
        let app = startDefaultSprint()
        let header = app.descendants(matching: .any).matching(headerPredicate()).firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: 5), "header missing")

        let snapshot = try header.snapshot()
        guard let object = snapshot as? NSObject, object.responds(to: NSSelectorFromString("traits")),
              let traits = object.value(forKey: "traits") as? UInt64 else {
            throw XCTSkip("element traits are not readable on this Xcode version")
        }
        XCTAssertNotEqual(traits & UIAccessibilityTraits.header.rawValue, 0, "the header lacks the header trait")
    }
}
