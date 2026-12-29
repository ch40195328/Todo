import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+BucketName (BT TSD 5.3 "Create bucket", "Rename bucket") with fake Managers.
/// Iteration 1 has no undo toasts, so no bar is checked.
@MainActor
final class CoreInteractorBucketNameTests: XCTestCase {

    private let work = BucketFixtures.bucket(1, "Work", minute: 0)
    private let home = BucketFixtures.bucket(2, "Home", minute: 1)

    // MARK: Create (AC-1)

    func test_BT_AC1_createBucket_validName_insertsTrimmedName_createdNow() async throws {
        // Given "Work" exists and now is 3 Jan 2030 09:30 UTC;
        // When creating "  Errands  ";
        // Then one bucket "Errands" is inserted with createdAt = dayManager.now(), a new id, and is returned.
        let graph = Track1Graph(buckets: [work])

        let created = try await graph.interactor.createBucket(named: "  Errands  ")

        XCTAssertEqual(created.name, "Errands")
        XCTAssertEqual(created.createdAt, Track1Graph.now)
        XCTAssertNotEqual(created.id, work.id)
        XCTAssertEqual(graph.bucketManager.writeCalls, [.insert(created)])
        XCTAssertEqual(graph.bucketManager.storedBuckets, [work, created])
    }

    func test_BT_AC1_createTwoBuckets_getDistinctIDs() async throws {
        // Given no bucket; When creating "Errands" then "Garden"; Then two buckets with different ids, in that order.
        let graph = Track1Graph()

        let first = try await graph.interactor.createBucket(named: "Errands")
        let second = try await graph.interactor.createBucket(named: "Garden")

        XCTAssertNotEqual(first.id, second.id)
        XCTAssertEqual(graph.bucketManager.storedBuckets.map(\.name), ["Errands", "Garden"])
    }

    func test_BT_AC1_createBucket_doesNotTouchTasks() async throws {
        // Given a task in "Work"; When a bucket is created; Then no task is written.
        let graph = Track1Graph(buckets: [work], tasks: [BucketFixtures.task(1, in: work)])

        _ = try await graph.interactor.createBucket(named: "Errands")

        XCTAssertEqual(graph.taskManager.writeCalls, [])
    }

    // MARK: Create, refused (AC-2, AC-21, AC-22, AC-23)

    func test_BT_AC2_createBucket_emptyOrSpaces_throwsEmpty_noWrite() async {
        let graph = Track1Graph(buckets: [work])
        for raw in ["", "   ", "\n"] {
            // Given "Work"; When creating an empty or blank name; Then BucketNameError.empty and nothing is written.
            await track1AssertThrows(BucketNameError.empty) {
                try await graph.interactor.createBucket(named: raw)
            }
        }
        XCTAssertEqual(graph.bucketManager.writeCalls, [])
    }

    func test_BT_AC21_createBucket_duplicateAnyCase_throwsDuplicateWithExistingSpelling_noWrite() async {
        let graph = Track1Graph(buckets: [work, home])
        for raw in ["work", " WORK ", "Work"] {
            // Given "Work"; When creating "work" / " WORK " / "Work"; Then .duplicate(existingName: "Work"), no write.
            await track1AssertThrows(BucketNameError.duplicate(existingName: "Work")) {
                try await graph.interactor.createBucket(named: raw)
            }
        }
        XCTAssertEqual(graph.bucketManager.writeCalls, [])
    }

    func test_BT_AC22_createBucket_expiredAnyCase_throwsReserved_noWrite() async {
        let graph = Track1Graph(buckets: [work])
        for raw in ["Expired", "expired", " EXPIRED "] {
            // Given any buckets; When creating "Expired" in any case; Then .reserved, no write.
            await track1AssertThrows(BucketNameError.reserved) {
                try await graph.interactor.createBucket(named: raw)
            }
        }
        XCTAssertEqual(graph.bucketManager.writeCalls, [])
    }

    func test_BT_AC23_createBucket_41Characters_throwsTooLong_40Accepted() async throws {
        // Given no clash; When creating a 41-character name; Then .tooLong(limit: 40) and no write;
        // When creating a 40-character name; Then it is inserted.
        let graph = Track1Graph(buckets: [work])

        await track1AssertThrows(BucketNameError.tooLong(limit: 40)) {
            try await graph.interactor.createBucket(named: BucketFixtures.name(length: 41))
        }
        XCTAssertEqual(graph.bucketManager.writeCalls, [])

        let created = try await graph.interactor.createBucket(named: BucketFixtures.name(length: 40))
        XCTAssertEqual(created.name.count, 40)
    }

    func test_BT_AC20_createBucket_saveFails_throwsSaveFailed_nothingStored() async {
        // Given the store rejects the insert; When creating "Errands"; Then PersistenceError.saveFailed and no bucket.
        let graph = Track1Graph(buckets: [work])
        graph.bucketManager.fail(.insert, with: .saveFailed)

        await track1AssertThrows(PersistenceError.saveFailed) {
            try await graph.interactor.createBucket(named: "Errands")
        }
        XCTAssertEqual(graph.bucketManager.storedBuckets, [work])
    }

    func test_BT_AC21_createBucket_validatesAgainstCurrentBuckets_notAStaleCopy() async throws {
        // Given "Work" was created a moment ago through the interactor; When creating "work"; Then .duplicate.
        let graph = Track1Graph()
        _ = try await graph.interactor.createBucket(named: "Work")

        await track1AssertThrows(BucketNameError.duplicate(existingName: "Work")) {
            try await graph.interactor.createBucket(named: "work")
        }
    }

    // MARK: Rename (AC-3, AC-50)

    func test_BT_AC3_renameBucket_validName_renamesKeepsIDAndCreatedAt_tasksUntouched() async throws {
        // Given "Work" with two tasks and "Home"; When renaming "Work" to "  Office ";
        // Then the manager renames it to "Office", the returned bucket keeps id and createdAt, and no task is written.
        let tasks = [BucketFixtures.task(1, in: work), BucketFixtures.task(2, in: work, minute: 1)]
        let graph = Track1Graph(buckets: [work, home], tasks: tasks)

        let renamed = try await graph.interactor.renameBucket(work.id, to: "  Office ")

        XCTAssertEqual(renamed, Bucket(id: work.id, name: "Office", createdAt: work.createdAt))
        XCTAssertEqual(graph.bucketManager.writeCalls, [.rename(work.id, "Office")])
        XCTAssertEqual(graph.taskManager.writeCalls, [])
        XCTAssertEqual(graph.taskManager.storedTasks, tasks)
    }

    func test_BT_AC50_renameBucket_caseOnlyChangeOfOwnName_isSaved() async throws {
        // Given a bucket "work"; When renaming it to "Work"; Then it is renamed (a write happens) and shows "Work".
        let lowerWork = BucketFixtures.bucket(1, "work", minute: 0)
        let graph = Track1Graph(buckets: [lowerWork, home])

        let renamed = try await graph.interactor.renameBucket(lowerWork.id, to: "Work")

        XCTAssertEqual(renamed.name, "Work")
        XCTAssertEqual(graph.bucketManager.writeCalls, [.rename(lowerWork.id, "Work")])
    }

    func test_BT_AC3_renameBucket_sameNameAfterTrim_returnsBucket_noWrite() async throws {
        // Given "Work"; When renaming it to "Work" or " Work " (same spelling after trimming);
        // Then the bucket is returned unchanged and nothing is written.
        let graph = Track1Graph(buckets: [work, home])

        let same = try await graph.interactor.renameBucket(work.id, to: "Work")
        let padded = try await graph.interactor.renameBucket(work.id, to: " Work ")

        XCTAssertEqual(same, work)
        XCTAssertEqual(padded, work)
        XCTAssertEqual(graph.bucketManager.writeCalls, [])
    }

    func test_BT_AC21_renameBucket_toOtherBucketsNameAnyCase_throwsDuplicate_noWrite() async {
        let graph = Track1Graph(buckets: [work, home])
        for raw in ["work", " WORK "] {
            // Given "Work" and "Home"; When renaming "Home" to "work" / " WORK "; Then .duplicate("Work"), no write.
            await track1AssertThrows(BucketNameError.duplicate(existingName: "Work")) {
                try await graph.interactor.renameBucket(home.id, to: raw)
            }
        }
        XCTAssertEqual(graph.bucketManager.writeCalls, [])
    }

    func test_BT_AC2_AC22_AC23_renameBucket_invalidNames_throw_noWrite() async {
        // Given "Work"; When renaming it to "", "expired" or 41 characters; Then .empty, .reserved, .tooLong(40); no write.
        let graph = Track1Graph(buckets: [work, home])

        await track1AssertThrows(BucketNameError.empty) {
            try await graph.interactor.renameBucket(work.id, to: "  ")
        }
        await track1AssertThrows(BucketNameError.reserved) {
            try await graph.interactor.renameBucket(work.id, to: "expired")
        }
        await track1AssertThrows(BucketNameError.tooLong(limit: 40)) {
            try await graph.interactor.renameBucket(work.id, to: BucketFixtures.name(length: 41))
        }
        XCTAssertEqual(graph.bucketManager.writeCalls, [])
    }

    func test_BT_AC3_renameBucket_unknownBucket_throwsBucketNotFound_noWrite() async {
        // Given only "Work"; When renaming a bucket id that does not exist (deleted elsewhere);
        // Then TaskActionError.bucketNotFound and nothing is written.
        let graph = Track1Graph(buckets: [work])

        await track1AssertThrows(TaskActionError.bucketNotFound) {
            try await graph.interactor.renameBucket(BucketFixtures.id(99), to: "Office")
        }
        XCTAssertEqual(graph.bucketManager.writeCalls, [])
    }

    func test_BT_AC20_renameBucket_saveFails_throwsSaveFailed_nameUnchanged() async {
        // Given the store rejects the rename; When renaming "Work" to "Office"; Then saveFailed and the name stays "Work".
        let graph = Track1Graph(buckets: [work])
        graph.bucketManager.fail(.rename, with: .saveFailed)

        await track1AssertThrows(PersistenceError.saveFailed) {
            try await graph.interactor.renameBucket(work.id, to: "Office")
        }
        XCTAssertEqual(graph.bucketManager.storedBuckets, [work])
    }
}
