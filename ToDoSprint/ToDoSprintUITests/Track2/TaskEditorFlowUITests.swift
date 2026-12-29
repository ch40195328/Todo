import Foundation
import XCTest

/// Track 2 flow (PATTERNS 10 "add task with effort"): onboarding, My Buckets, Inbox's bucket detail (S-08),
/// the task editor (S-05) new and edit, the empty-title message and the discard prompt (O-7).
/// Launched with "-ui-testing" (in-memory store, always onboarding first). It also needs Track 1's tab shell
/// and My Buckets list, so it is written against the UX spec labels only: BT UX 2, 3, 4, 6, 9; APP-FLOW S-05, S-08, O-7.
/// No date is computed from a clock: the deadline picks the last available day the calendar offers.
final class TaskEditorFlowUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: Helpers

    @MainActor
    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_GB"]
        app.launch()
        return app
    }

    @MainActor
    private func any(_ app: XCUIApplication, _ format: String, _ arguments: Any...) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: format, argumentArray: arguments)).firstMatch
    }

    @MainActor
    private func finishOnboarding(_ app: XCUIApplication) {
        let start = app.buttons["Start my first sprint"]
        XCTAssertTrue(start.waitForExistence(timeout: 10), "onboarding did not show")
        start.tap()
        XCTAssertTrue(app.navigationBars["My Sprint"].waitForExistence(timeout: 10), "My Sprint did not appear")
    }

    @MainActor
    private func openMyBuckets(_ app: XCUIApplication) {
        var tab = app.tabBars.buttons["My Buckets"]
        if !tab.waitForExistence(timeout: 5) { tab = app.buttons["My Buckets"].firstMatch }
        XCTAssertTrue(tab.exists, "no My Buckets tab")
        tab.tap()
        XCTAssertTrue(app.navigationBars["My Buckets"].waitForExistence(timeout: 5), "My Buckets did not appear")
    }

    /// The S-05 title field: label "Title", placeholder "What needs doing?" (multi-line, so it may be a text view).
    @MainActor
    private func titleField(_ app: XCUIApplication) -> XCUIElement {
        let predicate = NSPredicate(format: "label == %@ OR placeholderValue == %@", "Title", "What needs doing?")
        let field = app.textFields.matching(predicate).firstMatch
        if field.waitForExistence(timeout: 2) { return field }
        return app.textViews.matching(predicate).firstMatch
    }

    @MainActor
    private func typeTitle(_ text: String, in app: XCUIApplication) {
        let field = titleField(app)
        XCTAssertTrue(field.waitForExistence(timeout: 5), "no title field")
        field.tap()
        field.typeText(text)
    }

    /// Taps the last enabled day the inline calendar offers (the end of the shown month, never before today).
    @MainActor
    private func pickLastAvailableDay(_ app: XCUIApplication) {
        let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September",
                      "October", "November", "December"]
        let monthPredicate = NSCompoundPredicate(orPredicateWithSubpredicates: months.map {
            NSPredicate(format: "label CONTAINS %@", $0)
        })
        let digit = NSPredicate(format: "label MATCHES %@", ".*[0-9].*")
        let dayPredicate = NSCompoundPredicate(andPredicateWithSubpredicates: [monthPredicate, digit])
        var days = app.collectionViews.cells.matching(dayPredicate).allElementsBoundByIndex
        if days.isEmpty { days = app.collectionViews.buttons.matching(dayPredicate).allElementsBoundByIndex }
        let available = days.filter { $0.isEnabled && $0.isHittable }
        guard let last = available.last else {
            XCTFail("the calendar shows no available day")
            return
        }
        last.tap()
    }

    // MARK: Flow

    @MainActor
    func test_BT_AC6_AC8_AC9_AC7_AC18_AC26_createAndEditTaskInInbox_emptyTitle_discardPrompt() throws {
        // Given a first launch; When onboarding is finished with "Start my first sprint" and My Buckets is opened;
        let app = launchApp()
        finishOnboarding(app)
        openMyBuckets(app)

        // When the Inbox row is tapped; Then S-08 "Inbox" shows its empty state (AC-17, AC-18).
        let inboxRow = any(app, "label == %@ OR label BEGINSWITH %@", "Inbox", "Inbox,")
        XCTAssertTrue(inboxRow.waitForExistence(timeout: 5), "no Inbox row")
        inboxRow.tap()
        XCTAssertTrue(app.navigationBars["Inbox"].waitForExistence(timeout: 5), "bucket detail did not open")
        XCTAssertTrue(any(app, "label == %@", "Nothing in Inbox yet").waitForExistence(timeout: 5), "empty state title missing")
        XCTAssertTrue(any(app, "label == %@", "Add a task to keep it here.").exists, "empty state message missing")

        // When "New task" is tapped, a title typed and saved (AC-6: title only);
        let newTask = app.buttons.matching(NSPredicate(format: "label == %@", "New task")).firstMatch
        XCTAssertTrue(newTask.exists, "no New task button")
        newTask.tap()
        XCTAssertTrue(app.navigationBars["New task"].waitForExistence(timeout: 5), "task editor did not open")
        XCTAssertTrue(any(app, "label BEGINSWITH %@", "Bucket, Inbox").exists || any(app, "label == %@", "Inbox").exists,
                      "Inbox must be preselected (AC-12)")
        typeTitle("Call bank", in: app)
        app.navigationBars["New task"].buttons["Save"].tap()

        // Then the sheet closes and the row "Call bank" shows with the meta line "1h · Someday".
        XCTAssertTrue(app.navigationBars["Inbox"].waitForExistence(timeout: 5))
        let row = any(app, "label BEGINSWITH %@", "Call bank")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the new task is not listed")
        XCTAssertTrue(any(app, "label == %@ OR label CONTAINS %@", "1h · Someday", "1 hour, Someday").exists,
                      "meta line 1h · Someday missing")

        // When the row is opened (edit mode), effort set to 3h and the deadline to Firm with a date, then saved;
        row.tap()
        XCTAssertTrue(app.navigationBars["Edit task"].waitForExistence(timeout: 5), "edit sheet did not open")
        let effortChip = any(app, "label BEGINSWITH %@", "Effort")
        XCTAssertTrue(effortChip.exists, "no effort chip")
        effortChip.tap()
        let threeHours = app.buttons.matching(NSPredicate(format: "label == %@ OR label == %@", "3h", "3 hours")).firstMatch
        XCTAssertTrue(threeHours.waitForExistence(timeout: 5), "no 3h effort option")
        threeHours.tap()

        let deadlineChip = any(app, "label BEGINSWITH %@", "Deadline")
        XCTAssertTrue(deadlineChip.exists, "no deadline chip")
        deadlineChip.tap()
        let firm = app.buttons["Firm"]
        XCTAssertTrue(firm.waitForExistence(timeout: 5), "no Firm segment")
        firm.tap()
        XCTAssertTrue(any(app, "label == %@", "Firm deadlines are labelled.").waitForExistence(timeout: 5), "Firm footer missing")
        pickLastAvailableDay(app)
        XCTAssertTrue(any(app, "label BEGINSWITH %@", "Deadline, Firm,").waitForExistence(timeout: 5),
                      "the deadline chip does not show Firm with a date")
        app.navigationBars["Edit task"].buttons["Save"].tap()

        // Then the row shows "3h · Firm · Due …" (AC-8, AC-26).
        XCTAssertTrue(app.navigationBars["Inbox"].waitForExistence(timeout: 5))
        XCTAssertTrue(any(app, "label BEGINSWITH %@ OR label CONTAINS %@", "3h · Firm · Due", "3 hours, Firm, due")
            .waitForExistence(timeout: 5), "the row does not show 3h Firm with its date")

        // When a new task is saved with an empty title; Then "Add a title to save." shows and the sheet stays (AC-7).
        app.navigationBars["Inbox"].buttons["New task"].tap()
        XCTAssertTrue(app.navigationBars["New task"].waitForExistence(timeout: 5))
        typeTitle("   ", in: app)
        app.navigationBars["New task"].buttons["Save"].tap()
        XCTAssertTrue(any(app, "label == %@", "Add a title to save.").waitForExistence(timeout: 5), "empty title message missing")
        XCTAssertTrue(app.navigationBars["New task"].exists, "the sheet must stay open")

        // When text is typed and Cancel tapped; Then O-7 "Discard this task?" with "Discard" and "Keep Editing".
        typeTitle("Draft idea", in: app)
        app.navigationBars["New task"].buttons["Cancel"].tap()
        XCTAssertTrue(any(app, "label == %@", "Discard this task?").waitForExistence(timeout: 5), "discard prompt missing")
        let keepEditing = app.buttons["Keep Editing"]
        XCTAssertTrue(keepEditing.exists, "no Keep Editing")
        XCTAssertTrue(app.buttons["Discard"].exists, "no Discard")

        // When "Keep Editing"; Then the editor stays; When Cancel then "Discard"; Then back on Inbox without the draft.
        keepEditing.tap()
        XCTAssertTrue(app.navigationBars["New task"].waitForExistence(timeout: 5))
        app.navigationBars["New task"].buttons["Cancel"].tap()
        let discard = app.buttons["Discard"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        XCTAssertTrue(app.navigationBars["Inbox"].waitForExistence(timeout: 5), "did not return to Inbox")
        XCTAssertFalse(any(app, "label BEGINSWITH %@", "Draft idea").exists, "the discarded task must not be saved")
    }
}
