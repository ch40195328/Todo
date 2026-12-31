import Foundation

/// How the task editor opens. TSD BT 8.4.
enum TaskEditorMode: Hashable, Sendable {
    case new(TaskEditorOrigin)
    case edit(TaskID)
    /// S-12, the expired variant: title and effort only; deadline only through Extend (EX TSD 8.3).
    /// An `.edit` editor switches to it in place when its task expires (BT AC-48, EX AC-48).
    case expired(TaskID)
}

/// What a screen passes to the task editor builder closure, also the sheet item.
struct TaskEditorLaunch: Hashable, Identifiable, Sendable {
    let mode: TaskEditorMode

    var id: TaskEditorMode { mode }
}
