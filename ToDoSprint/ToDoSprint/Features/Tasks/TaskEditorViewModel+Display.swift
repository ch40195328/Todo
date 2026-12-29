import Foundation

/// S-05 display text derived from the draft (TSD BT 8.4, BT UX 6).
extension TaskEditorViewModel {
    /// "New task" / "Edit task".
    var navigationTitle: String {
        fatalError("Iteration 1 stub")
    }

    /// From `Effort.allowedPoints`: "1h" ... "9h", "10h+" (AC-8).
    var effortOptions: [EffortOption] {
        fatalError("Iteration 1 stub")
    }

    /// "1h".
    var effortChipText: String {
        fatalError("Iteration 1 stub")
    }

    /// "Someday", "Firm · Pick a date", "Firm · Thu 10 Jan", "Soft · Wed 16 Jan".
    var deadlineChipText: String {
        fatalError("Iteration 1 stub")
    }

    /// The bucket name.
    var bucketChipText: String {
        fatalError("Iteration 1 stub")
    }

    /// "Firm deadlines are labelled." while Firm or Soft is chosen, else nil (DP-2 B).
    var deadlineFooterText: String? {
        fatalError("Iteration 1 stub")
    }

    /// "112 of 120" once the trimmed title has at least `Task.maxTitleLength - 10` characters (DP-3 B).
    var titleCounterText: String? {
        fatalError("Iteration 1 stub")
    }

    /// The bucket name counter for the inline field, as in S-09.
    var newBucketNameCounterText: String? {
        fatalError("Iteration 1 stub")
    }

    /// New mode only: "Saved to the bucket. Add it to a sprint whenever you like."
    var caption: String? {
        fatalError("Iteration 1 stub")
    }

    /// True when anything was typed or changed since opening (blocks swipe-to-dismiss, D-17 A).
    var hasUnsavedChanges: Bool {
        fatalError("Iteration 1 stub")
    }
}
