import Foundation

/// S-02 My Sprint (SP TSD 5.1). `markDone` and `deleteTask` are the shared `+TaskCommands` methods
/// (Track 1); `markNotDone` and `sendBackToBucket` are the shared `+SprintCommands` methods. Track 2.
extension CoreInteractor: MySprintInteractor {
    /// A snapshot (`makeMySprintSnapshot`) on every schedule, task, bucket or day change; the header
    /// follows a day change with no write (SP TSD 5.3, AC-55). Nothing is emitted while no schedule exists.
    /// Iteration 2: no snapshot gating on `evaluatedThrough`, because the day evaluation is not built yet.
    func mySprintUpdates() -> AsyncStream<MySprintSnapshot> {
        let catalog = Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates())
        let calendar = Self.mergeLatest(sprintManager.scheduleUpdates(), dayManager.dayUpdates())
        return Self.mergeLatest(catalog, calendar).compactMapDistinct { catalog, calendar in
            let (buckets, tasks) = catalog
            let (schedule, today) = calendar
            guard let schedule else { return nil }
            return CoreInteractor.makeMySprintSnapshot(schedule: schedule, tasks: tasks, buckets: buckets, today: today)
        }
    }
}
