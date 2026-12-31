import Foundation
import Testing
@testable import ToDoSprint

/// Developer checks of the card memory in the in-memory SwiftData sprint manager (SC TSD 4, 5).
@MainActor
struct WrapUpCardMemoryDevTests {
    private let start = CalendarDay(year: 2029, month: 12, day: 30)

    @Test func setReplaceAndStream() async throws {
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        var updates = manager.wrapUpCardMemoryUpdates().makeAsyncIterator()
        #expect(await updates.next() == .some(nil))
        #expect(try await manager.wrapUpCardMemory() == nil)

        let full = WrapUpCardMemory(sprintStart: start, isCompact: false)
        let compact = WrapUpCardMemory(sprintStart: start, isCompact: true)
        #expect(try await manager.replaceWrapUpCardMemory(expected: nil, with: full))
        #expect(await updates.next() == .some(full))

        try await manager.setWrapUpCardMemory(compact)
        #expect(await updates.next() == .some(compact))

        // The recorder's compare-and-set loses against the user's set.
        #expect(try await manager.replaceWrapUpCardMemory(expected: full, with: full) == false)
        #expect(try await manager.wrapUpCardMemory() == compact)

        let next = WrapUpCardMemory(sprintStart: start.adding(days: 14), isCompact: false)
        #expect(try await manager.replaceWrapUpCardMemory(expected: compact, with: next))
        #expect(try await manager.wrapUpCardMemory() == next)
    }
}
