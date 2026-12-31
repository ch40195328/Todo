import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// A persistence service whose store never opens (BT TSD 4.1 `loadFailed`). Test-only.
private final class UnopenableStoreForBuckets: PersistenceService {
    func container() throws -> ModelContainer {
        throw PersistenceError.loadFailed
    }
}

/// SwiftDataBucketManager (BT TSD 4.2) on in-memory SwiftData; relaunch cases on an on-disk temporary store
/// with a new service and Manager per "launch". All dates are explicit.
@MainActor
final class SwiftDataBucketManagerTests: XCTestCase {

    private let inbox = BucketFixtures.bucket(1, "Inbox", minute: 0)
    private let work = BucketFixtures.bucket(2, "Work", minute: 1)
    private let home = BucketFixtures.bucket(3, "Home", minute: 2)

    private func makeManager() -> SwiftDataBucketManager {
        SwiftDataBucketManager(persistence: SwiftDataPersistenceService(inMemory: true))
    }

    private func makeStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("TodoSprintTrack1-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory.appendingPathComponent("TodoSprint.store")
    }

    // MARK: Create and order (AC-1)

    func test_BT_AC1_emptyStore_hasNoBuckets() async throws {
        // Given a new store; Then no bucket and no last used bucket.
        let manager = makeManager()

        let buckets = try await manager.buckets()
        let lastUsed = try await manager.lastUsedBucketID()

        XCTAssertEqual(buckets, [])
        XCTAssertNil(lastUsed)
    }

    func test_BT_AC1_insert_thenBucketsReturnsItUnchanged() async throws {
        // Given an empty store; When "Work" is inserted; Then buckets() returns it with the same id, name and createdAt.
        let manager = makeManager()

        try await manager.insert(work)

        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [work])
    }

    func test_BT_AC1_buckets_areInCreationOrder() async throws {
        // Given buckets created at 09:00 (Inbox), 09:01 (Work), 09:02 (Home), inserted in the order Home, Inbox, Work;
        // Then buckets() lists them by creation time: Inbox, Work, Home.
        let manager = makeManager()

        try await manager.insert(home)
        try await manager.insert(inbox)
        try await manager.insert(work)

        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [inbox, work, home])
    }

    // MARK: Rename (AC-3)

    func test_BT_AC3_rename_changesOnlyTheName() async throws {
        // Given Inbox and Work; When Work is renamed "Office"; Then Work keeps its id, createdAt and position.
        let manager = makeManager()
        try await manager.insert(inbox)
        try await manager.insert(work)

        try await manager.rename(work.id, to: "Office")

        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [inbox, Bucket(id: work.id, name: "Office", createdAt: work.createdAt)])
    }

    func test_BT_AC50_rename_caseOnly_isStored() async throws {
        // Given "work"; When renamed "Work"; Then the stored name is "Work".
        let manager = makeManager()
        let lowerWork = BucketFixtures.bucket(2, "work", minute: 1)
        try await manager.insert(lowerWork)

        try await manager.rename(lowerWork.id, to: "Work")

        let names = try await manager.buckets().map(\.name)
        XCTAssertEqual(names, ["Work"])
    }

    // MARK: Delete and restore (AC-4)

    func test_BT_AC4_delete_removesOnlyThatBucket() async throws {
        // Given Inbox, Work, Home; When Work is deleted; Then Inbox and Home remain, in order.
        let manager = makeManager()
        for bucket in [inbox, work, home] { try await manager.insert(bucket) }

        try await manager.delete(work.id)

        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [inbox, home])
    }

    func test_BT_AC4_restore_afterDelete_bringsBackSameIDCreatedAtAndPosition() async throws {
        // Given Work was deleted from Inbox, Work, Home; When it is restored (compensation);
        // Then it is back between Inbox and Home with the same id, name and createdAt.
        let manager = makeManager()
        for bucket in [inbox, work, home] { try await manager.insert(bucket) }
        try await manager.delete(work.id)

        try await manager.restore(work)

        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [inbox, work, home])
    }

    func test_BT_AC4_restore_isIdempotent_neverDuplicates() async throws {
        // Given Work was deleted; When it is restored twice; Then exactly one Work exists.
        let manager = makeManager()
        try await manager.insert(work)
        try await manager.delete(work.id)

        try await manager.restore(work)
        try await manager.restore(work)

        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [work])
    }

    func test_BT_AC4_restore_ofExistingBucket_upsertsIt() async throws {
        // Given Work exists, renamed "Office"; When the snapshot "Work" is restored; Then one bucket with the snapshot's name.
        let manager = makeManager()
        try await manager.insert(work)
        try await manager.rename(work.id, to: "Office")

        try await manager.restore(work)

        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [work])
    }

    // MARK: Inbox seed (AC-17, AC-31)

    func test_BT_AC17_seedInboxIfNeeded_firstTime_insertsInbox_returnsTrue() async throws {
        // Given a new store; When the Inbox is seeded; Then true and the store holds exactly that Inbox.
        let manager = makeManager()

        let seeded = try await manager.seedInboxIfNeeded(inbox)

        XCTAssertTrue(seeded)
        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [inbox])
    }

    func test_BT_AC31_seedInboxIfNeeded_secondTime_returnsFalse_noSecondInbox() async throws {
        // Given the Inbox was seeded; When seeding again (another launch) with a new Inbox value;
        // Then false and still exactly one Inbox, the first one.
        let manager = makeManager()
        _ = try await manager.seedInboxIfNeeded(inbox)

        let again = try await manager.seedInboxIfNeeded(BucketFixtures.bucket(7, "Inbox", minute: 30))

        XCTAssertFalse(again)
        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [inbox])
    }

    func test_BT_AC31_seedInboxIfNeeded_afterInboxDeleted_doesNotRecreate() async throws {
        // Given the Inbox was seeded and then deleted; When seeding again; Then false and no bucket exists.
        let manager = makeManager()
        _ = try await manager.seedInboxIfNeeded(inbox)
        try await manager.delete(inbox.id)

        let again = try await manager.seedInboxIfNeeded(BucketFixtures.bucket(7, "Inbox", minute: 30))

        XCTAssertFalse(again)
        let buckets = try await manager.buckets()
        XCTAssertEqual(buckets, [])
    }

    func test_BT_AC31_seedInboxIfNeeded_afterInboxRenamed_doesNotAddAnother() async throws {
        // Given the Inbox was seeded and renamed "Personal"; When seeding again; Then false, only "Personal".
        let manager = makeManager()
        _ = try await manager.seedInboxIfNeeded(inbox)
        try await manager.rename(inbox.id, to: "Personal")

        let again = try await manager.seedInboxIfNeeded(BucketFixtures.bucket(7, "Inbox", minute: 30))

        XCTAssertFalse(again)
        let names = try await manager.buckets().map(\.name)
        XCTAssertEqual(names, ["Personal"])
    }

    func test_BT_AC31_seedFlag_survivesRelaunch_afterInboxDeleted() async throws {
        // Given an on-disk store where the Inbox was seeded and deleted, and the app was closed;
        // When a new service and Manager open the same file and seed; Then false and no Inbox.
        let storeURL = try makeStoreURL()
        do {
            let first = SwiftDataBucketManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
            _ = try await first.seedInboxIfNeeded(inbox)
            try await first.delete(inbox.id)
        }

        let relaunched = SwiftDataBucketManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
        let seeded = try await relaunched.seedInboxIfNeeded(BucketFixtures.bucket(7, "Inbox", minute: 30))

        XCTAssertFalse(seeded)
        let buckets = try await relaunched.buckets()
        XCTAssertEqual(buckets, [])
    }

    // MARK: Last used bucket (BT 3.2)

    func test_BT_lastUsedBucketID_setThenRead() async throws {
        // Given no last used bucket; When it is set to Work, then to Home; Then it reads Home.
        let manager = makeManager()
        try await manager.insert(work)
        try await manager.insert(home)

        try await manager.setLastUsedBucketID(work.id)
        let first = try await manager.lastUsedBucketID()
        try await manager.setLastUsedBucketID(home.id)
        let second = try await manager.lastUsedBucketID()

        XCTAssertEqual(first, work.id)
        XCTAssertEqual(second, home.id)
    }

    func test_BT_lastUsedBucketID_keptWhenSeedRunsLater() async throws {
        // Given the Inbox was seeded and Work set as last used; When seeding runs again at the next launch;
        // Then the last used bucket is still Work (one catalog state, not reset).
        let manager = makeManager()
        _ = try await manager.seedInboxIfNeeded(inbox)
        try await manager.insert(work)
        try await manager.setLastUsedBucketID(work.id)

        _ = try await manager.seedInboxIfNeeded(BucketFixtures.bucket(7, "Inbox", minute: 30))

        let lastUsed = try await manager.lastUsedBucketID()
        XCTAssertEqual(lastUsed, work.id)
    }

    // MARK: Persistence across relaunch (AC-19)

    func test_BT_AC19_buckets_andLastUsed_surviveContainerRecreation() async throws {
        // Given Inbox, Work (renamed "Office") and Home on disk with Home last used, and the app closed;
        // When a new service and Manager open the same file; Then the same buckets, names, order and last used.
        let storeURL = try makeStoreURL()
        do {
            let first = SwiftDataBucketManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
            _ = try await first.seedInboxIfNeeded(inbox)
            try await first.insert(work)
            try await first.insert(home)
            try await first.rename(work.id, to: "Office")
            try await first.setLastUsedBucketID(home.id)
        }

        let relaunched = SwiftDataBucketManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
        let buckets = try await relaunched.buckets()
        let lastUsed = try await relaunched.lastUsedBucketID()

        XCTAssertEqual(buckets, [inbox, Bucket(id: work.id, name: "Office", createdAt: work.createdAt), home])
        XCTAssertEqual(lastUsed, home.id)
    }

    // MARK: Updates stream

    func test_BT_AC1_bucketUpdates_emitsCurrentThenAfterEachWrite() async throws {
        // Given Inbox; When subscribing, then inserting Work, renaming it "Office" and deleting Inbox;
        // Then the stream emits [Inbox], [Inbox, Work], [Inbox, Office], [Office].
        let manager = makeManager()
        try await manager.insert(inbox)
        let recorder = Track1StreamRecorder(manager.bucketUpdates())
        _ = await recorder.waitForValues(1)

        try await manager.insert(work)
        _ = await recorder.waitForValues(2)
        try await manager.rename(work.id, to: "Office")
        _ = await recorder.waitForValues(3)
        try await manager.delete(inbox.id)
        let values = await recorder.waitForValues(4)
        recorder.cancel()

        let office = Bucket(id: work.id, name: "Office", createdAt: work.createdAt)
        XCTAssertEqual(values, [[inbox], [inbox, work], [inbox, office], [office]])
    }

    func test_BT_AC17_bucketUpdates_emitsAfterSeed() async throws {
        // Given an empty store; When subscribing and seeding the Inbox; Then [] then [Inbox].
        let manager = makeManager()
        let recorder = Track1StreamRecorder(manager.bucketUpdates())
        _ = await recorder.waitForValues(1)

        _ = try await manager.seedInboxIfNeeded(inbox)
        let values = await recorder.waitForValues(2)
        recorder.cancel()

        XCTAssertEqual(values, [[], [inbox]])
    }

    // MARK: Store cannot open (SP AC-66)

    func test_SP_AC66_storeCannotOpen_everyCallThrowsLoadFailed() async {
        // Given a persistence service whose store cannot be opened;
        // When reading, seeding or inserting; Then each throws PersistenceError.loadFailed.
        let manager = SwiftDataBucketManager(persistence: UnopenableStoreForBuckets())

        await assertLoadFailed { _ = try await manager.buckets() }
        await assertLoadFailed { _ = try await manager.seedInboxIfNeeded(self.inbox) }
        await assertLoadFailed { try await manager.insert(self.work) }
        await assertLoadFailed { _ = try await manager.lastUsedBucketID() }
    }

    private func assertLoadFailed(line: UInt = #line, _ body: () async throws -> Void) async {
        do {
            try await body()
            XCTFail("expected PersistenceError.loadFailed", line: line)
        } catch let error as PersistenceError {
            XCTAssertEqual(error, .loadFailed, line: line)
        } catch {
            XCTFail("expected PersistenceError.loadFailed, got \(error)", line: line)
        }
    }
}
