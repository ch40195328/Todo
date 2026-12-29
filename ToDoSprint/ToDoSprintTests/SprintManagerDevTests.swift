import Foundation
import Testing
@testable import ToDoSprint

/// Developer checks of the in-memory SwiftData sprint manager and the launch route (not the AC suite).
@MainActor
struct SprintManagerDevTests {
    private let today = CalendarDay(year: 2024, month: 12, day: 30)

    @Test func startFirstSprintInsertsOnceAndStreamsChanges() async throws {
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        var updates = manager.scheduleUpdates().makeAsyncIterator()
        #expect(await updates.next() == .some(nil))

        let first = SprintWindowPolicy.firstSchedule(today: today, length: .default)
        #expect(try await manager.startFirstSprint(first) == first)
        #expect(await updates.next() == .some(first))

        let other = SprintWindowPolicy.firstSchedule(today: today.adding(days: 1), length: try #require(SprintLength(weeks: 4)))
        #expect(try await manager.startFirstSprint(other) == first)
        #expect(try await manager.schedule() == first)
    }

    @Test func routeAndSnapshotFollowTheSchedule() async throws {
        let core = AppComposer.makeCoreInteractor(inMemory: true)
        try await core.prepareForLaunch()
        var routes = core.appRouteUpdates().makeAsyncIterator()
        #expect(await routes.next() == .onboarding)

        let sprint = try await core.startFirstSprint(length: try #require(SprintLength(weeks: 1)))
        #expect(await routes.next() == .main)
        #expect(sprint.length.days == 7)

        var snapshots = core.mySprintUpdates().makeAsyncIterator()
        let snapshot = try #require(await snapshots.next())
        #expect(snapshot.position.dayNumber == 1)
        #expect(snapshot.position.lastDay == sprint.lastDay)
    }
}
