import Foundation
import XCTest
@testable import ToDoSprint

/// BucketNameViewModel (BT TSD 8.3, S-09, DP-3 B counter, O-5 text variant) with FakeBucketNameInteractor.
@MainActor
final class BucketNameViewModelTests: XCTestCase {

    private let workID = BucketFixtures.id(2)

    // MARK: Title and prefill

    func test_BT_AC1_createMode_titleNewBucket_emptyField_noFooter() {
        // Given S-09 opens to create; Then title "New bucket", empty field, no error, no counter, not saving.
        let viewModel = BucketNameViewModel(interactor: FakeBucketNameInteractor(), mode: .create)

        XCTAssertEqual(viewModel.title, "New bucket")
        XCTAssertEqual(viewModel.name, "")
        XCTAssertNil(viewModel.inlineError)
        XCTAssertNil(viewModel.nameCounterText)
        XCTAssertFalse(viewModel.isSaving)
        XCTAssertNil(viewModel.alert)
        XCTAssertNil(viewModel.didFinish)
    }

    func test_BT_AC3_renameMode_titleRenameBucket_prefilledWithCurrentName() {
        // Given S-09 opens to rename "Work"; Then title "Rename bucket" and the field holds "Work".
        let viewModel = BucketNameViewModel(interactor: FakeBucketNameInteractor(), mode: .rename(workID, currentName: "Work"))

        XCTAssertEqual(viewModel.title, "Rename bucket")
        XCTAssertEqual(viewModel.name, "Work")
    }

    // MARK: Counter (DP-3 B, AC-23)

    func test_BT_AC23_counter_from30of40_table() {
        let rows: [(name: String, expected: String?, line: UInt)] = [
            ("", nil, #line),
            (BucketFixtures.name(length: 29), nil, #line),
            (BucketFixtures.name(length: 30), "30 of 40", #line),
            (BucketFixtures.name(length: 32), "32 of 40", #line),
            (BucketFixtures.name(length: 40), "40 of 40", #line),
            (BucketFixtures.name(length: 41), "41 of 40", #line),
            (BucketFixtures.name(length: 43), "43 of 40", #line),
            ("   " + BucketFixtures.name(length: 29) + "   ", nil, #line),
            ("  " + BucketFixtures.name(length: 30) + "  ", "30 of 40", #line),
        ]
        for row in rows {
            // Given the typed name; Then the counter shows "<n> of 40" once the trimmed name has 30 or more
            // characters (counting on past 40), and nothing below 30. Surrounding spaces are not counted.
            let viewModel = BucketNameViewModel(interactor: FakeBucketNameInteractor(), mode: .create)
            viewModel.name = row.name
            XCTAssertEqual(viewModel.nameCounterText, row.expected, "length \(row.name.count)", line: row.line)
        }
    }

    func test_BT_AC23_counter_disappearsAgainBelow30() {
        // Given 31 characters typed (counter "31 of 40"); When two are removed; Then no counter.
        let viewModel = BucketNameViewModel(interactor: FakeBucketNameInteractor(), mode: .create)
        viewModel.name = BucketFixtures.name(length: 31)
        XCTAssertEqual(viewModel.nameCounterText, "31 of 40")

        viewModel.name = BucketFixtures.name(length: 29)

        XCTAssertNil(viewModel.nameCounterText)
    }

    func test_BT_AC23_counter_renameOfLongName_showsAtOnce() {
        // Given rename of a 35-character name; Then the counter "35 of 40" shows when the sheet opens.
        let viewModel = BucketNameViewModel(
            interactor: FakeBucketNameInteractor(),
            mode: .rename(workID, currentName: BucketFixtures.name(length: 35))
        )

        XCTAssertEqual(viewModel.nameCounterText, "35 of 40")
    }

    func test_BT_AC23_counter_countsCharactersNotBytes() {
        // Given 30 accented characters; Then "30 of 40".
        let viewModel = BucketNameViewModel(interactor: FakeBucketNameInteractor(), mode: .create)
        viewModel.name = String(repeating: "é", count: 30)

        XCTAssertEqual(viewModel.nameCounterText, "30 of 40")
    }

    // MARK: Save, valid (AC-1, AC-3, AC-50)

    func test_BT_AC1_save_create_sendsTrimmedName_finishesWithCreatedID() async {
        // Given "  Errands  " is typed; When Save; Then createBucket receives the name as typed (BucketNamePolicy trims it
        // in CoreInteractor, tested there; TSD BT 8.3 and 6.1), and the sheet finishes with the created bucket's id; no error, not saving.
        let fake = FakeBucketNameInteractor()
        let viewModel = BucketNameViewModel(interactor: fake, mode: .create)
        viewModel.name = "  Errands  "

        await viewModel.save()

        XCTAssertEqual(fake.calls, [.createBucket("  Errands  ")])
        XCTAssertEqual(viewModel.didFinish, fake.createdID)
        XCTAssertNil(viewModel.inlineError)
        XCTAssertNil(viewModel.alert)
        XCTAssertFalse(viewModel.isSaving)
    }

    func test_BT_AC3_save_rename_sendsBucketAndTrimmedName_finishes() async {
        // Given rename of "Work" to " Office "; When Save; Then renameBucket(Work, " Office ") (as typed; the Policy trims in CoreInteractor) and the sheet finishes with Work.
        let fake = FakeBucketNameInteractor()
        let viewModel = BucketNameViewModel(interactor: fake, mode: .rename(workID, currentName: "Work"))
        viewModel.name = " Office "

        await viewModel.save()

        XCTAssertEqual(fake.calls, [.renameBucket(workID, " Office ")])
        XCTAssertEqual(viewModel.didFinish, workID)
    }

    func test_BT_AC50_save_caseOnlyRename_isSentToInteractor() async {
        // Given rename of "work"; When the user types "Work" and saves;
        // Then the case-only change is sent like any other (Save is not blocked) and the sheet finishes.
        let fake = FakeBucketNameInteractor()
        let viewModel = BucketNameViewModel(interactor: fake, mode: .rename(workID, currentName: "work"))
        viewModel.name = "Work"

        await viewModel.save()

        XCTAssertEqual(fake.calls, [.renameBucket(workID, "Work")])
        XCTAssertEqual(viewModel.didFinish, workID)
    }

    func test_BT_AC3_save_renameUnchanged_closesTheSheet() async {
        // Given rename of "Work" with the name unchanged; When Save; Then the sheet finishes (nothing changes).
        let fake = FakeBucketNameInteractor()
        let viewModel = BucketNameViewModel(interactor: fake, mode: .rename(workID, currentName: "Work"))

        await viewModel.save()

        XCTAssertEqual(viewModel.didFinish, workID)
        XCTAssertNil(viewModel.inlineError)
    }

    // MARK: Inline errors (AC-2, AC-21, AC-22, AC-23)

    private func saveFailing(with error: any Error, typed: String, mode: BucketNameMode = .create) async -> BucketNameViewModel {
        let fake = FakeBucketNameInteractor()
        fake.error = error
        let viewModel = BucketNameViewModel(interactor: fake, mode: mode)
        viewModel.name = typed
        await viewModel.save()
        return viewModel
    }

    func test_BT_AC2_save_emptyOrSpaces_showsAddAName_keepsText() async {
        for typed in ["", "   "] {
            // Given an empty or blank name; When Save; Then "Add a name.", the text stays, the sheet stays open.
            let viewModel = await saveFailing(with: BucketNameError.empty, typed: typed)
            XCTAssertEqual(viewModel.inlineError, "Add a name.", "typed \"\(typed)\"")
            XCTAssertEqual(viewModel.name, typed)
            XCTAssertNil(viewModel.didFinish)
            XCTAssertNil(viewModel.alert)
            XCTAssertFalse(viewModel.isSaving)
        }
    }

    func test_BT_AC21_save_duplicate_showsExistingSpelling_keepsText() async {
        // Given "Work" exists; When " WORK " is saved;
        // Then "You already have a bucket called “Work”." and the typed text stays.
        let viewModel = await saveFailing(with: BucketNameError.duplicate(existingName: "Work"), typed: " WORK ")

        XCTAssertEqual(viewModel.inlineError, "You already have a bucket called “Work”.")
        XCTAssertEqual(viewModel.name, " WORK ")
        XCTAssertNil(viewModel.didFinish)
    }

    func test_BT_AC21_save_renameToOtherBucketsName_showsDuplicate() async {
        // Given rename of "Home" to "work" while "Work" exists; Then the duplicate message with "Work".
        let viewModel = await saveFailing(
            with: BucketNameError.duplicate(existingName: "Work"),
            typed: "work",
            mode: .rename(BucketFixtures.id(3), currentName: "Home")
        )

        XCTAssertEqual(viewModel.inlineError, "You already have a bucket called “Work”.")
        XCTAssertEqual(viewModel.name, "work")
    }

    func test_BT_AC22_save_reserved_showsExpiredIsUsedByTheApp() async {
        // Given "expired" is typed; When Save; Then "“Expired” is used by the app. Pick another name."
        let viewModel = await saveFailing(with: BucketNameError.reserved, typed: "expired")

        XCTAssertEqual(viewModel.inlineError, "“Expired” is used by the app. Pick another name.")
        XCTAssertEqual(viewModel.name, "expired")
    }

    func test_BT_AC23_save_tooLong_showsLimitMessage_keepsText() async {
        // Given 41 characters are typed; When Save; Then "Names can be up to 40 characters." and the text is not cut.
        let typed = BucketFixtures.name(length: 41)
        let viewModel = await saveFailing(with: BucketNameError.tooLong(limit: 40), typed: typed)

        XCTAssertEqual(viewModel.inlineError, "Names can be up to 40 characters.")
        XCTAssertEqual(viewModel.name, typed)
        XCTAssertEqual(viewModel.nameCounterText, "41 of 40")
    }

    func test_BT_AC21_editingAfterError_clearsTheMessage() async {
        // Given the duplicate message shows; When the user edits the text; Then the message clears.
        let viewModel = await saveFailing(with: BucketNameError.duplicate(existingName: "Work"), typed: "work")
        XCTAssertNotNil(viewModel.inlineError)

        viewModel.name = "work 2"

        XCTAssertNil(viewModel.inlineError)
    }

    func test_BT_AC21_correctedName_savesAfterError() async {
        // Given the duplicate message showed; When the user fixes the name and saves again with no clash;
        // Then the bucket is created with the new name and the sheet finishes.
        let fake = FakeBucketNameInteractor()
        fake.error = BucketNameError.duplicate(existingName: "Work")
        let viewModel = BucketNameViewModel(interactor: fake, mode: .create)
        viewModel.name = "work"
        await viewModel.save()

        fake.error = nil
        viewModel.name = "Workshop"
        await viewModel.save()

        XCTAssertEqual(fake.calls.last, .createBucket("Workshop"))
        XCTAssertEqual(viewModel.didFinish, fake.createdID)
        XCTAssertNil(viewModel.inlineError)
    }

    // MARK: Saving state

    func test_BT_S09_isSaving_whileTheCallRuns() async {
        // Given a valid name; When Save is running; Then isSaving is true; When it returns; Then false and finished.
        let fake = FakeBucketNameInteractor()
        fake.holdsCalls = true
        let viewModel = BucketNameViewModel(interactor: fake, mode: .create)
        viewModel.name = "Errands"

        let saving = _Concurrency.Task { await viewModel.save() }
        let started = await track1WaitUntil { !fake.calls.isEmpty }
        XCTAssertTrue(started)
        XCTAssertTrue(viewModel.isSaving)

        fake.release()
        await saving.value

        XCTAssertFalse(viewModel.isSaving)
        XCTAssertEqual(viewModel.didFinish, fake.createdID)
    }

    // MARK: Save error (O-5 text variant, AC-20)

    func test_BT_AC20_saveFails_showsCouldntSave_changesStillHere_keepsName() async {
        // Given the store fails; When Save; Then O-5 "Couldn't save" / "Your changes are still here. Try again.",
        // the typed name stays, no inline message, the sheet stays.
        let viewModel = await saveFailing(with: PersistenceError.saveFailed, typed: "Errands")

        XCTAssertEqual(viewModel.alert, SaveErrorAlert(title: "Couldn't save", message: "Your changes are still here. Try again."))
        XCTAssertEqual(viewModel.name, "Errands")
        XCTAssertNil(viewModel.inlineError)
        XCTAssertNil(viewModel.didFinish)
        XCTAssertFalse(viewModel.isSaving)
    }

    func test_BT_AC20_saveFails_tryAgain_repeatsWithSameName_finishes() async {
        // Given O-5 after a failed create of "Errands"; When "Try Again" with the store working;
        // Then createBucket("Errands") is called again, the alert closes and the sheet finishes.
        let fake = FakeBucketNameInteractor()
        fake.error = PersistenceError.saveFailed
        let viewModel = BucketNameViewModel(interactor: fake, mode: .create)
        viewModel.name = "Errands"
        await viewModel.save()

        fake.error = nil
        await viewModel.retryAfterAlert()

        XCTAssertEqual(fake.calls, [.createBucket("Errands"), .createBucket("Errands")])
        XCTAssertNil(viewModel.alert)
        XCTAssertEqual(viewModel.didFinish, fake.createdID)
    }

    func test_BT_AC20_saveFails_ok_closesAlert_keepsName_noRetry() async {
        // Given O-5 after a failed rename; When "OK"; Then the alert closes, the name stays, nothing is called again.
        let fake = FakeBucketNameInteractor()
        fake.error = PersistenceError.saveFailed
        let viewModel = BucketNameViewModel(interactor: fake, mode: .rename(workID, currentName: "Work"))
        viewModel.name = "Office"
        await viewModel.save()

        viewModel.dismissAlert()

        XCTAssertNil(viewModel.alert)
        XCTAssertEqual(viewModel.name, "Office")
        XCTAssertEqual(fake.calls, [.renameBucket(workID, " Office ")])
        XCTAssertNil(viewModel.didFinish)
    }
}
