import Foundation

/// Each call uses its own `ModelContext` from `persistence.container()` (as `SwiftDataSprintManager`).
actor SwiftDataTaskManager: TaskManager {
    private let persistence: any PersistenceService

    init(persistence: any PersistenceService) {
        self.persistence = persistence
    }

    func tasks() async throws -> [Task] {
        fatalError("Iteration 1 stub")
    }

    nonisolated func taskUpdates() -> AsyncStream<[Task]> {
        fatalError("Iteration 1 stub")
    }

    func task(_ id: TaskID) async throws -> Task? {
        fatalError("Iteration 1 stub")
    }

    func tasks(inBucket id: BucketID) async throws -> [Task] {
        fatalError("Iteration 1 stub")
    }

    func insert(_ task: Task) async throws {
        fatalError("Iteration 1 stub")
    }

    func update(_ task: Task) async throws {
        fatalError("Iteration 1 stub")
    }

    func delete(_ ids: [TaskID]) async throws {
        fatalError("Iteration 1 stub")
    }
}
