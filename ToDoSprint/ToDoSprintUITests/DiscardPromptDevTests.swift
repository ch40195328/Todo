import XCTest

/// Developer diagnostics for the O-7 discard prompt (not the AC suite): reaches it from Inbox and checks
/// that both "Discard" and "Keep Editing" are visible buttons, printing the hierarchy when they are not.
final class DiscardPromptDevTests: XCTestCase {

    @MainActor
    private func openNewTaskInInbox() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_GB"]
        app.launch()
        let start = app.buttons["Start my first sprint"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()
        let tab = app.tabBars.buttons["My Buckets"]
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
        let inbox = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", "Inbox", "Inbox,")).firstMatch
        XCTAssertTrue(inbox.waitForExistence(timeout: 5))
        inbox.tap()
        let newTask = app.buttons.matching(NSPredicate(format: "label == %@", "New task")).firstMatch
        XCTAssertTrue(newTask.waitForExistence(timeout: 5))
        newTask.tap()
        XCTAssertTrue(app.navigationBars["New task"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func test_discardPrompt_showsDiscardAndKeepEditing() throws {
        let app = openNewTaskInInbox()
        app.typeText("Draft idea")
        app.navigationBars["New task"].buttons["Cancel"].tap()
        let title = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Discard this task?")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        let keepEditing = app.buttons["Keep Editing"]
        let discard = app.buttons["Discard"]
        if !(keepEditing.exists && discard.exists) { print("PROMPT HIERARCHY:\n\(app.debugDescription)") }
        XCTAssertTrue(keepEditing.exists && keepEditing.isHittable, "Keep Editing is not a visible button")
        XCTAssertTrue(discard.exists && discard.isHittable, "Discard is not a visible button")
        let promptButtons = app.sheets["Discard this task?"].buttons.allElementsBoundByIndex.map(\.label)
        XCTAssertEqual(Set(promptButtons), ["Discard", "Keep Editing"], "the prompt offers other choices: \(promptButtons)")

        keepEditing.tap()
        XCTAssertTrue(app.navigationBars["New task"].waitForExistence(timeout: 5))
        XCTAssertFalse(title.exists, "the prompt is still shown after Keep Editing")
    }
}
