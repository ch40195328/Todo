import Foundation

/// The header, the first list section; it scrolls away (DS-1). TSD SP 8.3.
struct HeaderDisplay: Hashable, Sendable {
    /// "Day 5 of 14, last day Sat 12 Jan" (AC-5, AC-45, AC-67).
    let positionText: String
    /// "9 of 18h done"; nil when This sprint and Done are both empty (AC-38).
    let effortText: String?
    /// "Day 5 of 14, last day Saturday 12 January. 9 of 18 hours done."
    let accessibilityLabel: String
}

/// "Nothing in this sprint yet" / "Add the tasks you're committing to for this sprint."
/// Also used by S-08's empty state.
struct EmptyStateDisplay: Hashable, Sendable {
    let title: String
    let message: String
}

/// S-02 content. TSD SP 8.3. `card` and `planMenuTitle` are defaulted in the initializer so earlier call
/// sites compile (iteration 4 stub step).
struct MySprintDisplay: Hashable, Sendable {
    let header: HeaderDisplay
    /// The wrap-up card, the first row below the header (SC TSD 9.1); nil when there is none.
    let card: WrapUpCardDisplay?
    let content: MySprintContent
    /// The More menu entry: "Plan next sprint" | "Plan this sprint" (AC-60). No check entry.
    let planMenuTitle: String

    init(
        header: HeaderDisplay,
        card: WrapUpCardDisplay? = nil,
        content: MySprintContent,
        planMenuTitle: String = "Plan next sprint"
    ) {
        self.header = header
        self.card = card
        self.content = content
        self.planMenuTitle = planMenuTitle
    }
}

enum MySprintContent: Hashable, Sendable {
    /// This sprint, Next sprint and Done all empty (SP UX 3.6). `showsAddExisting` is
    /// `hasPullCandidates` (AC-18).
    case fullEmpty(EmptyStateDisplay, showsAddExisting: Bool)
    /// `nextSprint` is nil when that section is empty (AC-33); `done` empty hides the Done section.
    case sections(thisSprint: ThisSprintDisplay, nextSprint: NextSprintSectionDisplay?, done: [MySprintRowDisplay])
}

/// The This sprint section. TSD SP 8.3.
enum ThisSprintDisplay: Hashable, Sendable {
    case rows([MySprintRowDisplay])
    /// "Nothing in this sprint yet." with "New task" and, if `showsAddExisting`, "Add existing tasks".
    case inlineEmpty(text: String, showsAddExisting: Bool)
    /// "Everything in this sprint is done. The next sprint starts Sun 13 Jan."
    case allDone(text: String, showsAddExisting: Bool)
}

/// The Next sprint section. TSD SP 8.3, SP UX 3.4.
struct NextSprintSectionDisplay: Hashable, Sendable {
    /// "Next sprint · starts Sun 13 Jan · 6h".
    let headerText: String
    /// "Next sprint, starts Sunday 13 January, 6 hours".
    let headerAccessibilityLabel: String
    /// "You can mark these done once the next sprint starts."
    let footerText: String
    let rows: [MySprintRowDisplay]
}

/// A My Sprint row with its swipe, context-menu and custom actions. TSD SP 8.3.
struct MySprintRowDisplay: Identifiable, Hashable, Sendable {
    /// Context `.mySprint`: `canMarkDone` on This sprint rows, `canMarkNotDone` on Done rows (AC-31, AC-52).
    let row: TaskRowDisplay
    /// This sprint and Next sprint rows: `[.sendBackToBucket, .delete]`; Done rows: `[.delete]` (AC-65).
    let actions: [MySprintRowAction]

    var id: TaskID { row.id }
}

enum MySprintRowAction: Hashable, Sendable {
    case sendBackToBucket
    case delete
}

/// One VoiceOver announcement (SP UX 3.3 to 3.5). A new `id` each time, so the same text is posted again.
struct MySprintAnnouncement: Hashable, Sendable {
    let id = UUID()
    let text: String
}

/// The sheets S-02 presents. TSD SP 8.3 (no settings yet).
enum MySprintSheet: Hashable, Identifiable, Sendable {
    /// S-05 new, origin `.mySprint`.
    case newTask
    /// S-05 edit.
    case editTask(TaskID)
    /// S-04, My Sprint variant.
    case addTasks
    /// S-03, from the card or the More menu (SC TSD 8.1).
    case wrapUp(WrapUpLaunch)

    var id: Self { self }
}
