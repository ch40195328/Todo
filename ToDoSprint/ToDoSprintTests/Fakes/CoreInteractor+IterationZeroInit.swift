import Foundation
@testable import ToDoSprint

/// Keeps the iteration 0 call sites `CoreInteractor(sprintManager:dayManager:)` and the iteration 1
/// call sites `CoreInteractor(sprintManager:bucketManager:taskManager:dayManager:)` compiling after
/// iterations 1 and 2 added Managers. Iteration 0 sites get real bucket and task Managers over their own
/// in-memory store; both get a `FakeTransientBarManager`. New tests use the full initializer.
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

    convenience init(
        sprintManager: any SprintManager,
        bucketManager: any BucketManager,
        taskManager: any TaskManager,
        dayManager: any DayManager
    ) {
        self.init(
            sprintManager: sprintManager,
            bucketManager: bucketManager,
            taskManager: taskManager,
            transientBarManager: FakeTransientBarManager(),
            dayManager: dayManager
        )
    }
}
