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

    /// The saved task with its bucket name; nil when the task (or its bucket) no longer exists.
    func taskEditorUpdates(for taskID: TaskID) -> AsyncStream<TaskEditorSnapshot?> {
        let catalog = Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates())
        let sources = Self.mergeLatest(catalog, dayManager.dayUpdates())
        // `.some(nil)` emits "the task is gone"; see `compactMapDistinct`.
        return sources.compactMapDistinct { (catalog, today) -> TaskEditorSnapshot?? in
            let (buckets, tasks) = catalog
            guard
                let task = tasks.first(where: { $0.id == taskID }),
                let bucket = buckets.first(where: { $0.id == task.bucketID })
            else { return .some(nil) }
            return TaskEditorSnapshot(
                today: today,
                // Iteration 2 stub: placed with `SprintPlacementPolicy` by the implementing track.
                placedTask: PlacedTask(task: task, placement: .none, bucketName: bucket.name),
                buckets: buckets
            )
        }
    }

    /// TSD BT 5.3 "Create task". All validation happens before any write: the draft first, then the
    /// inline bucket name (AC-30). An inline bucket is inserted first and deleted again if the task
    /// insert fails (compensation, BT TSD 9.3). Then the last used bucket is set (a failure there is
    /// not surfaced: the task is saved).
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

        if let inlineBucket {
            try await bucketManager.insert(inlineBucket)
        }
        let task = Task(
            id: TaskID(rawValue: UUID()),
            title: fields.title,
            effort: fields.effort,
            deadline: fields.deadline,
            bucketID: fields.bucketID,
            createdAt: dayManager.now()
        )
        do {
            try await taskManager.insert(task)
        } catch {
            if let inlineBucket {
                try? await bucketManager.delete(inlineBucket.id)
            }
            throw error
        }
        try? await bucketManager.setLastUsedBucketID(task.bucketID)
        return task
    }

    /// TSD BT 5.3 "Update task": the validated fields replace the stored ones; moving bucket changes
    /// only `bucketID` (AC-13). The last used bucket is not changed by an update.
    func updateTask(_ taskID: TaskID, with draft: TaskDraft) async throws -> Task {
        guard let current = try await taskManager.task(taskID) else {
            throw TaskActionError.taskNotFound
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
        try await taskManager.update(updated)
        return updated
    }
}
