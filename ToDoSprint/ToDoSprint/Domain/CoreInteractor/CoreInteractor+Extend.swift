import Foundation

extension CoreInteractor: ExtendInteractor {
    /// EX TSD 5.4: merges task, bucket and day streams; nil when the task is gone, its bucket is gone or
    /// it is not in Expired (also right after a successful extension), otherwise `ExtendSnapshot` with
    /// `ExpiryPolicy.quickDays(today:)` and `earliestDay = today`, re-emitted at midnight. Track B.
    func extendUpdates(for taskID: TaskID) -> AsyncStream<ExtendSnapshot?> {
        // `.some(nil)` emits "no longer extendable"; see `compactMapDistinct`.
        expiryInputs().compactMapDistinct { catalog, today -> ExtendSnapshot?? in
            let (buckets, tasks) = catalog
            guard let task = tasks.first(where: { $0.id == taskID }),
                  ExpiryPolicy.isInExpired(task),
                  let bucket = buckets.first(where: { $0.id == task.bucketID }),
                  let day = task.deadline.day ?? task.expiredOn
            else { return .some(nil) }
            return ExtendSnapshot(
                today: today,
                taskID: taskID,
                title: task.title,
                currentKind: task.deadline.kind == .soft ? .soft : .firm,
                expiredDeadlineDay: day,
                bucketName: bucket.name,
                quickDays: ExpiryPolicy.quickDays(today: today),
                earliestDay: today
            )
        }
    }

    /// EX TSD 5.4 steps 1 to 6: `ensureDayEvaluated()`; load (missing: `.taskNotFound`);
    /// `ExpiryPolicy.extend` (errors before any write); `SprintOfferPolicy.decide(..., origin: nil, ...)`
    /// with an offered day recorded in the same write (EX AC-46); one `taskManager.update` (EX AC-14) ->
    /// `recordDataChange()`; then exactly one bar: O-2 `.extend(bucketName:)` or O-6. No undo. Track B.
    func extend(_ taskID: TaskID, with request: ExtendRequest) async throws {
        try await ensureDayEvaluated()
        let today = dayManager.today()
        guard let task = try await taskManager.task(taskID),
              let bucket = try await bucketManager.buckets().first(where: { $0.id == task.bucketID })
        else { throw TaskActionError.taskNotFound }
        var extended = try ExpiryPolicy.extend(task, request: request, today: today).get()
        let currentSprint = try await sprintManager.schedule()?.currentSprint
        let decision = SprintOfferPolicy.decide(
            previousDeadline: task.deadline,
            newDeadline: extended.deadline,
            placement: .none,
            origin: nil,
            currentSprint: currentSprint,
            today: today,
            ignoredDays: task.ignoredSprintOfferDays
        )
        extended = Self.recordingOffer(decision, in: extended)
        try await taskManager.update(extended)
        await recordDataChange()
        if case .offer(let day) = decision {
            await showSprintOffer(taskID: taskID, deadlineDay: day, context: .extend(bucketName: bucket.name))
        } else {
            await showExtendConfirmation(bucketName: bucket.name, deadline: extended.deadline)
        }
    }
}
