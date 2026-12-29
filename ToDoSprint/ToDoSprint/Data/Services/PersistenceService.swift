import Foundation
import SwiftData
import Synchronization

/// Opens the store on first call and caches it on success. A failure throws
/// `PersistenceError.loadFailed` and the next call tries again. Never deletes a store. TSD BT 4.1.
protocol PersistenceService: Sendable {
    func container() throws -> ModelContainer
}

/// On disk in the app, in memory in tests.
final class SwiftDataPersistenceService: PersistenceService {
    let inMemory: Bool

    /// The cached container; nil until an open succeeds. Guarded so concurrent first calls open once.
    private let cached = Mutex<ModelContainer?>(nil)

    init(inMemory: Bool) {
        self.inMemory = inMemory
    }

    func container() throws -> ModelContainer {
        let inMemory = self.inMemory
        return try cached.withLock { cached throws(PersistenceError) -> ModelContainer in
            if let existing = cached { return existing }
            let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory)
            do {
                let opened = try ModelContainer(
                    for: PersistenceSchema.schema(),
                    configurations: [configuration]
                )
                cached = opened
                return opened
            } catch {
                throw PersistenceError.loadFailed
            }
        }
    }
}
