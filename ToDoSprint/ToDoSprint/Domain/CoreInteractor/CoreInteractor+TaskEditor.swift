import Foundation

extension CoreInteractor: TaskEditorInteractor {
    /// Today, the buckets and the default bucket (`DefaultBucketPolicy`, AC-6, AC-12, AC-30, AC-41);
    /// re-emitted on a bucket or day change. TSD BT 5.1.
    func newTaskContextUpdates(origin: TaskEditorOrigin) -> AsyncStream<NewTaskContext> {
        let bucketManager = self.bucketManager
        let sources = Self.mergeLatest(bucketManager.bucketUpdates(), dayManager.dayUpdates())
        return sources.compactMapDistinct { buckets, today in
            let lastUsed = try? await bucketManager.lastUsedBucketID()
            return NewTaskContext(
                today: today,
                buckets: buckets,
                defaultBucketID: DefaultBucketPolicy.defaultBucketID(
                    origin: origin,
                    buckets: buckets,
                    lastUsedBucketID: lastUsed
                )
            )
        }
    }

    /// The saved task with its bucket name, placed against the current sprint with `SprintPlacementPolicy`
    /// (the editor's action list, BT TSD 8.4), with `isExpired` (`ExpiryPolicy.isInExpired`) and `overdue`
    /// (EX TSD 5.8); nil when the task (or its bucket) no longer exists. A move into Expired emits
    /// `isExpired == true`, so an open sheet switches in place (BT AC-48, EX AC-48).
    func taskEditorUpdates(for taskID: TaskID) -> AsyncStream<TaskEditorSnapshot?> {
        let catalog = Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates())
        let timeline = Self.mergeLatest(sprintManager.scheduleUpdates(), dayManager.dayUpdates())
        // `.some(nil)` emits "the task is gone"; see `compactMapDistinct`.
        return Self.mergeLatest(catalog, timeline).compactMapDistinct { (catalog, timeline) -> TaskEditorSnapshot?? in
            let ((buckets, tasks), (schedule, today)) = (catalog, timeline)
            guard
                let task = tasks.first(where: { $0.id == taskID }),
                let bucket = buckets.first(where: { $0.id == task.bucketID })
            else { return .some(nil) }
            let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule?.currentSprint)
            return TaskEditorSnapshot(
                today: today,
                placedTask: PlacedTask(task: task, placement: placement, bucketName: bucket.name),
                isExpired: ExpiryPolicy.isInExpired(task),
                overdue: ExpiryPolicy.overdueAge(task, today: today),
                buckets: buckets
            )
        }
    }

    /// TSD BT 5.3 "Create task". All validation happens before any write: the draft first, then the
    /// inline bucket name (AC-30). Origin `.mySprint` places the task in the active sprint (no offer);
    /// otherwise `SprintOfferPolicy` decides and an offered day is recorded in the same insert (BT TSD 6.6).
    /// An inline bucket is inserted first and deleted again if the task insert fails (compensation,
    /// BT TSD 9.3). Then the last used bucket is set (not surfaced), `recordDataChange()`, and the offer.
    /// `ensureDayEvaluated()` runs after validation and before any write (BT TSD 5.3 step 2).
    func createTask(_ draft: TaskDraft, newBucketName: String?, origin: TaskEditorOrigin) async throws -> Task {
        let buckets = try await bucketManager.buckets()
        var knownBucketIDs = Set(buckets.map(\.id))
        var checkedDraft = draft
        var inlineBucketID: BucketID?
        if draft.bucketID == nil, newBucketName != nil {
            let newID = BucketID(rawValue: UUID())
            inlineBucketID = newID
            checkedDraft.bucketID = newID
            knownBucketIDs.insert(newID)
        }
        let fields = try TaskDraftPolicy.validate(
            draft: checkedDraft,
            today: dayManager.today(),
            knownBucketIDs: knownBucketIDs
        ).get()
        var inlineBucket: Bucket?
        if let inlineBucketID, let newBucketName {
            let name = try BucketNamePolicy.validate(newBucketName, existing: buckets, excluding: nil).get()
            inlineBucket = Bucket(id: inlineBucketID, name: name, createdAt: dayManager.now())
        }
        try await ensureDayEvaluated()

        var task = Task(
            id: TaskID(rawValue: UUID()),
            title: fields.title,
            effort: fields.effort,
            deadline: fields.deadline,
            bucketID: fields.bucketID,
            createdAt: dayManager.now()
        )
        var offer = SprintOfferDecision.noOffer
        if origin == .mySprint {
            task = try await placeInActiveSprint(task)
        } else {
            offer = try await sprintOfferDecision(for: task, previousDeadline: nil, origin: origin)
            task = Self.recordingOffer(offer, in: task)
        }

        if let inlineBucket {
            try await bucketManager.insert(inlineBucket)
        }
        do {
            try await taskManager.insert(task)
        } catch {
            if let inlineBucket {
                try? await bucketManager.delete(inlineBucket.id)
            }
            throw error
        }
        try? await bucketManager.setLastUsedBucketID(task.bucketID)
        await recordDataChange()
        await raiseSprintOffer(offer, for: task.id)
        return task
    }

    /// TSD BT 5.3 "Update task": `ensureDayEvaluated()` first, so a save just after midnight already sees
    /// the task as expired (EX TSD 5.8). A task in Expired takes only the trimmed title and the effort;
    /// the draft's deadline and bucket are ignored and no offer is decided (EX AC-39, AC-40). Otherwise the
    /// validated fields replace the stored ones; moving bucket changes only `bucketID` (AC-13); membership,
    /// status and offer memory keep their stored values, except an offered day recorded in the same write
    /// (AC-39, AC-40, AC-44, AC-45). The last used bucket is not changed by an update. One write, then
    /// `recordDataChange()` and the offer.
    func updateTask(_ taskID: TaskID, with draft: TaskDraft) async throws -> Task {
        try await ensureDayEvaluated()
        guard let current = try await taskManager.task(taskID) else {
            throw TaskActionError.taskNotFound
        }
        if ExpiryPolicy.isInExpired(current) {
            var updated = current
            updated.title = try TaskDraftPolicy.validateTitle(draft.title).get()
            updated.effort = draft.effort
            try await taskManager.update(updated)
            await recordDataChange()
            return updated
        }
        let buckets = try await bucketManager.buckets()
        let fields = try TaskDraftPolicy.validate(
            draft: draft,
            today: dayManager.today(),
            knownBucketIDs: Set(buckets.map(\.id))
        ).get()
        var updated = current
        updated.title = fields.title
        updated.effort = fields.effort
        updated.deadline = fields.deadline
        updated.bucketID = fields.bucketID
        // Edits carry no origin; only `.mySprint` would suppress the offer, and a task in a sprint never
        // gets one (placement).
        let offer = try await sprintOfferDecision(for: updated, previousDeadline: current.deadline, origin: nil)
        updated = Self.recordingOffer(offer, in: updated)
        try await taskManager.update(updated)
        await recordDataChange()
        await raiseSprintOffer(offer, for: updated.id)
        return updated
    }
}
