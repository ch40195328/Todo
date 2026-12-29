import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// A persistence service whose store never opens (BT TSD 4.1 `loadFailed`). Test-only.
private final class UnopenableStoreForLaunch: PersistenceService {
    func container() throws -> ModelContainer {
        throw PersistenceError.loadFailed
    }
}

/// CoreInteractor+AppLaunch, iteration 1 (BT TSD 5.6, SP TSD 5.3): the Inbox seed, the store failing to
/// open, the route, the foreground and the day loop. Fake Managers from Track1Graph; relaunch cases use
/// an on-disk temporary store with a new service, Managers and CoreInteractor per launch.
@MainActor
final class CoreInteractorAppLaunchTrack1Tests: XCTestCase {

    private static func isSeed(_ call: FakeBucketManager.Call) -> Bool {
        guard case .seedInboxIfNeeded = call else { return false }
        return true
    }

    private static func isInsert(_ call: FakeBucketManager.Call) -> Bool {
        guard case .insert = call else { return false }
        return true
    }

    // MARK: Inbox seed (BT AC-17, AC-31)

    func test_BT_AC17_prepareForLaunch_firstLaunch_seedsOneInbox() async throws {
        // Given a fresh install: no buckets, the Inbox never seeded;
        let graph = Track1Graph(buckets: [], inboxSeeded: false)

        // When the app launches;
        try await graph.interactor.prepareForLaunch()

        // Then exactly one bucket exists, named "Inbox", and the seed flag is set.
        XCTAssertEqual(graph.bucketManager.storedBuckets.map(\.name), [Bucket.inboxName])
        XCTAssertEqual(graph.bucketManager.storedBuckets.map(\.name), ["Inbox"])
        XCTAssertTrue(graph.bucketManager.inboxSeeded)
    }

    func test_BT_AC17_prepareForLaunch_seedsThroughSeedInboxIfNeeded_firstStoreAccess() async throws {
        // Given a fresh install;
        let graph = Track1Graph(buckets: [], inboxSeeded: false)

        // When the app launches;
        try await graph.interactor.prepareForLaunch()

        // Then the seed goes through seedInboxIfNeeded (one save, sets the flag), never a plain insert,
        // and it is the first bucket store call (BT TSD 5.6).
        let calls = graph.bucketManager.calls
        XCTAssertEqual(calls.filter(Self.isSeed).count, 1)
        XCTAssertFalse(calls.contains(where: Self.isInsert), "seed must not use insert")
        guard case .seedInboxIfNeeded(let inbox) = calls.first else {
            return XCTFail("first bucket call is \(String(describing: calls.first))")
        }
        XCTAssertEqual(inbox.name, "Inbox")
    }

    func test_BT_AC31_prepareForLaunch_secondLaunch_doesNotSeedAgain() async throws {
        // Given the first launch seeded the Inbox;
        let graph = Track1Graph(buckets: [], inboxSeeded: false)
        try await graph.interactor.prepareForLaunch()
        let seededInbox = graph.bucketManager.storedBuckets

        // When the app launches again over the same store (a new CoreInteractor, as at a relaunch);
        let relaunched = CoreInteractor(
            sprintManager: graph.sprintManager,
            bucketManager: graph.bucketManager,
            taskManager: graph.taskManager,
            dayManager: graph.dayManager
        )
        try await relaunched.prepareForLaunch()

        // Then there is still exactly one Inbox, the same one.
        XCTAssertEqual(graph.bucketManager.storedBuckets, seededInbox)
        XCTAssertEqual(graph.bucketManager.storedBuckets.count, 1)
    }

    func test_BT_AC31_prepareForLaunch_afterInboxDeleted_doesNotRecreateIt() async throws {
        // Given the Inbox was seeded on an earlier launch and the user deleted it (no buckets left);
        let graph = Track1Graph(buckets: [], inboxSeeded: true)

        // When the app launches;
        try await graph.interactor.prepareForLaunch()

        // Then no bucket is created.
        XCTAssertEqual(graph.bucketManager.storedBuckets, [])
    }

    func test_BT_AC31_prepareForLaunch_afterInboxRenamed_noSecondInbox() async throws {
        // Given the seeded Inbox was renamed "Errands";
        let errands = BucketFixtures.bucket(1, "Errands")
        let graph = Track1Graph(buckets: [errands], inboxSeeded: true)

        // When the app launches; Then the buckets are unchanged (no new "Inbox").
        try await graph.interactor.prepareForLaunch()

        XCTAssertEqual(graph.bucketManager.storedBuckets, [errands])
    }

    // MARK: Relaunch on disk (BT AC-17, AC-31)

    private func makeStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("TodoSprintTrack1Launch-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory.appendingPathComponent("TodoSprint.store")
    }

    /// One launch: its own persistence service, Managers and CoreInteractor over the file at `storeURL`.
    private func launch(storeURL: URL) async throws -> CoreInteractor {
        let persistence = SwiftDataPersistenceService(storeURL: storeURL)
        let interactor = CoreInteractor(
            sprintManager: SwiftDataSprintManager(persistence: persistence),
            bucketManager: SwiftDataBucketManager(persistence: persistence),
            taskManager: SwiftDataTaskManager(persistence: persistence),
            dayManager: FakeDayManagerWithUpdates(today: Track1Graph.today, now: Track1Graph.now)
        )
        try await interactor.prepareForLaunch()
        return interactor
    }

    func test_BT_AC17_AC31_onDisk_threeLaunches_exactlyOneInbox() async throws {
        // Given an empty store file;
        let storeURL = try makeStoreURL()

        // When the app launches three times, each launch with a fresh object graph;
        _ = try await launch(storeURL: storeURL)
        _ = try await launch(storeURL: storeURL)
        let third = try await launch(storeURL: storeURL)

        // Then exactly one bucket exists, "Inbox".
        let buckets = try await third.bucketManager.buckets()
        XCTAssertEqual(buckets.map(\.name), ["Inbox"])
    }

    func test_BT_AC31_onDisk_inboxDeleted_relaunch_doesNotRecreate() async throws {
        // Given the first launch seeded the Inbox and the user deleted it;
        let storeURL = try makeStoreURL()
        let first = try await launch(storeURL: storeURL)
        let seeded = try await first.bucketManager.buckets()
        let inbox = try XCTUnwrap(seeded.first)
        try await first.deleteBucket(inbox.id)

        // When the app is restarted;
        let relaunched = try await launch(storeURL: storeURL)

        // Then the Inbox is not created again: no buckets.
        let buckets = try await relaunched.bucketManager.buckets()
        XCTAssertEqual(buckets, [])
    }

    // MARK: Store cannot open (SP AC-66, BT TSD 5.6)

    func test_SP_AC66_prepareForLaunch_storeCannotOpen_throwsLoadFailed_nothingSeeded() async {
        // Given the store cannot be opened (the seed, the first store access, throws loadFailed);
        let graph = Track1Graph(buckets: [], inboxSeeded: false)
        graph.bucketManager.fail(.seed, with: .loadFailed)

        // When the app launches; Then prepareForLaunch throws PersistenceError.loadFailed
        await track1AssertThrows(PersistenceError.loadFailed) {
            try await graph.interactor.prepareForLaunch()
        }

        // and nothing is written: no Inbox, the seed flag unset.
        XCTAssertEqual(graph.bucketManager.storedBuckets, [])
        XCTAssertFalse(graph.bucketManager.inboxSeeded)
    }

    func test_SP_AC66_prepareForLaunch_realManagers_unopenableStore_throwsLoadFailed() async {
        // Given every Manager sits on a persistence service whose store never opens;
        let persistence = UnopenableStoreForLaunch()
        let interactor = CoreInteractor(
            sprintManager: SwiftDataSprintManager(persistence: persistence),
            bucketManager: SwiftDataBucketManager(persistence: persistence),
            taskManager: SwiftDataTaskManager(persistence: persistence),
            dayManager: FakeDayManagerWithUpdates(today: Track1Graph.today, now: Track1Graph.now)
        )

        // When the app launches; Then PersistenceError.loadFailed is thrown.
        await track1AssertThrows(PersistenceError.loadFailed) {
            try await interactor.prepareForLaunch()
        }
    }

    func test_SP_AC66_BT_AC31_loadFailed_thenTryAgain_seedsOnce() async throws {
        // Given the first launch failed to open the store;
        let graph = Track1Graph(buckets: [], inboxSeeded: false)
        graph.bucketManager.fail(.seed, with: .loadFailed)
        await track1AssertThrows(PersistenceError.loadFailed) {
            try await graph.interactor.prepareForLaunch()
        }

        // When the store opens on "Try Again" (prepareForLaunch called again), and once more later;
        graph.bucketManager.fail(.seed, with: nil)
        try await graph.interactor.prepareForLaunch()
        try await graph.interactor.prepareForLaunch()

        // Then exactly one Inbox exists.
        XCTAssertEqual(graph.bucketManager.storedBuckets.map(\.name), ["Inbox"])
    }

    // MARK: Route (SP AC-1, AC-4, AC-28)

    func test_SP_AC1_appRouteUpdates_afterSeed_noSchedule_isOnboarding() async throws {
        // Given a fresh install with no schedule; When the app launches and the root follows the route;
        let graph = Track1Graph(buckets: [], inboxSeeded: false, schedule: nil)
        try await graph.interactor.prepareForLaunch()
        let recorder = Track1StreamRecorder(graph.interactor.appRouteUpdates())
        defer { recorder.cancel() }

        // Then the route is .onboarding (the seeded Inbox does not skip onboarding), and nothing else follows.
        let routes = await recorder.waitForValues(2, timeout: .milliseconds(300))
        XCTAssertEqual(routes, [.onboarding])
    }

    func test_SP_AC28_appRouteUpdates_scheduleStored_isMain() async throws {
        // Given a schedule is stored; When the app launches; Then the route is .main.
        let graph = Track1Graph(buckets: [BucketFixtures.bucket(1, "Inbox")], inboxSeeded: true)
        try await graph.interactor.prepareForLaunch()
        let recorder = Track1StreamRecorder(graph.interactor.appRouteUpdates())
        defer { recorder.cancel() }

        let routes = await recorder.waitForValues(1)
        XCTAssertEqual(routes.first, .main)
    }

    func test_appRouteUpdates_bucketWrites_doNotEmitRoutes() async throws {
        // Given the route is .main;
        let graph = Track1Graph(buckets: [BucketFixtures.bucket(1, "Inbox")], inboxSeeded: true)
        let recorder = Track1StreamRecorder(graph.interactor.appRouteUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        // When a bucket is created;
        _ = try await graph.interactor.createBucket(named: "Work")

        // Then no further route is emitted.
        let routes = await recorder.waitForValues(2, timeout: .milliseconds(300))
        XCTAssertEqual(routes, [.main])
    }

    // MARK: Foreground and day loop (SP AC-54, AC-55)

    func test_SP_AC54_appDidBecomeActive_forwardsToDayManager() async {
        // Given the app is running; When the scene becomes active;
        let graph = Track1Graph()
        await graph.interactor.appDidBecomeActive()

        // Then the DayManager re-reads the clock once.
        XCTAssertEqual(graph.dayManager.appDidBecomeActiveCount, 1)
    }

    func test_SP_AC55_observeDayChanges_followsDayUpdates_untilCancelled() async {
        // Given the app is running; When the root observes day changes;
        let graph = Track1Graph()
        let observing = _Concurrency.Task { await graph.interactor.observeDayChanges() }

        // Then it subscribes to dayUpdates() and keeps running across a day change;
        let subscribed = await track1WaitUntil { graph.dayManager.subscriberCount == 1 }
        XCTAssertTrue(subscribed, "observeDayChanges did not subscribe to dayUpdates()")
        graph.dayManager.moveTo(Track1.day(2030, 1, 4), now: Track1.utc(2030, 1, 4, 0, 0, 1))
        let stillRunning = await track1WaitUntil(timeout: .milliseconds(200)) { graph.dayManager.subscriberCount == 0 }
        XCTAssertFalse(stillRunning, "observeDayChanges stopped after a day change")

        // When the scene goes away (task cancelled); Then it ends and unsubscribes, writing nothing.
        observing.cancel()
        await observing.value
        let unsubscribed = await track1WaitUntil { graph.dayManager.subscriberCount == 0 }
        XCTAssertTrue(unsubscribed)
        XCTAssertEqual(graph.bucketManager.writeCalls, [])
    }
}
