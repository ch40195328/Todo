import Foundation
@testable import ToDoSprint

/// Keeps the iteration 0 and 1 test call sites compiling after the iteration 2 stubs added fields
/// (no new test work, owner's instruction). Each fills the new fields with the "nothing in a sprint"
/// value. New code uses the full initializers.
extension PlacedTask {
    init(task: ToDoSprint.Task, bucketName: String) {
        self.init(task: task, placement: .none, bucketName: bucketName)
    }
}

extension BucketDeletionSummary {
    init(bucketName: String, openTaskCount: Int) {
        self.init(bucketName: bucketName, openTaskCount: openTaskCount, doneInSprintCount: 0)
    }
}

extension MySprintSnapshot {
    init(today: CalendarDay, sprint: Sprint, position: SprintPosition) {
        self.init(
            today: today,
            sprint: sprint,
            position: position,
            nextSprint: Sprint(start: sprint.nextSprintStart, length: sprint.length),
            thisSprintTasks: [],
            nextSprintTasks: [],
            doneTasks: [],
            effort: .zero,
            nextSprintEffort: .zero,
            hasPullCandidates: false
        )
    }
}

extension HeaderDisplay {
    init(positionText: String, accessibilityLabel: String) {
        self.init(positionText: positionText, effortText: nil, accessibilityLabel: accessibilityLabel)
    }
}

extension MySprintDisplay {
    init(header: HeaderDisplay, emptyState: EmptyStateDisplay) {
        self.init(header: header, content: .fullEmpty(emptyState, showsAddExisting: false))
    }

    /// The full-empty state; an empty display when the content has sections.
    var emptyState: EmptyStateDisplay {
        if case .fullEmpty(let emptyState, _) = content { return emptyState }
        return EmptyStateDisplay(title: "", message: "")
    }
}
