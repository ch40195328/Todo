import Foundation

/// Task draft rules (AC-7, AC-9 to AC-11, AC-23, AC-24, AC-49). Pure; time is a parameter. TSD BT 6.2.
enum TaskDraftPolicy {
    /// All issues are collected, not just the first. The title is trimmed.
    static func validate(
        draft: TaskDraft,
        today: CalendarDay,
        knownBucketIDs: Set<BucketID>
    ) -> Result<ValidatedTaskFields, TaskValidationError> {
        var issues = Set<TaskValidationIssue>()

        let title: String?
        switch validateTitle(draft.title) {
        case .success(let trimmed): title = trimmed
        case .failure(let error): title = nil; issues.formUnion(error.issues)
        }

        let deadlineCheck = checkedDeadline(kind: draft.deadlineKind, day: draft.deadlineDay, today: today)
        if let issue = deadlineCheck.issue {
            issues.insert(issue)
        }

        let bucketID = draft.bucketID.flatMap { knownBucketIDs.contains($0) ? $0 : nil }
        if bucketID == nil {
            issues.insert(.bucketRequired)
        }

        guard issues.isEmpty, let title, let validDeadline = deadlineCheck.value, let bucketID else {
            return .failure(TaskValidationError(issues: issues))
        }
        return .success(ValidatedTaskFields(title: title, effort: draft.effort, deadline: validDeadline, bucketID: bucketID))
    }

    /// The title rules alone; the trimmed title on success.
    /// Leading and trailing spaces and line breaks are removed; inner ones are kept.
    static func validateTitle(_ raw: String) -> Result<String, TaskValidationError> {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return .failure(TaskValidationError(issues: [.titleEmpty]))
        }
        if trimmed.count > Task.maxTitleLength {
            return .failure(TaskValidationError(issues: [.titleTooLong(limit: Task.maxTitleLength)]))
        }
        return .success(trimmed)
    }

    /// Someday always drops the day (AC-10, AC-11); Firm and Soft need a day of today or later (AC-9, AC-24).
    private static func checkedDeadline(
        kind: DeadlineKind,
        day: CalendarDay?,
        today: CalendarDay
    ) -> (value: Deadline?, issue: TaskValidationIssue?) {
        if kind == .someday {
            return (.someday, nil)
        }
        guard let day else { return (nil, .deadlineDateRequired) }
        guard day >= today else { return (nil, .deadlineDateInPast) }
        return (kind == .firm ? .firm(day) : .soft(day), nil)
    }
}
