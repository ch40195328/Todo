Status: Draft

# TSD: Sprint Planning

Sources: `docs/fsd/sprint-planning.md` (Approved, "PL", AC-1 to AC-47), `docs/arch/PATTERNS.md` (law), `docs/DECISIONS.md` (2026-12-28, in particular "UX specs: choices DP, DS, PL-D, SC-D, DX", "FSD changes from the UX specs and TSDs", "Technical points accepted"), `docs/tsd/buckets-and-tasks.md` ("BT TSD"), `docs/tsd/sprints.md` ("SP TSD"), `docs/design/ux/APP-FLOW.md` (Approved; S-02 item 3, S-03, S-03b, S-04, O-1, O-5, Global states, 4.3). For consistency: `docs/tsd/sprint-check.md` ("SC TSD"), `docs/tsd/expired-bucket.md` ("EX TSD"), `docs/design/ux/sprint-planning.md` ("PL UX doc"). All TSDs are Draft.

This document says how V1 feature 3 is built: the planning window and its two modes, the suggestion rule, the planned sprint's total, Add and Skip with their undo toasts, the planning variant of the Add tasks picker, and the planning input to the "Wrap up this sprint" card.

No ADR was needed (section 15). Requests to other TSDs are in section 13.

---

## 1. Scope

In scope:
- S-03b Sprint planning, next-sprint mode and this-sprint mode, from every entry (card, S-03a, More menu "Plan next sprint" / "Plan this sprint").
- The suggestion rule (PL 3.2), its ordering, and the total (AC-25, AC-39, AC-46).
- Add and Skip, their undo toasts ("Added to next sprint" / "Added to this sprint", "Skipped “Tax return”") and the undo behaviour of both (AC-7, AC-23, AC-45).
- Closing planning: it decides nothing (AC-8, AC-47).
- The planning variant of S-04 (destination fixed), and closing S-03b when its mode for the day changes.
- The planning input to the card: the next-sprint suggestion count.

Owned by other TSDs and only called here:
- SP TSD: `PlanningEntry`, `PlanningEntryPolicy`, `SprintWindowPolicy`, `SprintMembershipPolicy.pull`, `PullCandidatePolicy`, `SprintEffortPolicy`, `EffortTotal`, `EffortTextFormatter`, `DayFormatter`, the S-04 picker and `AddTasksPickerBuilder`, `ensureDayEvaluated()` / `currentSchedule()` / `evaluateDay()`, the stream-merge helper, snapshot gating.
- BT TSD: `Task`, `PlanningMemory`, `UndoPayload` (incl. `.acceptedSuggestion`, `.skippedSuggestion`), `undo(_:)`, `recordDataChange()`, `showUndo(_:)`, `TransientBarTimingPolicy`, `UndoInvalidationPolicy` (bucket deletion ends pending toasts), `TaskOrderingPolicy`, `SprintPlacementPolicy`, `TaskRowDisplayMapper`, O-5.
- SC TSD: the card, its memory, the check day, the S-03 container (`WrapUpFlowBuilder`, `WrapUpLaunch`, `WrapUpFlowActions`, `WrapUpHostedStep`), the start rule, S-03a.

---

## 2. Domain entities (Domain/Entities, Foundation only)

All `struct` / `enum`, `Sendable`, `Hashable`. Reused unchanged: `TaskID`, `BucketID`, `CalendarDay`, `Effort`, `Deadline`, `TaskStatus`, `SprintMembership`, `PlanningMemory`, `Task`, `Bucket`, `Sprint`, `SprintSchedule`, `SprintSlot`, `SprintPlacement`, `PlacedTask`, `PlanningEntry` (used as the planning mode), `EffortTotal`.

`PlanningMemory` (on `Task`, BT TSD 2) holds `skipped` and `accepted`: sets of planned-sprint start days. Sprints are back to back and never move backwards, so a start day identifies a sprint. A skip "for that sprint" (PL 3.3) is keyed by the planned sprint's start, so a skip made in next-sprint planning for sprint 2 also applies in this-sprint planning on days 1 and 2 of sprint 2 (PL UX doc 4.4). Only Skip writes `skipped`; only Add from the list writes `accepted`; undo removes the key. Closing planning writes nothing (AC-8, AC-47).

Planning read models (built by CoreInteractor, returned by the feature protocol):

```swift
/// One planning screen: the mode and the sprint being planned. Fixed while the screen is open.
struct PlanningTarget: Hashable, Sendable {
    let mode: PlanningEntry
    let plannedSprintStart: CalendarDay
}

struct PlanningWindow: Hashable, Sendable {           // PL 3.2
    let target: PlanningTarget
    let plannedSprint: Sprint
    let firstDay: CalendarDay                        // next mode: plannedSprint.start; this mode: today
    let lastDay: CalendarDay                         // plannedSprint.lastDay, inclusive (AC-31)
    let slot: SprintSlot                             // .nextSprint | .thisSprint: where Add and the picker put tasks
    func contains(_ day: CalendarDay) -> Bool        // firstDay <= day <= lastDay
}

struct PlanningSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let window: PlanningWindow
    let suggestions: [PlacedTask]                    // ordered (6.2); placement always .none
    let total: EffortTotal                           // SP TSD type; "+" when a 10h+ task is counted (DS-4)
    let hasHandledSuggestions: Bool                  // a list Add or a Skip is recorded for this planned sprint
    let hasAnyTask: Bool                             // false: "No tasks yet" state (PL 3.6)
}

enum PlanningUpdate: Hashable, Sendable {
    case snapshot(PlanningSnapshot)
    case ended                                       // the mode for the day changed or the planned sprint moved
}
```

---

## 3. Card ownership: this TSD and the SC TSD

| Concern | Owner |
|---|---|
| `WrapUpCard`, title rule, full / compact, card memory, check day, "Not now", the start rule, the S-03 container and S-03a, closing S-03 when its sprint ends | SC TSD |
| The card's planning count: `nextSprintSuggestions(tasks:buckets:schedule:today:).count` (5.2) | This TSD |
| S-03b content, mode, total, Add / Skip and their undo, the picker variant, closing S-03b on a mode change | This TSD |
| Hosting S-03b in the container (root step or pushed from S-03a) | Shared: `SprintPlanningBuilder.makeHostedStep()` (section 7) |

Contract the SC TSD relies on:
- The count is the next-sprint suggestions by the rule in 6.2. Only explicitly skipped tasks (and tasks added to a sprint) are excluded; untouched suggestions keep counting after planning or the card is closed (AC-47). An Undo of a Skip raises the count again. The count is pure and computed from the streams the card already merges, so it updates live (AC-40, AC-41, AC-43).
- "Everything handled" (AC-41) = no unfinished task (SC) and count 0 (this TSD).
- Planning never writes card state. Closing the sheet from S-03b is a container close, and the container marks the card compact (SC TSD 6.6).
- S-03b's `onFlowClosed` is a no-op: closing planning records nothing (AC-8, AC-47).
- There is never a card for this-sprint planning (AC-27, AC-38): the card uses only the next-sprint window.

---

## 4. Persistence models

No new record and no change: `TaskRecord.planningSkippedDayKeys` / `planningAcceptedDayKeys` (BT TSD 3), mapped to `PlanningMemory` by the day-key rule in `SwiftDataTaskManager`. Keys are pruned by `PlanningDecisionPolicy` when planning writes a task (6.3); a stale key is never read for another sprint, so it is harmless. Deleting a task removes its memory; undoing the deletion restores it (BT 5.4.2).

---

## 5. Services, Managers, CoreInteractor

### 5.1 Services and Managers
No new Service or Manager. Used:
- `TaskManager`: `tasks()`, `taskUpdates()`, `task(_:)`, `update(_:)`.
- `BucketManager`: `buckets()`, `bucketUpdates()`.
- `SprintManager`: `schedule()`, `scheduleUpdates()`. Planning never writes the schedule (AC-11, AC-13).
- `DayManager`: `today()`, `dayUpdates()`.
- `TransientBarManager` through the BT helpers `recordDataChange()` and `showUndo(_:)`.

No Manager calls another. Each planning write is one `TaskManager.update`, so it is atomic and needs no compensation.

### 5.2 CoreInteractor extensions
`CoreInteractor.swift` is unchanged (stored managers and `init` only).

| File | Conforms to | Responsibilities |
|---|---|---|
| `CoreInteractor+SprintPlanning.swift` | `SprintPlanningInteractor` | `planningUpdates(for:)`, `acceptSuggestion`, `skipSuggestion` (5.4). |
| `CoreInteractor+PlanningSupport.swift` (private helpers) | — | `planningWindow(for:schedule:today:)`; `planningSnapshot(target:tasks:buckets:schedule:today:)`; `nextSprintSuggestions(tasks:buckets:schedule:today:) -> [PlacedTask]` (SC card); `undoAcceptedSuggestion(taskID:plannedSprintStart:)` and `undoSkippedSuggestion(taskID:plannedSprintStart:)`, called from the BT `undo(_:)` switch (BT 5.4 step 3). |

Each file stays under about 200 lines.

### 5.3 Data-change rule (BT TSD 5.2, APP-FLOW O-1)
- `acceptSuggestion` and `skipSuggestion` change data: after a successful write they call `recordDataChange()`, then `showUndo(_:)`. With VoiceOver or Switch Control running, the next Add, Skip, picker Add or Undo ends held toasts (AC-42).
- Closing planning, going Back, pushing the picker, reading, subscribing and `.ended` call nothing and write nothing, so they never end a held toast (AC-44).
- The picker's Add is the SP `addToSprint(_:slot:)`, which calls `recordDataChange()` itself.
- Undo is a BT data change: `undo(_:)` restores through the PL helper, dismisses the bar, calls `recordDataChange()` and then `evaluateDay()` (BT 5.4). The PL helpers do neither.

### 5.4 Orchestrations

**Snapshot stream** `planningUpdates(for mode:)` (AC-18, AC-19, AC-43):
1. Merge `taskUpdates()`, `bucketUpdates()`, `scheduleUpdates()`, `dayUpdates()` with the SP merge helper; drop equal consecutive values.
2. Skip combinations unless `schedule.evaluatedThrough >= today` (SP TSD 5.4 snapshot gating).
3. On the first usable combination, fix `target` from `PlanningWindowPolicy.window(for: mode, …)`. Nil (for example "Plan this sprint" opened in the second after day 2 ended): emit `.ended` and finish.
4. Afterwards, if `window(for: mode, …)?.target != target`, emit `.ended` and finish (day 2 to day 3 in this-sprint mode; rollover in next-sprint mode; APP-FLOW S-03b).
5. Otherwise emit `.snapshot`: `suggestions` and `hasHandledSuggestions` from `PlanningSuggestionPolicy`, `total` from `PlanningTotalPolicy` over `SprintPlacementPolicy` placements, `hasAnyTask` from `PlanningSuggestionPolicy.hasAnyTask`.

**Accept** `acceptSuggestion(_:for:)` (AC-6, AC-17, AC-23, AC-27):
1. `schedule = currentSchedule()` (runs `ensureDayEvaluated()`; SP TSD 5.4).
2. `window = PlanningWindowPolicy.window(for: target.mode, schedule:, today:)`; nil or a different target: throw `PlanningError.planningEnded`.
3. Load the task (missing: `TaskActionError.taskNotFound`). If `!PlanningSuggestionPolicy.isSuggested(task, window:, bucketIDs:)`: throw `PlanningError.noLongerSuggested` (covers deleted, expired, added elsewhere, deadline moved out, skipped).
4. `SprintMembershipPolicy.pull(task, placement: .none, slot: window.slot, schedule:)`; `.updated(t)` by construction; any `TaskActionError` is rethrown. Title, effort, deadline and bucket are kept (SP AC-14).
5. `t = PlanningDecisionPolicy.markAccepted(t, plannedSprintStart:, currentSprintStart: schedule.currentSprint.start)`.
6. `taskManager.update(t)` -> `recordDataChange()` -> `showUndo(.acceptedSuggestion(taskID:, title:, plannedSprintStart:, slot: window.slot))` (payload `title`: section 13, BT 1).

**Skip** `skipSuggestion(_:for:)` (AC-7, AC-20, AC-45):
1. Steps 1 to 3 as for Accept.
2. `t = PlanningDecisionPolicy.markSkipped(task, plannedSprintStart:, currentSprintStart:)`. No user-visible attribute changes; membership, status, placement, ordering, expiry and rollover ignore `PlanningMemory`.
3. `taskManager.update(t)` -> `recordDataChange()` -> `showUndo(.skippedSuggestion(taskID:, title:, plannedSprintStart:))`.

**Undo accept** `undoAcceptedSuggestion(taskID:plannedSprintStart:)` (AC-23):
1. Load the task; gone: nothing happens.
2. `PlanningDecisionPolicy.undoAccept(task, plannedSprintStart:)`; nil: nothing happens. Otherwise `taskManager.update`.
3. The task is in no sprint with no accepted mark, so it is a suggestion again if it still qualifies, while the sheet is open or after it closed.
4. Targeted at the planned sprint, not the screen: after a rollover the next-sprint task is in the active sprint (same start day), and undo takes it out ("leaves the sprint it was accepted into"). A task that expired meanwhile has no membership, so only the mark is cleared and it stays in Expired. BT's following `evaluateDay()` normalizes anything else (BT 5.4.1).

**Undo skip** `undoSkippedSuggestion(taskID:plannedSprintStart:)` (AC-45):
1. Load the task; gone: nothing happens.
2. `PlanningDecisionPolicy.undoSkip(task, plannedSprintStart:)`; nil (key absent or pruned): nothing happens. Otherwise `taskManager.update`.
3. The task is listed again if it still qualifies; otherwise it stays where it belongs today (PL UX doc 4.5 "Undo when the day changed"). The card counts it again.
4. When the toast passes without a tap, nothing runs: the skip stays (AC-45).

**Closing planning** (AC-8, AC-11, AC-12, AC-47): no code path. Close, swipe down, Done, Back to S-03a and closing by itself write nothing. Untouched suggestions are listed again on reopening while they qualify, and are counted by the card. Nothing is accepted by default.

**Bucket deletion while a planning toast is live** (BT AC-51; DECISIONS "FSD changes from the UX specs and TSDs"): `deleteBucket` ends every `.acceptedSuggestion` / `.skippedSuggestion` toast whose task was deleted with the bucket (BT `UndoInvalidationPolicy.barsEndedByBucketDeletion`). Nothing planning-specific is built; the bucket's own undo restores the tasks with their membership and planning memory.

**Add other tasks** (AC-9, AC-10, AC-37): no planning code path. S-03b pushes the SP picker with `fixedSlot: window.slot`; `addToSprint(_:slot:)` puts the tasks in the next or the active sprint. `PullCandidatePolicy` excludes tasks in a sprint and includes skipped ones (AC-20). A suggestion added there leaves the list because it is now in a sprint.

---

## 6. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them. Time arrives as `today: CalendarDay`.

### 6.1 `PlanningWindowPolicy` (PL 3.1, 3.2; AC-27, AC-36, AC-38)
- `window(for mode: PlanningEntry, schedule: SprintSchedule, today: CalendarDay) -> PlanningWindow?`
- Nil unless `PlanningEntryPolicy.entry(schedule:, today:) == mode`: "Plan this sprint" is nil in sprint 1 and from day 3; "Plan next sprint" is nil on days 1 and 2 of a sprint after the first.
- `.planNextSprint`: `plannedSprint = SprintWindowPolicy.nextSprint(of: schedule)` (pending length included, SP AC-7); `firstDay = plannedSprint.start`; `slot = .nextSprint`.
- `.planThisSprint`: `plannedSprint = schedule.currentSprint`; `firstDay = today`; `slot = .thisSprint`.
- `lastDay = plannedSprint.lastDay`; `target = PlanningTarget(mode:, plannedSprintStart: plannedSprint.start)`.

### 6.2 `PlanningSuggestionPolicy` (PL 3.2; AC-1 to AC-4, AC-10, AC-22, AC-26, AC-31, AC-34, AC-36)
`isSuggested(_ task: Task, window: PlanningWindow, bucketIDs: Set<BucketID>) -> Bool`, true only when all hold:
1. `status == .open` (AC-4);
2. `expiredOn == nil` (AC-26);
3. `sprintMembership == nil`: carried, accepted and current-sprint tasks excluded (AC-10);
4. deadline is `.firm(d)` or `.soft(d)`, never `.someday` (AC-3);
5. `window.contains(d)`, last day included (AC-1, AC-2, AC-31); in next mode, days of the current sprint are before `firstDay` (AC-34); in this mode the window starts today (AC-36);
6. `!planningMemory.skipped.contains(window.plannedSprint.start)` (AC-7, AC-20, AC-45). Untouched suggestions carry no mark, so they stay listed (AC-47);
7. `bucketIDs.contains(task.bucketID)` (defensive, BT TSD 3).

`suggestions(tasks: [Task], buckets: [Bucket], window: PlanningWindow) -> [PlacedTask]`: the suggested tasks with placement `.none` and their bucket name, ordered by BT `TaskOrderingPolicy.deadlineOrderFirmFirst`: deadline day, Firm before Soft on the same day (AC-22), then oldest created first, then `id` (decided 2026-12-28; same tie-break as the check and Expired). No count limit.

`hasHandledSuggestions(tasks: [Task], window: PlanningWindow) -> Bool`: any task has `window.plannedSprint.start` in `skipped` or `accepted`. Chooses "All suggestions handled." over "Nothing due". An undo removes the key, so the state returns to Suggestions.

`hasAnyTask(placed: [PlacedTask]) -> Bool`: any placement other than `.completed` (open tasks including expired, tasks in a sprint, Done-section tasks; PL 3.6).

### 6.3 `PlanningDecisionPolicy` (PL 3.3; AC-7, AC-20, AC-23, AC-45)
- `markAccepted(_ task:, plannedSprintStart:, currentSprintStart:) -> Task`: inserts the key into `accepted`, then prunes.
- `markSkipped(_ task:, plannedSprintStart:, currentSprintStart:) -> Task`: inserts the key into `skipped`, then prunes. Nothing else changes.
- `undoAccept(_ task:, plannedSprintStart:) -> Task?`: removes the key from `accepted`; if the task is open and `sprintMembership?.sprintStart == plannedSprintStart`, sets `sprintMembership = nil` (stores `carriedCount = 0`, SP TSD 3); otherwise membership stays (moved since, or done in that sprint). Nil if nothing changed.
- `undoSkip(_ task:, plannedSprintStart:) -> Task?`: removes the key from `skipped`. Nil if it was absent.
- Prune: drops keys earlier than `currentSprintStart` from both sets; those sprints can never be planned again.

### 6.4 `PlanningTotalPolicy` (PL 3.2; AC-25, AC-39, AC-46)
- `total(placed: [PlacedTask], mode: PlanningEntry) -> EffortTotal`, computed with SP `SprintEffortPolicy.total(of:)`:
  - `.planNextSprint`: tasks with placement `.nextSprint` (added, accepted or carried). Same number as the S-02 Next sprint header (`nextSprintEffort`). Undecided unfinished tasks of the active sprint are `.thisSprint`, so not counted; after the rollover they are members and counted (AC-39).
  - `.planThisSprint`: `.thisSprint` and `.doneInThisSprint`, done tasks included. Same number as `SprintEffortSummary.total`, the "of 18h" of the S-02 effort line (AC-46).
- A 10-point task counts as 10 and sets `includesOpenEnded` (DS-4). No limit, no warning.

### 6.5 Reused
`PlanningEntryPolicy`, `SprintWindowPolicy`, `SprintMembershipPolicy`, `PullCandidatePolicy`, `SprintEffortPolicy` (SP); `SprintPlacementPolicy`, `TaskOrderingPolicy`, `TransientBarTimingPolicy`, `UndoInvalidationPolicy` (BT). All unchanged.

---

## 7. Feature interactor protocol (exact signatures)

```swift
// Features/Suggestions/SprintPlanningInteractor.swift  (S-03b)
@MainActor
protocol SprintPlanningInteractor {
    func planningUpdates(for mode: PlanningEntry) -> AsyncStream<PlanningUpdate>
        // current value on subscription, then on every task, bucket, schedule or day change; finishes after .ended
    func acceptSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws
        // throws PlanningError, TaskActionError, PersistenceError
    func skipSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws
        // throws PlanningError, TaskActionError, PersistenceError
}
```

No bulk accept (AC-24), no create (AC-30), no leave method (AC-8, AC-47). Undo goes through the BT `TransientBarsInteractor.undo(_:)` on the overlay. The folder follows PATTERNS 6: planning is the V1 suggestion feature (PATTERNS 5).

Builder (PATTERNS 7):

```swift
// Features/Suggestions/SprintPlanningBuilder.swift
SprintPlanningBuilder(
    interactor: SprintPlanningInteractor,
    mode: PlanningEntry,
    pickerBuilder: @MainActor (SprintSlot, @escaping (Int) -> Void) -> AnyView,   // slot, onAdded
    closeFlow: @MainActor () -> Void                                               // WrapUpFlowActions.closeFlow
).makeHostedStep() -> WrapUpHostedStep                                             // onFlowClosed: no-op
```

App builds the SC `stepBuilder` case `.planning(mode)` as `SprintPlanningBuilder(interactor: core, mode:, pickerBuilder: { slot, onAdded in AddTasksPickerBuilder(interactor: core, fixedSlot: slot, onAdded: onAdded, closeFlow: actions.closeFlow) }, closeFlow: actions.closeFlow).makeHostedStep()`. The builder passes `PlanningViewModel.pickerDidAdd(count:)` as `onAdded`. More-menu entries open `MySprintSheet.wrapUp(WrapUpLaunch(sprintStart:, rootStep: .planning(entry)))` (SP TSD 8.3), so every entry uses the same container. `PlanningViewModel` sees only `SprintPlanningInteractor`.

---

## 8. ViewModel, state and display models

### 8.1 `PlanningViewModel` (Features/Suggestions, `@MainActor @Observable final class`)
- `init(interactor: SprintPlanningInteractor, mode: PlanningEntry, closeFlow: @MainActor () -> Void)`.
- `state: State` = `.loading` | `.loaded(PlanningDisplay)` | `.ended`. On `.ended` it calls `closeFlow()` with no message (APP-FLOW S-03b). Where the sprint itself ended, the container closes first (SC `.system`, `finish` is idempotent); at day 2 to day 3 in this-sprint mode no card exists, so the container's close writes nothing (SC TSD 6.6).
- `target: PlanningTarget?`, set from the first snapshot.
- `inFlight: Set<TaskID>`: a row's Add and Skip are disabled while either is saving, so a double tap cannot act twice.
- `isPickerPresented: Bool`; `alert: SaveErrorAlert?` (O-5 action variant "Nothing was changed. Try again.", retry repeats the call; AC-21); `pendingAnnouncement: String?` (8.3).
- Rows leave the list only through the stream. On failure the row stays and earlier choices stay saved (AC-21).

Intents: `start()` (View `.task`, follows `planningUpdates(for: mode)`); `add(_:)` -> `acceptSuggestion`; `skip(_:)` -> `skipSuggestion`; `addOtherTasks()` -> `isPickerPresented = true`; `pickerDidAdd(count:)` (queues the picker announcement for the next snapshot); `done()` -> `closeFlow()`. There is no leave intent.

Error mapping: `PersistenceError` -> `alert`. `PlanningError.*` and `TaskActionError.taskNotFound` are ignored silently; the stream shows the truth (SP TSD 9.2).

### 8.2 Display models

```swift
struct PlanningDisplay: Hashable {
    let title: String                                // "Plan next sprint" | "Plan this sprint"
    let summary: PlanningSummaryDisplay?             // nil in .noTasks
    let sectionHeader: String                        // "Due in the next sprint" | "Due in this sprint"
    let content: PlanningContentDisplay
    let showsAddOtherTasks: Bool                     // bottom toolbar (PL-D2); false only in .noTasks
    let pickerSlot: SprintSlot                       // window.slot
}

struct PlanningSummaryDisplay: Hashable {            // list content, scrolls away (PL-D3)
    let rangeText: String                            // "Sun 13 Jan – Sat 26 Jan" | "Today – Sat 26 Jan"
    let totalText: String                            // "Next sprint: 6h" | "This sprint: 9h" | "Next sprint: 11h+" | "…: 0h"
    let accessibilityLabel: String                   // "Sunday 13 January to Saturday 26 January. Next sprint: 11 plus hours."
}

enum PlanningContentDisplay: Hashable {
    case suggestions([SuggestionRowDisplay])
    case nothingDue(message: String)                 // "Nothing is due in the next sprint." | "Nothing else is due in this sprint."
    case allHandled(message: String, doneTitle: String)   // "All suggestions handled.", "Done"
    case noTasks(message: String)                    // "No tasks yet. Create tasks with + in My Sprint or My Buckets."
}

struct SuggestionRowDisplay: Identifiable, Hashable {
    let id: TaskID
    let title: String                                // never truncated
    let metaText: String                             // "4h · Firm · Due Wed 16 Jan · Work" (AC-5)
    let firmLabel: String?                           // "Firm" or nil
    let accessibilityLabel: String                   // "Tax return. 4 hours, Firm, due Wednesday 16 January. Work."
    let addLabel: String                             // "Add, Tax return"
    let skipLabel: String                            // "Skip, Tax return"
    let addHint: String                              // "Adds to the next sprint" | "Adds to this sprint"
    let skipHint: String                             // "Not suggested again for this sprint"
    let isBusy: Bool                                 // id in inFlight
}
```

Content, in this order: `!hasAnyTask` -> `.noTasks`; `suggestions` not empty -> `.suggestions`; `hasHandledSuggestions` -> `.allHandled`; else `.nothingDue` (also "every task due is already in a sprint", PL 3.6, and on request with nothing due, AC-14).

Formatting: row parts from BT `TaskRowDisplayMapper` (`.picker` context: no badge, no done button, no carried mark), joined into `metaText`; dates from SP `DayFormatter`; the total from SP `EffortTextFormatter` ("11h+", VoiceOver "11 plus hours"), so it reads as in S-02 (DS-4).

### 8.3 Announcements (PL UX doc 4.7)
- After Add, on the next snapshot: "Tax return, added to next sprint. Next sprint: 5 hours. Undo available." The overlay announces nothing for this toast (BT 8.5).
- After Skip: "Tax return, skipped. Undo available." The overlay announces nothing for this toast (BT 8.5).
- After a picker Add, on the next snapshot: "2 tasks added to next sprint. Next sprint: 7 hours."
- After an Undo of either toast: "Tax return, back in suggestions.", posted by the overlay (section 13, BT 2).
- Changes not caused by the user post a layout change, never an announcement.

### 8.4 Picker
No new type: SP `AddTasksPickerViewModel` with `fixedSlot`, `caption` ("Adds to the next sprint" / "Adds to this sprint"), Back as Cancel, "Close" -> `closeFlow`, `onAdded` -> `pickerDidAdd(count:)` (SP TSD 8.4).

---

## 9. Error handling

```swift
enum PlanningError: Error, Equatable {           // Domain/Entities
    case planningEnded                           // the target's window no longer applies
    case noLongerSuggested                       // the task stopped being a suggestion before the write
}
```

Reused: `PersistenceError`, `TaskActionError`, `UndoError` (BT TSD 9.1).

Surfacing:
- Add or Skip fails to save (`PersistenceError`, including a failed `ensureDayEvaluated()`): O-5 action variant, "Try Again" repeats the call. Managers roll back; earlier choices are separate saves and stay (AC-21). No toast is shown.
- Undo of either toast fails: BT overlay O-5, the bar stays if its window has not passed (BT 5.4 step 5).
- `PlanningError`, `taskNotFound`, `UndoError.noLongerAvailable`: silent.
- Stream read failures: keep the last good snapshot, logged.
- Closing planning cannot fail: it writes nothing, so no error or warning is possible (PL 3.5, AC-12).

Races:
- Add or Skip and the day evaluation: both run `ensureDayEvaluated()` first and write after a fresh read; the latest user action wins (SP TSD 9.3).
- Undo in the same moment as a bucket deletion: the toast is ended by `UndoInvalidationPolicy`; if Undo still runs, the PL helper finds no task and does nothing.
- Picker Add in the second after midnight: the sheet closes on `.ended`; an Add already in flight resolves its slot against the new schedule (`currentSchedule()`). Accepted: the task lands in a visible sprint and can be sent back.

---

## 10. Flows not built here
- Onboarding: no card, no planning offer, no extra view (AC-29; SP `startFirstSprint` creates nothing).
- No notification and no permission (AC-16); no network (AC-15): no networking import in this feature.

---

## 11. Testing approach (PATTERNS 10)

- Policies, table-driven (`Tests/Domain/Policies/`): `PlanningWindowPolicyTests` (every length, sprint 1 vs later, days 1, 2, 3, check day, last day, pending length change), `PlanningSuggestionPolicyTests`, `PlanningDecisionPolicyTests`, `PlanningTotalPolicyTests`.
- CoreInteractor: `CoreInteractorSprintPlanningTests`, plus rows in BT `CoreInteractorTransientBarsTests`, with `FakeTaskManager`, `FakeBucketManager`, `FakeSprintManager`, `FakeTransientBarManager`, `FakeDayManager`.
- ViewModel: `PlanningViewModelTests` with `FakeSprintPlanningInteractor`; en_GB.
- Manager: `SwiftDataTaskManagerTests` additions (planning memory mapping; relaunch on an on-disk temporary store).
- XCUITest `SprintPlanningUITests` (fixed clock, in-memory store, as BT TSD 10): add and undo; skip and undo; close and reopen; add other tasks; "Plan this sprint" on day 1 of sprint 2; add then relaunch.

---

## 12. Acceptance criteria coverage

| AC | Type(s) | Test(s) |
|---|---|---|
| AC-1 | `PlanningSuggestionPolicy`, `PlanningWindowPolicy` (next) | `PlanningSuggestionPolicyTests.firmAndSoftInsideNextSprint_listed`; `CoreInteractorSprintPlanningTests.test_nextMode_snapshotListsEligibleTasks` |
| AC-2 | `PlanningWindow.contains` | `PlanningSuggestionPolicyTests` rows: day after last day, before first day, far future -> not listed |
| AC-3 | `isSuggested` rule 4 | `PlanningSuggestionPolicyTests.someday_neverListed` |
| AC-4 | `isSuggested` rule 1 | `PlanningSuggestionPolicyTests.done_notListed` |
| AC-5 | `SuggestionRowDisplay` via `TaskRowDisplayMapper` | `PlanningViewModelTests.test_row_titleEffortTypeDateBucket_firmLabel`; `.test_softRow_noFirmLabel` |
| AC-6 | `acceptSuggestion` (`pull(.nextSprint)`, `markAccepted`) | `CoreInteractorSprintPlanningTests.test_accept_nextMode_inNextSprint_attributesKept`; `.test_accept_mySprintSnapshotListsUnderNextSprint`; UI `test_addSuggestion_appearsUnderNextSprint` |
| AC-7 | `skipSuggestion`, `markSkipped`, `.skippedSuggestion` toast | `PlanningDecisionPolicyTests.markSkipped_changesOnlyMemory`; `CoreInteractorSprintPlanningTests.test_skip_noMembership_userFieldsUnchanged_showsUndo` |
| AC-8 | No close path writes; `isSuggested` rule 6 needs an explicit skip | `CoreInteractorSprintPlanningTests.test_closeWithUntouched_noWrite_reopenListsThem`; `PlanningViewModelTests.test_done_onlyClosesFlow_callsNoInteractor`; UI `test_closeAndReopen_untouchedStillListed` |
| AC-9 | `window.slot` -> `pickerBuilder`; SP `addToSprint(_:slot:)` | `PlanningViewModelTests.test_pickerSlot_nextMode_isNextSprint`; `CoreInteractorAddTasksPickerTests.test_addSeveral_fixedNextSlot_inNextSprint` (SP); UI `test_addOtherTasks_somedayTask_inNextSprint` |
| AC-10 | `isSuggested` rule 3; `PullCandidatePolicy`; `pull` `.unchanged` | `PlanningSuggestionPolicyTests.inAnySprint_orCarried_notListed`; `CoreInteractorSprintPlanningTests.test_acceptTaskAlreadyInSprint_throwsNoLongerSuggested_noDuplicate` |
| AC-11 | Planning never writes the schedule; closing writes nothing | `CoreInteractorSprintPlanningTests.test_skipOrClose_thenRollover_onSchedule_noTaskChanged`; `CoreInteractorDayEvaluationTests.test_rollover_ignoresPlanningMemory` (SP) |
| AC-12 | Closing has no failure path; card: SC TSD | `PlanningViewModelTests.test_closeFlow_noAlert`; SC `CoreInteractorWrapUpFlowTests.test_closeAfterSomeChoices_choicesKept_cardCompact` |
| AC-13 | Nothing in evaluation or My Sprint depends on planning | `CoreInteractorMySprintTests.test_noPlanningEver_rolloverNormal_pullStillWorks` (SP) |
| AC-14 | Content `.nothingDue` with toolbar; card count 0 | `PlanningViewModelTests.test_noSuggestions_nothingHandled_showsNothingDue_withAddOther`; `CoreInteractorSprintPlanningTests.test_nextSprintSuggestions_emptyWhenNothingDue` |
| AC-15 | No networking import or entitlement | Review checklist; UI suite with no network client |
| AC-16 | No permission API or usage keys | Review checklist; UI suite asserts no system alert |
| AC-17 | `SwiftDataTaskManager` (membership, planning memory) | `SwiftDataTaskManagerTests.test_acceptedMembershipAndPlanningMemory_surviveContainerRecreation`; UI `test_addThenRelaunch_stillInSprint` |
| AC-18 | `planningUpdates` on `taskUpdates` | `CoreInteractorSprintPlanningTests.test_suggestionDeleted_leavesSnapshot`; `.test_deadlineMovedOut_leavesSnapshot` |
| AC-19 | Deadline edit keeps membership (BT `updateTask`) | `CoreInteractorSprintPlanningTests.test_acceptedThenDeadlineMovedOut_staysInSprintAndTotal` |
| AC-20 | `pull` ignores `planningMemory`; rule 6 | `CoreInteractorSprintPlanningTests.test_skipped_pulledByPicker_sendBack_stillNotSuggested`; `PullCandidatePolicyTests.skippedSuggestion_included` (SP) |
| AC-21 | `alert` with retry; one save per choice; rollback | `PlanningViewModelTests.test_acceptFails_alert_rowStays_retrySucceeds`; `.test_skipFails_earlierChoicesKept`; `SwiftDataTaskManagerTests.test_failedSave_rollsBack` (BT) |
| AC-22 | `suggestions` via `deadlineOrderFirmFirst` | `PlanningSuggestionPolicyTests.order_byDate_firmBeforeSoft_thenOldestCreated_thenID` |
| AC-23 | `.acceptedSuggestion`, `undoAccept`, `undoAcceptedSuggestion` | `PlanningDecisionPolicyTests.undoAccept_clearsMembershipAndMark`; `CoreInteractorTransientBarsTests.test_undoAcceptedSuggestion_backInSuggestions`; `.test_undoAfterRollover_leavesActiveSprint`; `.test_undoAfterExpiry_staysExpired` |
| AC-24 | No bulk method or action | Review checklist; `PlanningViewModelTests.test_display_hasNoBulkAction` |
| AC-25 | `PlanningTotalPolicy` next mode | `PlanningTotalPolicyTests.nextMode_countsAddedAcceptedCarried_noLimit`; `PlanningViewModelTests.test_totalText_nextSprint6h_noWarning`; `.test_totalText_openEnded_plus` |
| AC-26 | `isSuggested` rule 2 | `PlanningSuggestionPolicyTests.expired_notListed`; `CoreInteractorSprintPlanningTests.test_midnightExpiry_suggestionLeaves` |
| AC-27 | `PlanningEntryPolicy`, `PlanningWindowPolicy` this mode | `PlanningWindowPolicyTests.thisMode_sprint2Day1And2_fromToday`; `CoreInteractorSprintPlanningTests.test_accept_thisMode_inActiveSprint`; `.test_thisMode_day2ToDay3_emitsEnded`; UI `test_planThisSprint_day1Sprint2` |
| AC-28 | One ViewModel and stream per mode, any entry | `PlanningViewModelTests.test_sameModeSameDisplay_regardlessOfEntry`; `CoreInteractorSprintPlanningTests.test_onRequestNextMode_beforeCheckDay_works` |
| AC-29 | No planning code at onboarding | `CoreInteractorOnboardingTests.test_start_noCardNoBars` (SP); `CoreInteractorSprintPlanningTests.test_freshInstall_nextSprintSuggestionsEmpty` |
| AC-30 | No create method or action; `.noTasks` copy | Review checklist; `PlanningViewModelTests.test_noTasks_closeOnly_message` |
| AC-31 | `contains` includes `lastDay` | `PlanningSuggestionPolicyTests.deadlineOnLastDay_listed` (both modes) |
| AC-32 | Card title and start rule: SC; count from `nextSprintSuggestions` | `CoreInteractorSprintPlanningTests.test_nextSprintSuggestions_countMatchesPlanningList`; SC `WrapUpCardPolicyTests.titleRule_unfinished_wrap_onlySuggestions_plan` |
| AC-33 | Check day: SC `NinetyPercentPolicy`; planning on request any day | `CoreInteractorSprintPlanningTests.test_onRequestNextMode_beforeCheckDay_works`; SC `NinetyPercentPolicyTests` |
| AC-34 | Next mode `firstDay = next.start` | `PlanningSuggestionPolicyTests.nextMode_deadlineInCurrentSprint_notListed` |
| AC-35 | Card memory: SC; reopening from any entry | SC card rule tests; `CoreInteractorSprintPlanningTests.test_reopenAfterClose_sameTarget_sameSuggestions` |
| AC-36 | This-mode window + rules + ordering | `PlanningSuggestionPolicyTests.thisMode_fromTodayToLastDay_firmFirst`; `CoreInteractorSprintPlanningTests.test_thisMode_listsTasksDueInActiveSprint` |
| AC-37 | `window.slot == .thisSprint` -> picker `fixedSlot` | `PlanningViewModelTests.test_pickerSlot_thisMode_isThisSprint`; UI `test_planThisSprint_addOther_inThisSprint` |
| AC-38 | `window(for: .planThisSprint)` nil in sprint 1 and from day 3 | `PlanningWindowPolicyTests.thisMode_sprint1_nil`; `.thisMode_day3_nil`; `CoreInteractorSprintPlanningTests.test_thisModeOpenedLate_emitsEnded`; `PlanningEntryPolicyTests` (SP) |
| AC-39 | `PlanningTotalPolicy` counts `.nextSprint` only | `PlanningTotalPolicyTests.nextMode_excludesThisSprintUndecided`; `CoreInteractorSprintPlanningTests.test_afterRollover_carriedTasksInPlannedSprintTotal` |
| AC-40 | Card: SC; live count | `CoreInteractorSprintPlanningTests.test_deadlineEditedIntoNextSprint_countRises`; SC card rule tests |
| AC-41 | `.allHandled`; count 0 for the compact card (SC) | `PlanningViewModelTests.test_allHandled_showsDone`; `CoreInteractorSprintPlanningTests.test_allSkippedOrAccepted_countZero_hasHandled` |
| AC-42 | `showUndo` with BT timing; Add, Skip call `recordDataChange()` | `CoreInteractorSprintPlanningTests.test_accept_showsUndo_withATWindow`; `.test_withAT_nextAcceptOrSkip_endsEarlierToast`; `TransientBarTimingPolicyTests` (BT) |
| AC-43 | Stream on `dayUpdates`; `.ended` on mode change | `CoreInteractorSprintPlanningTests.test_dayChange_reEvaluatesSuggestions`; `.test_rollover_nextMode_emitsEnded`; `PlanningViewModelTests.test_ended_closesFlow` |
| AC-44 | Close, Back, picker push and reads never call `recordDataChange()` | `CoreInteractorSprintPlanningTests.test_withAT_streamAndEnded_doNotEndToast`; SC `CoreInteractorWrapUpFlowTests.test_withAT_closeFlow_doesNotEndToast`; `CoreInteractorDataChangeTests.test_withAT_readsAndSubscriptions_doNotEndToasts` (BT) |
| AC-45 | `.skippedSuggestion`, `undoSkip`, `undoSkippedSuggestion`; timeout leaves the key | `PlanningDecisionPolicyTests.undoSkip_removesKey_nilWhenAbsent`; `CoreInteractorTransientBarsTests.test_undoSkippedSuggestion_backInSuggestions_cardCountsAgain`; `.test_skipToastTimesOut_staysSkipped`; UI `test_skipAndUndo_backInList` |
| AC-46 | `PlanningTotalPolicy` this mode incl. `.doneInThisSprint` | `PlanningTotalPolicyTests.thisMode_includesDone_equalsSprintEffortSummaryTotal`; `PlanningViewModelTests.test_totalText_thisSprint9h` |
| AC-47 | Only Skip writes `skipped`; nothing on close or sprint end | `CoreInteractorSprintPlanningTests.test_untouchedThenClose_countUnchanged_listedOnReopen`; `.test_untouchedThenRollover_noSkipRecorded_thisModeListsIfQualifies` |

---

## 13. Changes to other TSDs

Applied by their owners already (no longer requested): BT `planningMemory` and record fields, `.acceptedSuggestion` dispatch, "Added to …" copy; SP picker builder `onAdded` / `closeFlow` and `caption`, `PullCandidatePolicy` skipped row, `MySprintSheet.planning` replaced by `.wrapUp(WrapUpLaunch(rootStep: .planning(entry)))`, the two SP tests; SC card and container contract.

New requests (additive; each owner applies or rejects):

### BT TSD
1. **Payload titles.** `UndoPayload.acceptedSuggestion(taskID:, title: String, plannedSprintStart:, slot:)` and `.skippedSuggestion(taskID:, title: String, plannedSprintStart:)`. The overlay needs the title for "Skipped “Tax return”" (BT 8.5) and for the undo announcement (item 2). `UndoInvalidationPolicy` and `UndoGuardPolicy` are unaffected.
2. **Undo announcement.** After a successful undo of either suggestion payload, `TransientBarsViewModel` posts "Tax return, back in suggestions." (PL UX doc 4.7).
3. **5.4 step 3.** `.skippedSuggestion` dispatches to `undoSkippedSuggestion(taskID:plannedSprintStart:)` (5.4 here). Text only.

### SC TSD
1. **S-03b `onFlowClosed` is a no-op** (8.1 builder note, section 1 line naming `PlanningViewModel.leave()`): `leave()` no longer exists (AC-8, AC-47).
2. **Open point 7 is obsolete:** closing from S-03b no longer drops the suggestion count; the card goes compact by "Not now / flow closed" and keeps counting untouched suggestions.

### SP TSD
None. (Its follow-up 3 is met: `PlanningSnapshot.total` is `EffortTotal`.)

---

## 14. Open points and interpretations (no FSD text changed)

Answered by the decisions of 2026-12-28:
1. Closing planning does not skip: `leavePlanning`, `PlanningViewModel.leave()` and the S-03b close hook are removed; only Skip removes a suggestion (AC-8, AC-47).
2. The this-sprint total includes done tasks (AC-46; 6.4).
3. Skip shows an undo toast, using the BT `.skippedSuggestion` case (AC-7, AC-45; 5.4).
4. Tie-break after Firm/Soft is oldest created first, then id (6.2).
5. Deleting a bucket ends pending "Added to …" / "Skipped …" toasts of its tasks (BT AC-51; 5.4).
6. The former "a system close is not a user leave" point is obsolete: no close records anything.

Still interpretations, for the product owner if wanted:
1. **A suggestion added through the picker** carries no accepted mark. If that empties the list and nothing else was handled, the screen shows "Nothing due" rather than "All suggestions handled.". Copy only.
2. **Undo of an accepted task already marked done** in the active sprint (this-sprint mode) clears only the mark; taking a done task out of its sprint would hide it (BT AC-36). It is not listed again, because it is done.
3. **Undo announcement and the total.** The PL UX doc adds the new total after an Add's undo ("Next sprint: 1 hour."). The overlay cannot read the planning total, so it announces only "Tax return, back in suggestions."; the total stays readable in the summary heading. Adding the total would need the overlay to know planning state (an ADR case for the overlay ViewModel), so it is not built.

---

## 15. Fit with PATTERNS.md

- Layers: View -> `PlanningViewModel` -> `SprintPlanningInteractor` -> CoreInteractor -> Managers -> Services. Picker and container arrive as closures from App; the ViewModel knows only its protocol (PATTERNS 1, 7).
- `CoreInteractor.swift` unchanged; conformance in `+SprintPlanning`, shared logic in the private `+PlanningSupport`, each under about 200 lines (PATTERNS 3).
- No new model kind, no persistence change, no `@Query` (PATTERNS 4).
- Suggestions come from pure Policies with `today` passed in, surfaced through CoreInteractor and reused by the card, so V2 notifications can reuse them (PATTERNS 5).
- No Manager calls another; every planning write is one `TaskManager` call (PATTERNS 2).
- No third-party dependency, sync or notifications (PATTERNS 11, Deferred to V2).

Therefore no ADR.
