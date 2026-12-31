import XCTest

/// Developer smoke check of the iteration 1 Track 1 flow (not the test-engineer's AC suite):
/// tab shell, Inbox seed, duplicate name message, create and delete a bucket.
final class BucketsFlowDevTests: XCTestCase {
    @MainActor
    func testCreateAndDeleteABucket() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()

        XCTAssertTrue(app.buttons["onboarding.start"].waitForExistence(timeout: 10))
        app.buttons["onboarding.start"].tap()
        XCTAssertTrue(app.navigationBars["My Sprint"].waitForExistence(timeout: 10))

        app.tabBars.buttons["My Buckets"].tap()
        XCTAssertTrue(app.navigationBars["My Buckets"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Inbox, No tasks"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Inbox is ready for your first task."].exists)

        app.buttons["bucketList.newBucket"].tap()
        let field = app.textFields["bucketName.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("inbox")
        app.buttons["bucketName.save"].tap()
        XCTAssertTrue(app.staticTexts["You already have a bucket called “Inbox”."].waitForExistence(timeout: 5))

        field.typeText("2")
        app.buttons["bucketName.save"].tap()
        // The keyboard may capitalise the first letter, so match ignoring case.
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] 'inbox2, No tasks'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Inbox is ready for your first task."].exists)

        row.swipeLeft()
        app.buttons["Delete"].tap()
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] 'Delete “inbox2”?'")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        app.buttons["Delete Bucket"].tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Inbox, No tasks"].exists)
    }
}
