import Foundation
@testable import ToDoSprint

/// Keeps the iteration 0 to 3 fakes compiling after the iteration 4 stubs added protocol members
/// (stub step; no test work). Test-target defaults only: they never apply to production types. A fake
/// that needs real behaviour declares the member itself, which then takes precedence.
extension SprintManager {
    /// No card memory is stored.
    func wrapUpCardMemory() async throws -> WrapUpCardMemory? {
        nil
    }

    /// Nil once, then finishes.
    func wrapUpCardMemoryUpdates() -> AsyncStream<WrapUpCardMemory?> {
        let (stream, continuation) = AsyncStream<WrapUpCardMemory?>.makeStream()
        continuation.yield(nil)
        continuation.finish()
        return stream
    }

    /// Nothing is written.
    func setWrapUpCardMemory(_ memory: WrapUpCardMemory) async throws {}

    /// Always a lost compare-and-set: nothing is written.
    func replaceWrapUpCardMemory(expected: WrapUpCardMemory?, with updated: WrapUpCardMemory) async throws -> Bool {
        false
    }
}

extension AppLaunchInteractor {
    /// Returns at once: no card is recorded.
    func observeWrapUpCard() async {}
}

extension MySprintInteractor {
    /// Nothing is written.
    func dismissWrapUpCard(for sprintStart: CalendarDay) async throws {}
}
