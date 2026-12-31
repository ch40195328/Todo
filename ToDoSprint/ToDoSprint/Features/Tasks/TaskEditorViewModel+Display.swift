import Foundation

/// S-05 display text derived from the draft (TSD BT 8.4, BT UX 6).
extension TaskEditorViewModel {
    /// "New task" / "Edit task".
    var navigationTitle: String {
        isNewTask ? "New task" : "Edit task"
    }

    /// From `Effort.allowedPoints`: "1h" ... "9h", "10h+" (AC-8).
    var effortOptions: [EffortOption] {
        Effort.allowedPoints.compactMap(Effort.init(points:)).map { effort in
            EffortOption(
                effort: effort,
                title: TaskTextFormat.effortShort(effort),
                accessibilityLabel: TaskTextFormat.effortSpoken(effort)
            )
        }
    }

    /// "1h".
    var effortChipText: String {
        TaskTextFormat.effortShort(effort)
    }

    /// "Someday", "Firm · Pick a date", "Firm · Thu 10 Jan", "Soft · Wed 16 Jan".
    var deadlineChipText: String {
        guard deadlineKind != .someday else { return TaskTextFormat.kindName(.someday) }
        let dayText = deadlineDay.map { DayFormatter.short($0, locale: locale) } ?? pickADateTitle
        return "\(TaskTextFormat.kindName(deadlineKind)) · \(dayText)"
    }

    /// The bucket name.
    var bucketChipText: String {
        bucketOptions.first { $0.id == bucketID }?.name ?? ""
    }

    /// "Firm deadlines are labelled." while Firm or Soft is chosen, else nil (DP-2 B).
    var deadlineFooterText: String? {
        deadlineKind == .someday ? nil : "Firm deadlines are labelled."
    }

    /// "112 of 120" once the trimmed title has at least `Task.maxTitleLength - 10` characters (DP-3 B).
    var titleCounterText: String? {
        CharacterCounter.text(for: title, limit: Task.maxTitleLength)
    }

    /// The bucket name counter for the inline field, as in S-09.
    var newBucketNameCounterText: String? {
        guard isNewBucketNameShown else { return nil }
        return CharacterCounter.text(for: newBucketName, limit: Bucket.maxNameLength)
    }

    /// New mode only: "Adds to this sprint" from My Sprint (SP UX 5; the task joins the active sprint),
    /// otherwise "Saved to the bucket. Add it to a sprint whenever you like." (APP-FLOW S-05).
    var caption: String? {
        guard case .new(let origin) = mode else { return nil }
        return origin == .mySprint
            ? "Adds to this sprint"
            : "Saved to the bucket. Add it to a sprint whenever you like."
    }

    /// True when anything was typed or changed since opening (blocks swipe-to-dismiss, D-17 A). In
    /// `.expired` only the title and the effort count (EX TSD 8.3; APP-FLOW O-7).
    var hasUnsavedChanges: Bool {
        guard let baseline else { return false }
        if isExpiredMode {
            return title != baseline.title || effort != baseline.effort
        }
        return currentFields != baseline
    }

    /// Edit mode with a changed bucket: "Call bank, moved to Home" (BT UX 4; APP-FLOW: rows leaving a
    /// list after a user action are announced). Nil otherwise.
    var movedAnnouncement: String? {
        guard !isNewTask, let baseline, baseline.bucketID != bucketID, !bucketChipText.isEmpty else { return nil }
        return "\(title.trimmingCharacters(in: .whitespacesAndNewlines)), moved to \(bucketChipText)"
    }

    var isNewTask: Bool {
        if case .new = mode { return true }
        return false
    }

    /// The fields as they are now.
    var currentFields: TaskEditorFields {
        TaskEditorFields(
            title: title,
            effort: effort,
            deadlineKind: deadlineKind,
            deadlineDay: deadlineDay,
            bucketID: bucketID,
            newBucketName: newBucketName
        )
    }
}
