import Foundation

/// S-03b VoiceOver announcements (PL TSD 8.3, PL UX 4.7, 5). Pure. Each is built from the snapshot
/// that shows the change, so the total is the new one.
enum PlanningAnnouncements {
    /// "Tax return, added to next sprint. Next sprint: 5 hours. Undo available."
    static func added(title: String, snapshot: PlanningSnapshot) -> String {
        let mode = snapshot.window.target.mode
        return "\(title), added to \(sprintPhrase(mode)). \(PlanningDisplayMapper.spokenTotal(snapshot.total, mode: mode)). Undo available."
    }

    /// "Tax return, skipped. Undo available."
    static func skipped(title: String) -> String {
        "\(title), skipped. Undo available."
    }

    /// "2 tasks added to next sprint. Next sprint: 7 hours." / "1 task added to this sprint. …"
    static func pickerAdded(count: Int, snapshot: PlanningSnapshot) -> String {
        let mode = snapshot.window.target.mode
        let tasks = count == 1 ? "1 task" : "\(count) tasks"
        return "\(tasks) added to \(sprintPhrase(mode)). \(PlanningDisplayMapper.spokenTotal(snapshot.total, mode: mode))."
    }

    /// "next sprint" / "this sprint".
    private static func sprintPhrase(_ mode: PlanningEntry) -> String {
        mode == .planNextSprint ? "next sprint" : "this sprint"
    }
}
