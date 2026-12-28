Status: Draft

# TSD: Sprint Planning

Sources: `docs/fsd/sprint-planning.md` (Approved, "PL"), `docs/arch/PATTERNS.md` (law), `docs/tsd/buckets-and-tasks.md` (Draft, "BT TSD"), `docs/tsd/sprints.md` (Draft, "SP TSD"; its section 12 changes to the BT TSD are assumed applied), `docs/design/ux/APP-FLOW.md` (Approved; S-02 item 3, S-03, S-03b, S-04, O-1, O-5, Global states, 4.3), `docs/DECISIONS.md`. For consistency only: `docs/fsd/sprint-check.md` ("SC"), `docs/design/ux/sprint-planning.md` (Draft, "PL UX doc").

This document says how V1 feature 3 is built: the planning window and its two modes, the suggestion rule, the planned sprint's total, Add (accept) with its undo, Skip, leaving planning, the planning variant of the Add tasks picker, and the planning half of the shared "Wrap up this sprint" card. Section 3 states who owns the card.

No ADR was needed: everything below fits PATTERNS.md (section 15). Changes to other TSDs are in section 13.

---

## 1. Scope

In scope:
- S-03b Sprint planning, next-sprint mode and this-sprint mode, from every entry (card, S-03a, More menu "Plan next sprint" / "Plan this sprint").
- The suggestion rule (PL 3.2), ordering, the total (PL AC-25, AC-39).
- Add, its "Added to next sprint" / "Added to this sprint" undo toast, Skip, and the skip memory.
- Leaving planning (PL 3.3 "leaving untouched counts as ignoring").
- The planning variant of S-04 (destination fixed).
- Closing S-03b when its mode for the day changes.
- The planning input to the card: "planning has something to show" and the suggestion count.

Owned by other TSDs and only called or reserved here:
- SP TSD: `PlanningEntryPolicy` (which mode applies today), `SprintWindowPolicy`, `SprintMembershipPolicy.pull`, `PullCandidatePolicy`, the S-04 picker and its builder, `ensureDayEvaluated()` / `currentSchedule()`, the stream-merge helper, `MySprintViewModel.planMenuTitle`.
- BT TSD: undo toasts, their timing and the data-change rule (`recordDataChange()`, `showUndo(_:)`), `SprintPlacementPolicy`, `TaskRowDisplayMapper`, `EffortPolicy`, O-5.
- Sprint check TSD (not yet written): the card itself, its memory and lifecycle, the check day, S-03 container and S-03a (section 3).

---

## 2. Domain entities (Domain/Entities, Foundation only)

All `struct` / `enum`, `Sendable`, `Hashable`. Reused unchanged: `TaskID`, `BucketID`, `CalendarDay` (with SP TSD `adding(days:)` and `days(to:)`), `Effort`, `Deadline`, `DeadlineKind`, `TaskStatus`, `SprintMembership`, `Bucket`, `Sprint` (with `length`), `SprintSchedule`, `SprintSlot`, `SprintPlacement`, `PlacedTask`, `PlanningEntry` (`.planNextSprint`, `.planThisSprint`; used here as the planning mode).

`Task` gains one field (section 13, BT 1):

```swift
/// What the user decided in planning, per planned sprint. Not a user-visible attribute.
struct PlanningMemory: Hashable, Sendable {
    var skipped: Set<CalendarDay>                    // planned sprint starts this task was skipped for (PL 3.3)
    var accepted: Set<CalendarDay>                   // planned sprint starts this task was added to from a suggestion
    static let empty = PlanningMemory(skipped: [], accepted: [])
}

struct Task {                                        // BT TSD fields unchanged, plus:
    var planningMemory: PlanningMemory               // default .empty
}
```

Sprints are back to back and never move backwards (SP TSD 6.1), so a sprint's start day identifies it. A skip "for that sprint" (PL 3.3) is a skip keyed by the planned sprint's start. A skip made in next-sprint planning for sprint 2 therefore also applies in this-sprint planning on days 1 and 2 of sprint 2, because it is the same sprint (PL UX doc 4.4).

Planning read models (built by CoreInteractor, returned by the feature protocol):

```swift
/// Identifies one planning screen: the mode and the sprint being planned. Fixed while the screen is open.
struct PlanningTarget: Hashable, Sendable {
    let mode: PlanningEntry
    let plannedSprintStart: CalendarDay
}

/// The dates being planned (PL 3.2).
struct PlanningWindow: Hashable, Sendable {
    let target: PlanningTarget
    let plannedSprint: Sprint
    let firstDay: CalendarDay                        // next mode: plannedSprint.start; this mode: today
    let lastDay: CalendarDay                         // plannedSprint.lastDay, inclusive (PL AC-31)
    let slot: SprintSlot                             // .nextSprint | .thisSprint: where Add and the picker put tasks
    func contains(_ day: CalendarDay) -> Bool        // firstDay <= day <= lastDay
}

struct PlanningTotal: Hashable, Sendable {
    let hours: Int
    let includesOpenEnded: Bool                      // a 10-point task is counted; DS-4 decides "+", as in My Sprint
}

struct PlanningSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let window: PlanningWindow
    let suggestions: [PlacedTask]                    // ordered (6.2); placement is always .none
    let total: PlanningTotal
    let hasHandledSuggestions: Bool                  // a task was added or skipped for this planned sprint
    let hasAnyTask: Bool                             // false: "No tasks yet" state (PL 3.6)
}

enum PlanningUpdate: Hashable, Sendable {
    case snapshot(PlanningSnapshot)
    case ended                                       // the mode for the day changed or the planned sprint moved; the screen closes
}
```

---

## 3. Card ownership: this TSD and the Sprint check TSD

The card ("Wrap up this sprint" / "Plan next sprint", full and compact, APP-FLOW 4.3) has one lifecycle shared by two features. Proposed split:

| Concern | Owner | What it is |
|---|---|---|
| The `WrapUpCard` type, title rule, full / compact state, the card memory ("a card exists for sprint X", "dismissed for sprint X") and its storage | Sprint check TSD | `WrapUpCardPolicy`, persisted through `SprintManager` (SP TSD 12, "Expected of TSDs not written yet") |
| The check day, `NinetyPercentPolicy` (PL AC-33, SC AC-38) | Sprint check TSD | Planning reads nothing from it: on request, planning is available any day |
| "Not now", closing S-03 marks dismissal, the card intents on `MySprintInteractor` | Sprint check TSD | |
| S-03 container (sheet, NavigationStack, Close on every step), the start rule, S-03a, closing S-03 when its sprint ends | Sprint check TSD | |
| "Planning has something to show" and the suggestion count shown in the card's detail | **This TSD** | `PlanningWindowPolicy.window(for: .planNextSprint, …)` + `PlanningSuggestionPolicy.suggestions`, exposed to the check TSD as the private helper `nextSprintSuggestions(tasks:buckets:schedule:today:)` (5.1) |
| S-03b content, its mode, total, Add / Skip / undo, leaving, the picker variant, closing S-03b on a mode change | **This TSD** | |
| Opening S-03b in the container: as the root (start rule 2, More menu) or pushed from S-03a | Shared | The container (check TSD) takes a root step; S-03b is built by `SprintPlanningBuilder` (section 7) and passed in as a closure from App |

Contract the check TSD relies on:
- The card's planning part is `nextSprintSuggestions(...).count`: the next-sprint suggestions by the rule in 6.2, skipped tasks excluded. It is pure and computed from the same streams the card already merges, so the card updates live (PL AC-40, AC-41, AC-43).
- Card "everything handled" (PL AC-41) = no unfinished task (check) and `count == 0` (this TSD).
- Planning never writes card state. Closing the sheet while S-03b is showing is a container close, so the container marks the dismissal (APP-FLOW S-03 "closing at any point counts as dismissal").
- The container calls a per-step `onFlowClosed` closure when the sheet closes by any means (Close, swipe down, Done, closing by itself). For S-03b this closure is `PlanningViewModel.leave()` (8.1). This is what makes "leaving" reliable even when the picker is on top.

There is never a card for this-sprint planning (PL AC-27, AC-38): the check TSD's card uses only the next-sprint window, and `PlanningEntryPolicy` is only a menu label.

---

## 4. Persistence models

`TaskRecord` (BT TSD) gains two fields (section 13, BT 1). CloudKit-compatible: defaulted, no relationship.

```swift
@Model final class TaskRecord {
    // BT TSD fields unchanged, plus:
    var planningSkippedDayKeys: [Int] = []           // yyyymmdd of planned sprint starts
    var planningAcceptedDayKeys: [Int] = []
}
```

Mapping in `SwiftDataTaskManager`: each list <-> `Set<CalendarDay>` by the BT TSD day-key rule. A key that fails to map is dropped and logged. Old keys are pruned by `PlanningDecisionPolicy` when planning writes the task (6.3); keys are never read for a sprint other than the planned one, so a stale key is harmless.

No new record and no new Manager. Because the memory is a field of `Task`, deleting a task removes its memory, and undoing the deletion restores it (BT `restore`).

---

## 5. Services, Managers, CoreInteractor

### 5.1 Services and Managers
No new Service or Manager. Used:
- `TaskManager` (BT TSD with SP TSD additions): `tasks()`, `taskUpdates()`, `task(_:)`, `update(_:)`, `update(_ tasks:)`, `replaceIfUnchanged(_:)`.
- `BucketManager`: `buckets()`, `bucketUpdates()`.
- `SprintManager`: `schedule()`, `scheduleUpdates()`. Planning never writes the schedule (PL AC-11, AC-13).
- `DayManager`: `today()`, `dayUpdates()`.
- `TransientBarManager` via the BT TSD helpers `recordDataChange()` and `showUndo(_:)`.

No Manager calls another. Each planning write is one `TaskManager` call, so it is atomic and needs no compensation.

### 5.2 CoreInteractor extensions

`CoreInteractor.swift` is unchanged (stored managers and `init` only).

| File | Conforms to | Responsibilities |
|---|---|---|
| `CoreInteractor+SprintPlanning.swift` | `SprintPlanningInteractor` | `planningUpdates(for:)`: merge task, bucket, schedule and day streams; build `PlanningSnapshot` or emit `.ended`. `acceptSuggestion`, `skipSuggestion`, `leavePlanning` (5.4). |
| `CoreInteractor+PlanningSupport.swift` (private helpers) | — | `planningWindow(for:schedule:today:)`; `planningSnapshot(target:tasks:buckets:schedule:today:)`; `nextSprintSuggestions(tasks:buckets:schedule:today:) -> [PlacedTask]` for the check TSD's card; `undoAcceptedSuggestion(taskID:plannedSprintStart:)`, called from the BT TSD's `undo(_:)` switch (section 13, BT 2). |

Each file stays under about 200 lines.

### 5.3 Data-change rule (BT TSD 5.2, APP-FLOW O-1)
- `acceptSuggestion` and `skipSuggestion` change data: after a successful write they call `recordDataChange()`. With VoiceOver or Switch Control running, they end live toasts (PL AC-42; APP-FLOW O-1 lists "adding to a sprint" and "skipping a suggestion").
- `leavePlanning` does **not** call `recordDataChange()`. Closing planning or going Back must not end a held toast (PL AC-44, APP-FLOW O-1 "opening or closing a sheet (including … planning)"). This holds even though leaving writes skip memory (5.4).
- The picker's Add is the SP TSD's `addToSprint(_:slot:)`, which already calls `recordDataChange()`.
- Reading, subscribing and `.ended` never touch toasts.

### 5.4 Orchestrations

**Snapshot stream** `planningUpdates(for mode:)` (PL AC-18, AC-19, AC-43):
1. Merge `taskUpdates()`, `bucketUpdates()`, `scheduleUpdates()`, `dayUpdates()` with the SP TSD's hand-written merge helper. Drop equal consecutive values.
2. On each combination, skip it unless `schedule.evaluatedThrough >= today` (SP TSD 5.4 snapshot gating).
3. On the first usable combination, fix `target` from `PlanningWindowPolicy.window(for: mode, …)`. If that is nil (for example "Plan this sprint" opened in the second after day 2 ended), emit `.ended` and finish.
4. Afterwards, if `window(for: mode, …)?.target != target`, emit `.ended` and finish. This covers day 2 to day 3 in this-sprint mode, and the rollover in next-sprint mode (APP-FLOW S-03b "if the mode for the day changes … the sheet closes").
5. Otherwise emit `.snapshot(planningSnapshot(...))`:
   - `suggestions` from `PlanningSuggestionPolicy.suggestions`;
   - `total` from `PlanningTotalPolicy`, over `SprintPlacementPolicy` placements;
   - `hasHandledSuggestions` and `hasAnyTask` from `PlanningSuggestionPolicy`.

**Accept** `acceptSuggestion(_ taskID:, for target:)` (PL AC-6, AC-17, AC-23):
1. `schedule = currentSchedule()` (runs `ensureDayEvaluated()` first, SP TSD 5.4).
2. `window = PlanningWindowPolicy.window(for: target.mode, schedule:, today:)`. If it is nil or its target differs, throw `PlanningError.planningEnded`.
3. Load the task (missing: `TaskActionError.taskNotFound`). If `!PlanningSuggestionPolicy.isSuggested(task, window:, bucketIDs:)`, throw `PlanningError.noLongerSuggested`. This guard covers deleted, expired, already added elsewhere, deadline moved out, and skipped.
4. `SprintMembershipPolicy.pull(task, placement: .none, slot: window.slot, schedule:)`. The result is `.updated(t)` by construction; any `TaskActionError` is rethrown.
5. `t = PlanningDecisionPolicy.markAccepted(t, plannedSprintStart: window.plannedSprint.start, currentSprintStart: schedule.currentSprint.start)`.
6. `taskManager.update(t)`, then `recordDataChange()`, then `showUndo(.acceptedSuggestion(taskID:, plannedSprintStart:, slot: window.slot))`.

Title, effort, deadline and bucket are untouched (PL AC-6; `pull` keeps them, SP AC-14).

**Undo accept** `undoAcceptedSuggestion` (PL AC-23; APP-FLOW O-1 "Day change"):
1. Called by the BT TSD's `undo(_:)` after it has read the payload and called `recordDataChange()`.
2. `ensureDayEvaluated()`, then load the task. If it is gone, nothing happens.
3. `PlanningDecisionPolicy.undoAccept(task, plannedSprintStart:)`. If it returns nil, nothing happens. Otherwise `taskManager.update`, then dismiss the bar.
4. The task is back in no sprint, with no accepted mark and no skip mark. So it is listed as a suggestion again if it is still eligible, while the sheet is open or after it closed.
5. The undo is targeted at the planned sprint, not the screen, so it works after the sheet closed and after a rollover. In that case the next-sprint task is now in the active sprint (same start day), and undo takes it out of the active sprint: "leaves the sprint it was accepted into".
6. A task that expired meanwhile already has no membership, so undo only clears the mark and the task stays in Expired.

**Skip** `skipSuggestion(_ taskID:, for target:)` (PL AC-7, AC-20):
1. Steps 1 to 3 as for Accept.
2. `t = PlanningDecisionPolicy.markSkipped(task, plannedSprintStart:, currentSprintStart:)`.
3. `taskManager.update(t)`, then `recordDataChange()`. No toast (APP-FLOW S-03b; PL UX doc PF-1 is a proposal, not applied).

No user-visible attribute changes (PL AC-7): `PlanningMemory` is not shown anywhere and does not affect placement, ordering, expiry or rollover.

**Leave** `leavePlanning(_ target:)` (PL 3.3 "Leaving suggestions untouched counts as ignoring them", AC-8; APP-FLOW S-03b "Leaving with suggestions untouched counts as skipping them; nothing is added"):
1. `schedule = sprintManager.schedule()`. Use the stored schedule as is: no evaluation and no user-facing error.
2. If `PlanningWindowPolicy.window(for: target.mode, …)?.target != target`, return. The screen closed because time moved on, not because the user left, so nothing is recorded.
3. For every task currently suggested for `target`, build a `TaskReplacement(expected: task, updated: markSkipped(task, …))`.
4. Write them with `taskManager.replaceIfUnchanged(_:)` in one save. A task changed in the same moment, for example by an Add still in flight, is skipped, so leaving never overwrites a user action (SP TSD 9.3 technique).
5. Do not call `recordDataChange()` (5.3).
6. Failure is logged, not shown: "Dismissing planning shows no error or warning" (PL 3.5, AC-12). The cost of a lost write is that the untouched suggestions are listed again next time.
7. Nothing is added, and membership, status and attributes are untouched (PL AC-8, AC-11).

See section 14, point 1: the PL UX doc (Draft) proposes a different reading (PF-3). If the product owner accepts PF-3, `leavePlanning` and its call sites are removed and nothing else changes.

**Add other tasks** (PL AC-9, AC-10, AC-37): no planning code path. PlanningView pushes the SP TSD picker built with `fixedSlot: snapshot.window.slot`. Its `addToSprint(_:slot:)` puts the tasks in the next sprint or the active sprint. `PullCandidatePolicy` excludes every task already in a sprint and includes skipped tasks (PL AC-20). A suggestion added through the picker leaves the suggestion list because it is now in a sprint.

---

## 6. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them. Time arrives as `today: CalendarDay`.

### 6.1 `PlanningWindowPolicy` (PL 3.1, 3.2; AC-27, AC-36, AC-38)
- `window(for mode: PlanningEntry, schedule: SprintSchedule, today: CalendarDay) -> PlanningWindow?`
- The mode must be the one that applies today: if `PlanningEntryPolicy.entry(schedule:, today:) != mode`, return nil.
  - So "Plan this sprint" is nil in sprint 1 and from day 3 on (AC-38).
  - "Plan next sprint" is nil on days 1 and 2 of a sprint after the first, where the menu offers "Plan this sprint" instead (PL 3.1).
- `.planNextSprint`:
  - `plannedSprint = SprintWindowPolicy.nextSprint(of: schedule)`, with the next length, which may be a new length (SP AC-7);
  - `firstDay = plannedSprint.start`, `lastDay = plannedSprint.lastDay`, `slot = .nextSprint`.
- `.planThisSprint`:
  - `plannedSprint = schedule.currentSprint`;
  - `firstDay = today`, `lastDay = plannedSprint.lastDay`, `slot = .thisSprint`.
- `target = PlanningTarget(mode:, plannedSprintStart: plannedSprint.start)`.

### 6.2 `PlanningSuggestionPolicy` (PL 3.2; AC-1 to AC-4, AC-10, AC-22, AC-26, AC-31, AC-34, AC-36)

`isSuggested(_ task: Task, window: PlanningWindow, bucketIDs: Set<BucketID>) -> Bool` is true only when all of these hold:
1. `task.status == .open` (AC-4);
2. `task.expiredOn == nil` (AC-26);
3. `task.sprintMembership == nil`: not in any sprint, so carried, accepted and current-sprint tasks are excluded (AC-10);
4. `task.deadline` is `.firm(d)` or `.soft(d)`, never `.someday` (AC-3);
5. `window.contains(d)`, the last day included (AC-1, AC-2, AC-31). In next-sprint mode, days inside the current sprint are before `firstDay`, so they are excluded (AC-34). In this-sprint mode the window runs from today (AC-36);
6. `!task.planningMemory.skipped.contains(window.plannedSprint.start)` (PL 3.3, AC-20);
7. `bucketIDs.contains(task.bucketID)` (defensive, as BT TSD 3).

`suggestions(tasks: [Task], buckets: [Bucket], window: PlanningWindow) -> [PlacedTask]` returns the suggested tasks with placement `.none` and their bucket name, ordered by:
1. deadline day, ascending;
2. Firm before Soft on the same day (AC-22, DECISIONS 2026-12-28);
3. `createdAt`, ascending;
4. `id`, for determinism.

There is no count limit (PL 3.2).

`hasHandledSuggestions(tasks:, window:) -> Bool`: true if any task has `window.plannedSprint.start` in `planningMemory.skipped` or `.accepted`. This chooses between the "All suggestions handled." and "Nothing due" states (APP-FLOW S-03b states).

`hasAnyTask(placed: [PlacedTask]) -> Bool`: true if any placement is other than `.completed`. That covers open tasks (expired included), tasks in a sprint, and Done-section tasks (PL 3.6 "no tasks at all").

### 6.3 `PlanningDecisionPolicy` (PL 3.3, AC-7, AC-20, AC-23)
- `markAccepted(_ task:, plannedSprintStart:, currentSprintStart:) -> Task`: inserts `plannedSprintStart` into `accepted`, then prunes.
- `markSkipped(_ task:, plannedSprintStart:, currentSprintStart:) -> Task`: inserts it into `skipped`, then prunes. Nothing else changes.
- `undoAccept(_ task:, plannedSprintStart:) -> Task?` removes `plannedSprintStart` from `accepted`, and:
  - if the task is open and `sprintMembership?.sprintStart == plannedSprintStart`, sets `sprintMembership = nil`, which also stores `carriedCount = 0` (SP TSD 3);
  - otherwise leaves membership as it is: the user or a rollover has moved the task since, or it is done in that sprint;
  - returns nil if nothing changed.
- Prune: drops keys earlier than `currentSprintStart` from both sets. Those sprints can never be planned again.

### 6.4 `PlanningTotalPolicy` (PL 3.2, AC-25, AC-39)
- `total(placed: [PlacedTask], mode: PlanningEntry) -> PlanningTotal`.
- `.planNextSprint`: sum of `EffortPolicy.hours(for:)` over placement `.nextSprint`. Those are the tasks already in the next sprint: added, accepted or carried. This is the same number as the S-02 "Next sprint" header (`SprintEffortPolicy.hours(of:)`). Unfinished tasks of the active sprint with no decision are `.thisSprint`, so they are not counted. After rollover they become the planned sprint's tasks and are counted (AC-39).
- `.planThisSprint`: sum over `.thisSprint` and `.doneInThisSprint`. This equals `SprintEffortSummary.totalHours` ("of 18h"), following APP-FLOW S-03b "counts the tasks in the active sprint". Whether done tasks are included is section 14, point 2.
- `includesOpenEnded` is true if any counted task has 10 points.
- No limit, no warning.

### 6.5 Reused
`PlanningEntryPolicy`, `SprintWindowPolicy`, `SprintMembershipPolicy`, `PullCandidatePolicy` (SP TSD); `SprintPlacementPolicy`, `EffortPolicy`, `TransientBarTimingPolicy` (BT TSD). All unchanged.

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
    func leavePlanning(_ target: PlanningTarget) async
        // never throws; failures are logged
}
```

The protocol has no bulk accept (PL AC-24) and no create method (PL AC-30). The folder follows PATTERNS 6: planning is the V1 suggestion feature (PATTERNS 5).

Builder (PATTERNS 7):

```swift
SprintPlanningBuilder(
    interactor: SprintPlanningInteractor,
    mode: PlanningEntry,
    pickerBuilder: (SprintSlot) -> AnyView,              // App: AddTasksPickerBuilder(interactor: core, fixedSlot: slot, …)
    closeFlow: () -> Void                                 // from the S-03 container (check TSD)
)
```

App passes the one `CoreInteractor`. The S-03 container (check TSD) receives the built S-03b view as its root step or its push destination. `PlanningViewModel` sees only `SprintPlanningInteractor`.

---

## 8. ViewModel, state and display models

### 8.1 `PlanningViewModel` (Features/Suggestions, `@MainActor @Observable final class`)
- `init(interactor: SprintPlanningInteractor, mode: PlanningEntry)`.
- `state: State` = `.loading` | `.loaded(PlanningDisplay)` | `.ended`. When `.ended`, the View calls `closeFlow()` with no message (APP-FLOW S-03b, PL UX doc 3.3).
- `target: PlanningTarget?`, set from the first snapshot.
- `inFlight: Set<TaskID>`: while a task's Add or Skip is saving, its two buttons are disabled, so a double tap cannot add twice.
- `isPickerPresented: Bool`.
- `alert: SaveErrorAlert?`: the O-5 action variant "Nothing was changed. Try again.", with a retry closure that repeats the same call (PL AC-21).
- `announcement: String?` (8.3).
- Rows leave the list only through the stream. On failure the row stays, and every earlier choice is already saved (PL AC-21).

Intents:
- `start()`: the View's `.task`; follows `planningUpdates(for: mode)`.
- `add(_ id:)` -> `acceptSuggestion`.
- `skip(_ id:)` -> `skipSuggestion`.
- `addOtherTasks()` -> `isPickerPresented = true`.
- `pickerDidAdd(count:)`: queues the picker announcement for the next snapshot.
- `done()` -> `closeFlow()`.
- `leave()`: idempotent per ViewModel. If `target` is set, it calls `leavePlanning(target)`. It is called by:
  - the container's `onFlowClosed` (Close, swipe down, Done, closing by itself);
  - the View's `.onDisappear` when `isPickerPresented == false`, which is Back to S-03a.

  Pushing the picker therefore never counts as leaving.

Error mapping:
- `PersistenceError` -> `alert`.
- `PlanningError.noLongerSuggested`, `PlanningError.planningEnded`, `TaskActionError.taskNotFound`: ignored silently, because the stream already shows the truth (SP TSD 9.2).

### 8.2 Display models

```swift
struct PlanningDisplay: Hashable {
    let title: String                                // "Plan next sprint" | "Plan this sprint"
    let summary: PlanningSummaryDisplay?             // nil in the "No tasks yet" state
    let sectionHeader: String                        // "Due in the next sprint" | "Due in this sprint"
    let content: PlanningContentDisplay
    let showsAddOtherTasks: Bool                     // false only in .noTasks
    let pickerSlot: SprintSlot                       // window.slot, passed to pickerBuilder
}

struct PlanningSummaryDisplay: Hashable {
    let rangeText: String                            // "Sun 13 Jan – Sat 26 Jan" | "Today – Sat 26 Jan"
    let totalText: String                            // "Next sprint: 6h" | "This sprint: 6h"; zero reads "…: 0h"
    let accessibilityLabel: String                   // "Sunday 13 January to Saturday 26 January. Next sprint: 6 hours."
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
    let metaText: String                             // "4h · Firm · Due Wed 16 Jan · Work" (PL AC-5)
    let firmLabel: String?                           // "Firm" or nil
    let accessibilityLabel: String                   // "Tax return. 4 hours, Firm, due Wednesday 16 January. Work."
    let addLabel: String                             // "Add, Tax return"
    let skipLabel: String                            // "Skip, Tax return"
    let addHint: String                              // "Adds to the next sprint" | "Adds to this sprint"
    let isBusy: Bool                                 // id in inFlight
}
```

The content is chosen from the snapshot, in this order:
1. `!hasAnyTask` -> `.noTasks`;
2. otherwise, `suggestions` not empty -> `.suggestions`;
3. otherwise, `hasHandledSuggestions` -> `.allHandled`;
4. otherwise -> `.nothingDue`.

`.nothingDue` also covers "every task due in the planned sprint is already in a sprint" (PL 3.6) and the on-request case with nothing due (PL AC-14).

Formatting:
- Effort, type, date and Firm label come from the BT TSD's `TaskRowDisplayMapper`, with the `.picker` context (no badge, no done button). `PlanningViewModel` joins them into `metaText` and adds the button labels. The "Firm" text matches every other list (BT AC-26).
- Dates come from the SP TSD's `DayFormatter`.
- The total follows DS-4 through `includesOpenEnded`, exactly as the My Sprint header does.

### 8.3 Announcements (PL UX doc 4.7, Draft; no FSD behavior)
- After a successful Add, on the next snapshot: "Tax return, added to next sprint. Next sprint: 10h. Undo available." This is the single announcement for that toast (section 13, BT 3).
- After Skip: "Tax return, skipped."
- After a picker Add, on the next snapshot: "3 tasks added to next sprint. Next sprint: 13h."
- Live changes not caused by the user post a layout change, never an announcement.

### 8.4 No new type for the picker
The picker is the SP TSD's `AddTasksPickerViewModel` with `fixedSlot` set. Section 13 (SP 1, SP 2) adds its caption, a `closeFlow` hook and the `onAdded` callback.

---

## 9. Error handling

### 9.1 Types (Domain/Entities)

```swift
enum PlanningError: Error, Equatable {
    case planningEnded          // the target's window no longer applies (mode or sprint changed)
    case noLongerSuggested      // the task stopped being a suggestion before the write
}
```

Reused: `PersistenceError` and `TaskActionError` (BT TSD with SP TSD cases), and `UndoError` (BT TSD).

### 9.2 Surfacing
- Accept, Skip or Undo fails to save (`PersistenceError`): O-5 action variant, "Try Again" repeats the call. Managers roll back, so nothing half-applied stays. Earlier choices are separate saves and stay (PL AC-21).
- `PlanningError` and `taskNotFound`: silent. The row has already left, or is leaving, through the stream.
- `leavePlanning` failure: logged only (PL 3.5, AC-12).
- Stream read failures: keep the last good snapshot and log it (BT TSD 9.2).
- Undo after the toast is gone: `UndoError.noLongerAvailable`, handled by the BT TSD (silent).

### 9.3 Races
- **Accept or Skip and the day evaluation.** Both run `ensureDayEvaluated()` first, then use plain `update` after a fresh read. The latest user action wins (SP TSD 9.3).
- **Leave versus an in-flight Add.** `leavePlanning` uses `replaceIfUnchanged`, so it can never undo a membership the Add just wrote.
- **Picker Add in the second after midnight.** The sheet closes on `.ended`. A picker Add already in flight at that moment resolves its slot against the new schedule (`currentSchedule()`). This is accepted: the task lands in a sprint the user can see, and it can be sent back.

---

## 10. Flows not built here
- Onboarding creates no card, no planning offer and no extra view (PL AC-29; SP TSD 5.5 "Start first sprint"). Planning adds nothing to onboarding.
- No notification and no permission (PL AC-16): planning uses no system API besides SwiftData through Managers.
- No network (PL AC-15): no networking import anywhere in this feature.

---

## 11. Testing approach (PATTERNS 10)

- **Policies**, table-driven, `Tests/Domain/Policies/`:
  - `PlanningWindowPolicyTests`: every length, sprint 1 versus later, days 1, 2, 3, the check day and the last day, a pending length change;
  - `PlanningSuggestionPolicyTests`;
  - `PlanningDecisionPolicyTests`;
  - `PlanningTotalPolicyTests`.
- **CoreInteractor**: `CoreInteractorSprintPlanningTests` and additions to `CoreInteractorTransientBarsTests`, with `FakeTaskManager`, `FakeBucketManager`, `FakeSprintManager`, `FakeTransientBarManager`, `FakeDayManager`. Conflict tests make `replaceIfUnchanged` report a skipped ID.
- **ViewModel**: `PlanningViewModelTests` with `FakeSprintPlanningInteractor`. Formatting is pinned to en_GB.
- **Manager**: `SwiftDataTaskManagerTests` additions (planning memory mapping, relaunch on an on-disk temporary store).
- **XCUITest**: `SprintPlanningUITests`, with a fixed clock and an in-memory store via launch arguments as in the BT TSD. Covers:
  - add a suggestion and undo it;
  - skip;
  - add other tasks;
  - "Plan this sprint" on day 1 of sprint 2;
  - closing planning and relaunching.

---

## 12. Acceptance criteria coverage

| AC | Type(s) that implement it | Test(s) that cover it |
|---|---|---|
| AC-1 | `PlanningSuggestionPolicy.isSuggested` / `suggestions`, `PlanningWindowPolicy` (next) | `PlanningSuggestionPolicyTests.firmAndSoftInsideNextSprint_listed`; `CoreInteractorSprintPlanningTests.test_nextMode_snapshotListsEligibleTasks` |
| AC-2 | `PlanningWindow.contains` (`lastDay` inclusive, nothing after) | `PlanningSuggestionPolicyTests` rows: day after the last day, before the first day, far future -> not listed |
| AC-3 | `isSuggested` rule 4 | `PlanningSuggestionPolicyTests.someday_neverListed` |
| AC-4 | `isSuggested` rule 1 | `PlanningSuggestionPolicyTests.done_notListed` |
| AC-5 | `SuggestionRowDisplay` via `TaskRowDisplayMapper` | `PlanningViewModelTests.test_row_titleEffortTypeDateBucket_firmLabel`; `.test_softRow_noFirmLabel` |
| AC-6 | `acceptSuggestion`: `SprintMembershipPolicy.pull(.nextSprint)` + `markAccepted` | `CoreInteractorSprintPlanningTests.test_accept_nextMode_inNextSprint_attributesKept`; `.test_accept_mySprintSnapshotListsUnderNextSprint`; UI `SprintPlanningUITests.test_addSuggestion_appearsUnderNextSprint` |
| AC-7 | `skipSuggestion`, `PlanningDecisionPolicy.markSkipped` | `PlanningDecisionPolicyTests.markSkipped_changesOnlyMemory`; `CoreInteractorSprintPlanningTests.test_skip_noMembership_userFieldsUnchanged_notListedAgain` |
| AC-8 | `leavePlanning` (marks only, never membership); no accept by default | `CoreInteractorSprintPlanningTests.test_leave_untouched_noTaskAdded`; `PlanningViewModelTests.test_close_callsLeave_neverAccept` |
| AC-9 | `PlanningWindow.slot` -> `pickerBuilder(slot)`; SP `addToSprint(_:slot:)` | `PlanningViewModelTests.test_pickerSlot_nextMode_isNextSprint`; `CoreInteractorAddTasksPickerTests.test_addSeveral_fixedNextSlot_inNextSprint` (SP); UI `SprintPlanningUITests.test_addOtherTasks_somedayTask_inNextSprint` |
| AC-10 | `isSuggested` rule 3; `PullCandidatePolicy` excludes members; `pull` `.unchanged` | `PlanningSuggestionPolicyTests.inAnySprint_orCarried_notListed`; `CoreInteractorSprintPlanningTests.test_acceptTaskAlreadyInSprint_throwsNoLongerSuggested_noDuplicate`; `PullCandidatePolicyTests.excludesTasksInAnySprint` (SP) |
| AC-11 | Planning never writes the schedule; `leavePlanning` touches only `planningMemory` | `CoreInteractorSprintPlanningTests.test_leaveThenRollover_onSchedule_userFieldsUnchanged`; `CoreInteractorDayEvaluationTests.test_rollover_ignoresPlanningMemory` (new, SP suite) |
| AC-12 | `leavePlanning` never throws or alerts; card dismissal: check TSD | `CoreInteractorSprintPlanningTests.test_leaveFails_logged_noError`; `PlanningViewModelTests.test_leave_noAlert`; card stays: check TSD rule tests |
| AC-13 | Planning is optional: nothing in the day evaluation or My Sprint depends on it | `CoreInteractorMySprintTests.test_noPlanningEver_rolloverNormal_pullStillWorks` (new, SP suite) |
| AC-14 | Content order (8.2) `.nothingDue` with Add other tasks; card absent: check TSD with `nextSprintSuggestions` count 0 | `PlanningViewModelTests.test_noSuggestions_nothingHandled_showsNothingDue_withAddOther`; `CoreInteractorSprintPlanningTests.test_nextSprintSuggestions_emptyWhenNothingDue` |
| AC-15 | No networking import or entitlement | Review checklist; UI `SprintPlanningUITests` run with no network client |
| AC-16 | No permission API, no usage-description keys | Review checklist; UI suite asserts no system alert |
| AC-17 | `SwiftDataTaskManager` (membership and planning memory) | `SwiftDataTaskManagerTests.test_acceptedMembershipAndPlanningMemory_surviveContainerRecreation`; UI `SprintPlanningUITests.test_addThenRelaunch_stillInSprint` |
| AC-18 | `planningUpdates` re-evaluates on `taskUpdates` | `CoreInteractorSprintPlanningTests.test_suggestionDeleted_leavesSnapshot`; `.test_deadlineMovedOut_leavesSnapshot` |
| AC-19 | No code clears membership on a deadline edit (BT `updateTask` keeps it) | `CoreInteractorSprintPlanningTests.test_acceptedThenDeadlineMovedOut_staysInSprintAndTotal` |
| AC-20 | `pull` ignores `planningMemory`; `isSuggested` rule 6 keeps it unsuggested | `CoreInteractorSprintPlanningTests.test_skipped_pulledByPicker_added_sendBack_stillNotSuggested`; `PullCandidatePolicyTests.includesSkippedTasks` (new) |
| AC-21 | `PlanningViewModel.alert` with retry; one save per choice; Manager rollback | `PlanningViewModelTests.test_acceptFails_alert_rowStays_retrySucceeds`; `.test_skipFails_earlierChoicesKept`; `SwiftDataTaskManagerTests.test_failedSave_rollsBack` (BT) |
| AC-22 | `PlanningSuggestionPolicy.suggestions` ordering | `PlanningSuggestionPolicyTests.order_byDate_firmBeforeSoft_thenCreated` |
| AC-23 | `UndoPayload.acceptedSuggestion`, `PlanningDecisionPolicy.undoAccept`, `undoAcceptedSuggestion` | `PlanningDecisionPolicyTests.undoAccept_clearsMembershipAndMark`; `CoreInteractorTransientBarsTests.test_undoAcceptedSuggestion_backInSuggestions`; `.test_undoAfterRollover_leavesActiveSprint`; `.test_undoAfterExpiry_staysExpired` |
| AC-24 | `SprintPlanningInteractor` has no bulk method; `PlanningDisplay` has no "Add all" | Review checklist; `PlanningViewModelTests.test_display_hasNoBulkAction` |
| AC-25 | `PlanningTotalPolicy` (`.nextSprint` placements, carried included) | `PlanningTotalPolicyTests.nextMode_countsAddedAcceptedCarried_noLimit`; `PlanningViewModelTests.test_totalText_nextSprint6h_noWarning` |
| AC-26 | `isSuggested` rule 2 | `PlanningSuggestionPolicyTests.expired_notListed`; `CoreInteractorSprintPlanningTests.test_midnightExpiry_suggestionLeaves` |
| AC-27 | `PlanningEntryPolicy` + `PlanningWindowPolicy` (`.planThisSprint`, slot `.thisSprint`) | `PlanningWindowPolicyTests.thisMode_sprint2Day1And2_currentSprintFromToday`; `CoreInteractorSprintPlanningTests.test_accept_thisMode_inActiveSprint`; `.test_thisMode_day2ToDay3_emitsEnded`; UI `SprintPlanningUITests.test_planThisSprint_day1Sprint2` |
| AC-28 | One ViewModel and stream per mode, whatever the entry | `PlanningViewModelTests.test_sameModeSameDisplay_regardlessOfEntry`; `CoreInteractorSprintPlanningTests.test_onRequestNextMode_beforeCheckDay_works` |
| AC-29 | No planning code runs at onboarding; `startFirstSprint` creates nothing (SP) | `CoreInteractorOnboardingTests.test_start_noCardNoBars` (SP); `CoreInteractorSprintPlanningTests.test_freshInstall_nextSprintSuggestionsEmpty` |
| AC-30 | No create method in the protocol; no create action in `PlanningDisplay`; `.noTasks` copy | Review checklist; `PlanningViewModelTests.test_noTasks_closeOnly_message` |
| AC-31 | `PlanningWindow.contains` includes `lastDay` | `PlanningSuggestionPolicyTests.deadlineOnLastDay_listed` (both modes) |
| AC-32 | Card title and start rule: check TSD; planning count from `nextSprintSuggestions` | `CoreInteractorSprintPlanningTests.test_nextSprintSuggestions_countMatchesPlanningList`; card title rule tests in the check TSD |
| AC-33 | Check day: check TSD (`NinetyPercentPolicy`); planning on request any day | `CoreInteractorSprintPlanningTests.test_onRequestNextMode_beforeCheckDay_works`; `NinetyPercentPolicyTests` (check TSD) |
| AC-34 | `PlanningWindow.firstDay = next.start` in next mode | `PlanningSuggestionPolicyTests.nextMode_deadlineInCurrentSprint_notListed` |
| AC-35 | Card memory: check TSD; reopening planning works from any entry (AC-28) | Card rule tests in the check TSD; `CoreInteractorSprintPlanningTests.test_reopenAfterLeave_sameTarget_works` |
| AC-36 | `PlanningWindowPolicy` (this mode: today to lastDay) + suggestion rules + ordering | `PlanningSuggestionPolicyTests.thisMode_fromTodayToLastDay_firmFirst`; `CoreInteractorSprintPlanningTests.test_thisMode_listsTasksDueInActiveSprint` |
| AC-37 | `window.slot == .thisSprint` -> picker `fixedSlot` | `PlanningViewModelTests.test_pickerSlot_thisMode_isThisSprint`; UI `SprintPlanningUITests.test_planThisSprint_addOther_inThisSprint` |
| AC-38 | `PlanningEntryPolicy`; `window(for: .planThisSprint)` nil in sprint 1 and from day 3 | `PlanningWindowPolicyTests.thisMode_sprint1_nil`; `.thisMode_day3_nil`; `CoreInteractorSprintPlanningTests.test_thisModeOpenedLate_emitsEnded`; `PlanningEntryPolicyTests` (SP) |
| AC-39 | `PlanningTotalPolicy` counts `.nextSprint` only; rollover makes carried tasks members | `PlanningTotalPolicyTests.nextMode_excludesThisSprintUndecided`; `CoreInteractorSprintPlanningTests.test_afterRollover_carriedTasksInPlannedSprintTotal` |
| AC-40 | Card appearance: check TSD; live count from `nextSprintSuggestions` | `CoreInteractorSprintPlanningTests.test_deadlineEditedIntoNextSprint_countRises`; card rule tests in the check TSD |
| AC-41 | `.allHandled` content; card compact: check TSD with count 0 | `PlanningViewModelTests.test_allHandled_showsDone`; `CoreInteractorSprintPlanningTests.test_allSkippedOrAccepted_countZero_hasHandled` |
| AC-42 | `showUndo` uses `TransientBarTimingPolicy` (BT); accept and skip call `recordDataChange()` | `CoreInteractorSprintPlanningTests.test_accept_showsUndo_withATWindow`; `.test_withAT_nextAccept_endsEarlierToast`; `TransientBarTimingPolicyTests` (BT) |
| AC-43 | `planningUpdates` listens to `dayUpdates` (SP `DayManager` triggers); `.ended` on a mode change | `CoreInteractorSprintPlanningTests.test_dayChange_reEvaluatesSuggestions`; `.test_rollover_nextMode_emitsEnded`; `PlanningViewModelTests.test_ended_closesFlow` |
| AC-44 | `leavePlanning` and stream reads never call `recordDataChange()` | `CoreInteractorSprintPlanningTests.test_withAT_leavePlanning_doesNotEndToast`; `.test_withAT_skipEndsToast`; `CoreInteractorDataChangeTests.test_withAT_readsAndSubscriptions_doNotEndToasts` (BT) |

---

## 13. Changes to other TSDs

Not edited here; the owner of each TSD applies or rejects them. All are additive.

### Buckets and Tasks TSD (`docs/tsd/buckets-and-tasks.md`)
1. **`Task.planningMemory: PlanningMemory`**, default `.empty`. `TaskRecord` gains `planningSkippedDayKeys: [Int] = []` and `planningAcceptedDayKeys: [Int] = []`, mapped by the existing day-key rule (section 4). Task creation sets `.empty`. `updateTask` keeps the stored value, as it does for membership.
2. **`UndoPayload.acceptedSuggestion(taskID: TaskID, plannedSprintStart: CalendarDay, slot: SprintSlot)`**. `CoreInteractor+TransientBars.undo(_:)` dispatches this case to `undoAcceptedSuggestion(taskID:plannedSprintStart:)` (5.4), after its usual payload read and `recordDataChange()`.
3. **`TransientBarsViewModel`**: the toast copy for the new case is "Added to next sprint" / "Added to this sprint" (APP-FLOW O-1). `UndoToastDisplay.accessibilityAnnouncement` is nil for it, because the planning screen posts one combined announcement (8.3). If the reviewer prefers the overlay to announce, only this flag changes.

### Sprints TSD (`docs/tsd/sprints.md`)
1. **`AddTasksPickerBuilder`** gains `onAdded: ((Int) -> Void)?` and `closeFlow: (() -> Void)?`. Both are nil from My Sprint.
   - With a fixed slot, `AddTasksPickerViewModel` adds `caption`: "Adds to the next sprint" / "Adds to this sprint" (APP-FLOW S-04).
   - Back acts as Cancel; "Close" calls `closeFlow`.
2. **`PullCandidatePolicy`**: no rule change. Add a test row stating that skipped tasks are included (PL AC-20).
3. **`MySprintSheet.planning(PlanningEntry)`**: App builds it as the S-03 container (check TSD) with S-03b as its root, so Close, swipe and dismissal behave the same from the More menu and from the card (APP-FLOW S-03 "From the More menu, the same sheet opens directly on S-03b").
4. **New tests in SP suites**, named in section 12: `CoreInteractorDayEvaluationTests.test_rollover_ignoresPlanningMemory`, `CoreInteractorMySprintTests.test_noPlanningEver_rolloverNormal_pullStillWorks`.

### Expected of the Sprint check TSD (not yet written)
- Owns the card as in section 3. It consumes `nextSprintSuggestions(tasks:buckets:schedule:today:)` for the planning part of the card.
- The S-03 container takes a root step (S-03a or S-03b) and calls each hosted step's `onFlowClosed` when the sheet closes by any means. It provides `closeFlow` to steps.
- The start rule's "planning has suggestions" uses the same count.

---

## 14. Open points and interpretations (no FSD text changed)

1. **Leaving untouched counts as skipping.**
   - PL 3.3 says "Leaving suggestions untouched counts as ignoring them", and that an ignored task is not suggested again for that sprint. APP-FLOW S-03b (Approved) says "counts as skipping them". This design follows those approved texts: leaving records a skip for every listed suggestion (5.4 Leave).
   - Consequence: after the first Close, the card's planning count is 0 and reopening shows "All suggestions handled.". Those tasks can still be added through "Add other tasks", the My Sprint picker or My Buckets.
   - The PL UX doc (Draft) PF-3 proposes the opposite reading ("not added" only). This is a product owner decision; if PF-3 is accepted, `leavePlanning`, `PlanningViewModel.leave()` and the container's `onFlowClosed` hook for S-03b are removed. Nothing else changes.
2. **This-sprint total.** APP-FLOW says it "counts the tasks in the active sprint". This design includes Done-section tasks, so it matches My Sprint's "of 18h" (PL UX doc PF-2, Draft). Excluding them changes only `PlanningTotalPolicy`.
3. **A suggestion added through the picker** carries no accepted mark. If that empties the list and nothing else was handled, the screen shows "Nothing due" rather than "All suggestions handled.". Only the copy differs.
4. **Undo of an accepted task that was marked done** in the active sprint (this-sprint mode) clears only the mark. Taking a done task out of its sprint would make it vanish (BT AC-36).
5. **Tie-break after Firm/Soft** is creation date, then id, for a stable order (PL UX doc 4.2). The FSD defines only date and Firm first.
6. **A system close is not a user leave.** Leaving is not recorded when the sheet closes by itself at a mode change or sprint end (5.4 Leave step 2). It is also not recorded if the app is terminated while planning is open.
7. **No undo for Skip** (PL UX doc PF-1, Draft): not built. Adding it would be one new `UndoPayload` case that removes the skip key.

---

## 15. Fit with PATTERNS.md

- **Layers**: View -> `PlanningViewModel` -> `SprintPlanningInteractor` -> CoreInteractor -> Managers -> Services. The picker and the container come in as closures from App, so the ViewModel knows only its own protocol (PATTERNS 1, 7).
- **CoreInteractor.swift** is unchanged. The conformance is in `CoreInteractor+SprintPlanning.swift`, and shared logic is in the private helper extension `+PlanningSupport`, each under about 200 lines (PATTERNS 3).
- **Model kinds**: no new model kind. `PlanningMemory` is a domain value on `Task`; the persistence fields are defaulted and CloudKit-compatible; there is no `@Query` (PATTERNS 4).
- **Policies**: the planning suggestion is produced by pure Policies with `today` passed in. It is surfaced through CoreInteractor, and the card reuses the same helper, so a V2 notification can reuse it too (PATTERNS 5).
- **Managers**: no Manager calls another. Every planning write is one `TaskManager` call (PATTERNS 2).
- **Dependencies, sync, notifications**: no third-party dependency, no sync, no notifications (PATTERNS 11, Deferred to V2).

Therefore no ADR.
