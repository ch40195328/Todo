import Foundation

/// S-02 My Sprint (SP TSD 5.1). `markDone` and `deleteTask` are the shared `+TaskCommands` methods
/// (Track 1); `markNotDone` and `sendBackToBucket` are the shared `+SprintCommands` methods;
/// `dismissWrapUpCard(for:)` is in `+WrapUpCardIntents`. Track 2, card wiring Track A (iteration 4).
extension CoreInteractor: MySprintInteractor {
    /// A snapshot (`makeMySprintSnapshot`) on every schedule, task, bucket, card memory or day change; the
    /// header, the menu label and the card follow a day change with no write (SP TSD 5.3, AC-55; SC
    /// AC-46). Nothing is emitted while no schedule exists. Gated on `evaluatedThrough >= today`
    /// (`evaluatedSchedule`, SP TSD 5.4).
    func mySprintUpdates() -> AsyncStream<MySprintSnapshot> {
        wrapUpInputs(includesCardMemory: true).compactMapDistinct { inputs in
            CoreInteractor.makeMySprintSnapshot(
                schedule: inputs.schedule,
                tasks: inputs.tasks,
                buckets: inputs.buckets,
                memory: inputs.memory,
                today: inputs.today
            )
        }
    }
}
