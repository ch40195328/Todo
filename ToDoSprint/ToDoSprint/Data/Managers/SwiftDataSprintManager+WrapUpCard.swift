import Foundation
import SwiftData

/// The wrap-up card memory of `SwiftDataSprintManager` (SC TSD 4, 5): `WrapUpCardRecord`, mapped by the
/// day-key rule. Track A.
extension SwiftDataSprintManager {
    func wrapUpCardMemory() async throws -> WrapUpCardMemory? {
        fatalError("Iteration 4 stub")
    }

    nonisolated func wrapUpCardMemoryUpdates() -> AsyncStream<WrapUpCardMemory?> {
        fatalError("Iteration 4 stub")
    }

    func setWrapUpCardMemory(_ memory: WrapUpCardMemory) async throws {
        fatalError("Iteration 4 stub")
    }

    func replaceWrapUpCardMemory(expected: WrapUpCardMemory?, with updated: WrapUpCardMemory) async throws -> Bool {
        fatalError("Iteration 4 stub")
    }
}
