import Foundation
@testable import ToDoSprint

/// Keeps the iteration 0 call sites `CoreInteractor(sprintManager:dayManager:)` compiling after
/// iteration 1 added the bucket and task Managers. They get real Managers over their own
/// in-memory store. New tests use the full initializer.
extension CoreInteractor {
    convenience init(sprintManager: any SprintManager, dayManager: any DayManager) {
        let persistence = SwiftDataPersistenceService(inMemory: true)
        self.init(
            sprintManager: sprintManager,
            bucketManager: SwiftDataBucketManager(persistence: persistence),
            taskManager: SwiftDataTaskManager(persistence: persistence),
            dayManager: dayManager
        )
    }
}
