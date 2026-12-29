import Foundation
import SwiftData

/// Opens the store on first call and caches it on success. A failure throws
/// `PersistenceError.loadFailed` and the next call tries again. Never deletes a store. TSD BT 4.1.
protocol PersistenceService: Sendable {
    func container() throws -> ModelContainer
}

/// On disk in the app, in memory in tests.
final class SwiftDataPersistenceService: PersistenceService {
    let inMemory: Bool

    init(inMemory: Bool) {
        self.inMemory = inMemory
    }

    func container() throws -> ModelContainer {
        fatalError("Iteration 0 stub")
    }
}
