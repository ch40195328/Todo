import Foundation

extension CoreInteractor: TaskEditorInteractor {
    func newTaskContextUpdates(origin: TaskEditorOrigin) -> AsyncStream<NewTaskContext> {
        fatalError("Iteration 1 stub")
    }

    func taskEditorUpdates(for taskID: TaskID) -> AsyncStream<TaskEditorSnapshot?> {
        fatalError("Iteration 1 stub")
    }

    func createTask(_ draft: TaskDraft, newBucketName: String?, origin: TaskEditorOrigin) async throws -> Task {
        fatalError("Iteration 1 stub")
    }

    func updateTask(_ taskID: TaskID, with draft: TaskDraft) async throws -> Task {
        fatalError("Iteration 1 stub")
    }
}
