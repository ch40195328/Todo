import Foundation

/// Fixed S-05 copy and VoiceOver text (BT UX 6, O-5, O-7). Kept in the ViewModel layer; the View
/// only lays it out.
extension TaskEditorViewModel {
    var cancelTitle: String { "Cancel" }
    var saveTitle: String { "Save" }
    var titlePlaceholder: String { "What needs doing?" }
    var titleFieldLabel: String { "Title" }
    var pickADateTitle: String { "Pick a date" }
    var newBucketNameLabel: String { "New bucket name" }
    var deadlineKindLabel: String { "Deadline type" }
    var chipHint: String { "Double-tap to change" }

    var saveErrorTitle: String { "Couldn't save" }
    var saveErrorMessage: String { "Your changes are still here. Try again." }
    var alertRetryTitle: String { "Try Again" }
    var alertDismissTitle: String { "OK" }

    /// The segmented control: "Firm", "Soft", "Someday".
    var deadlineKindOptions: [(kind: DeadlineKind, title: String)] {
        [DeadlineKind.firm, .soft, .someday].map { ($0, TaskTextFormat.kindName($0)) }
    }

    /// "Effort, 1 hour".
    var effortChipAccessibilityLabel: String {
        "Effort, \(TaskTextFormat.effortSpoken(effort))"
    }

    /// "Deadline, Someday" / "Deadline, Firm, Thursday 10 January" / "Deadline, Firm, Pick a date".
    var deadlineChipAccessibilityLabel: String {
        guard deadlineKind != .someday else { return "Deadline, \(TaskTextFormat.kindName(.someday))" }
        let dayText = deadlineDay.map { DayFormatter.long($0, locale: locale) } ?? pickADateTitle
        return "Deadline, \(TaskTextFormat.kindName(deadlineKind)), \(dayText)"
    }

    /// "Expanded" / "Collapsed" on the Deadline chip.
    var deadlineChipAccessibilityValue: String {
        isDeadlineSectionExpanded ? "Expanded" : "Collapsed"
    }

    /// "Bucket, Inbox".
    var bucketChipAccessibilityLabel: String {
        "Bucket, \(bucketChipText)"
    }

    /// The counter is part of the field's value, read on focus, not announced on change:
    /// "Call bank…, 112 of 120 characters". Nil when no counter shows.
    var titleAccessibilityValue: String? {
        titleCounterText.map { "\(title), \($0) characters" }
    }

    var newBucketNameAccessibilityValue: String? {
        newBucketNameCounterText.map { "\(newBucketName), \($0) characters" }
    }

    /// True when `newValue` is `oldValue` plus one typed line break: the return key ("Done"),
    /// which saves instead of adding a line. Pasted text with line breaks is kept as typed.
    func isReturnKeyPress(from oldValue: String, to newValue: String) -> Bool {
        newValue.count == oldValue.count + 1
            && newValue.filter(\.isNewline).count == oldValue.filter(\.isNewline).count + 1
    }
}
