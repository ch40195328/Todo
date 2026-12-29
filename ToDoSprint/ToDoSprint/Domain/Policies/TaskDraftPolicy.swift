import Foundation

/// Task draft rules (AC-7, AC-9 to AC-11, AC-23, AC-24, AC-49). Pure; time is a parameter. TSD BT 6.2.
enum TaskDraftPolicy {
    /// All issues are collected, not just the first. The title is trimmed.
    static func validate(
        draft: TaskDraft,
        today: CalendarDay,
        knownBucketIDs: Set<BucketID>
    ) -> Result<ValidatedTaskFields, TaskValidationError> {
        fatalError("Iteration 1 stub")
    }

    /// The title rules alone; the trimmed title on success.
    static func validateTitle(_ raw: String) -> Result<String, TaskValidationError> {
        fatalError("Iteration 1 stub")
    }
}
