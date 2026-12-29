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
        Self.counterText(for: title, limit: Task.maxTitleLength)
    }

    /// The bucket name counter for the inline field, as in S-09.
    var newBucketNameCounterText: String? {
        guard isNewBucketNameShown else { return nil }
        return Self.counterText(for: newBucketName, limit: Bucket.maxNameLength)
    }

    /// New mode only: "Saved to the bucket. Add it to a sprint whenever you like."
    var caption: String? {
        isNewTask ? "Saved to the bucket. Add it to a sprint whenever you like." : nil
    }

    /// True when anything was typed or changed since opening (blocks swipe-to-dismiss, D-17 A).
    var hasUnsavedChanges: Bool {
        guard let baseline else { return false }
        return currentFields != baseline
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

    /// "32 of 40" from `limit - 10` characters after trimming, also above the limit; else nil.
    private static func counterText(for text: String, limit: Int) -> String? {
        let count = text.trimmingCharacters(in: .whitespacesAndNewlines).count
        return count >= limit - 10 ? "\(count) of \(limit)" : nil
    }
}
