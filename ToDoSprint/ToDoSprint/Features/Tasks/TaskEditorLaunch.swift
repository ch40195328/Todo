import Foundation

/// How the task editor opens. TSD BT 8.4, iteration 1 subset (the `.expired` variant comes later).
enum TaskEditorMode: Hashable, Sendable {
    case new(TaskEditorOrigin)
    case edit(TaskID)
}

/// What a screen passes to the task editor builder closure, also the sheet item.
struct TaskEditorLaunch: Hashable, Identifiable, Sendable {
    let mode: TaskEditorMode

    var id: TaskEditorMode { mode }
}
