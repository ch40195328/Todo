Status: Draft

# TSD: Sprint Check

Sources: `docs/fsd/sprint-check.md` (Approved, "SC", AC-1 to AC-50), `docs/arch/PATTERNS.md` (law), `docs/DECISIONS.md` (2026-12-28, in particular "UX specs: choices DP, DS, PL-D, SC-D, DX", "FSD changes from the UX specs and TSDs", "Technical points accepted"), `docs/tsd/buckets-and-tasks.md` ("BT TSD"), `docs/tsd/sprints.md` ("SP TSD"), `docs/tsd/sprint-planning.md` ("PL TSD"), `docs/design/ux/APP-FLOW.md` (Approved; S-02 item 3, S-03, S-03a, O-1, O-5, Global states, 4.3, 4.5). For consistency: `docs/tsd/expired-bucket.md` ("EX TSD"), `docs/design/ux/sprint-check.md` ("SC UX doc"), `docs/design/ux/sprint-planning.md` ("PL UX doc", sections 2 and 3 for the card and container). All TSDs are Draft.

This document says how V1 feature 4 is built: the check day, the "Wrap up this sprint" card (both titles, full and compact, memory, lifecycle, "Not now"), the S-03 container and its start rule, S-03a with its three choices, the carried count rules, and how undecided tasks are rolled over (by the SP TSD's `SprintRolloverPolicy`, unchanged).

AC IDs without a prefix are SC ACs. No ADR was needed (section 14). Changes to other TSDs are in section 13.

---

## 1. Scope

In scope:
- `NinetyPercentPolicy` (PATTERNS 5): the check day and the check period.
- The card: `WrapUpCard`, the title rule, full and compact states, the card memory and its storage, when a card exists, "Not now".
- The S-03 container: one sheet, one NavigationStack, a root step, "Close" on every step, closing counts as dismissal, closing by itself when its sprint ends.
- The start rule (APP-FLOW S-03).
- S-03a: the list, its order, the three choices (Done, Carry to next sprint, Send back to bucket), states, live updates, save errors.
- Carried count rules across every action that touches the count.
- Rollover of undecided tasks: which rule does it, and why no extra state is needed.

Owned by other TSDs and only called here:
- SP TSD: `SprintRolloverPolicy`, `SprintMembershipPolicy.sendBack` / `markNotDone` / `pull`, `SprintWindowPolicy`, `evaluateDay()`, `ensureDayEvaluated()`, `currentSchedule()`, `MySprintViewModel` (renders the card), `MySprintSheet.wrapUp(WrapUpLaunch)`, `DayManager`, `SprintManager` (incl. the card memory methods of section 5), the stream-merge helper, `DayFormatter`, `EffortTotal` / `EffortTextFormatter`.
- PL TSD: S-03b, `SprintPlanningBuilder.makeHostedStep()` (its `onFlowClosed` is a no-op), `nextSprintSuggestions(tasks:buckets:schedule:today:)`, the Skip undo.
- BT TSD: `TaskCompletionPolicy`, `SprintPlacementPolicy`, `TaskOrderingPolicy.deadlineOrderFirmFirst`, `TaskRowDisplayMapper` (`.sprintCheck` context), `recordDataChange()`, undo toasts, `UndoInvalidationPolicy`, O-5 `SaveErrorAlert`.
- EX TSD: `ExpiryPolicy.expire` (contract in SP TSD 6.8).

---

## 2. Domain entities (Domain/Entities, Foundation only)

All `struct` / `enum`, `Sendable`, `Hashable`. Reused unchanged: `TaskID`, `CalendarDay`, `Task`, `SprintMembership` (its `carriedCount` rules are owned here, 7.5), `Sprint` (with `length`), `SprintSchedule`, `SprintPlacement`, `PlacedTask`, `PlanningEntry`.

```swift
/// The three choices in S-03a (SC 3.3). The order is the display order.
enum SprintCheckChoice: Hashable, Sendable, CaseIterable {
    case done
    case carryToNextSprint
    case sendBackToBucket
}

/// A step that the S-03 container can host.
enum WrapUpStep: Hashable, Sendable {
    case sprintCheck                         // S-03a
    case planning(PlanningEntry)             // S-03b, in that mode
}

/// What the app remembers about the card of one sprint. Persisted by SprintManager.
/// A value for a sprint other than the current one is stale and is treated as "no memory".
struct WrapUpCardMemory: Hashable, Sendable {
    let sprintStart: CalendarDay             // its existence means "a card exists for this sprint"
    var isCompact: Bool                      // true after "Not now", closing S-03, or "nothing left to show"; never goes back to false
}

enum WrapUpCardTitle: Hashable, Sendable { case wrapUpThisSprint, planNextSprint }
enum WrapUpCardPresentation: Hashable, Sendable { case full, compact }

/// The card as My Sprint shows it. Fills SP TSD MySprintSnapshot.wrapUpCard.
struct WrapUpCard: Hashable, Sendable {
    let sprintStart: CalendarDay
    let title: WrapUpCardTitle
    let presentation: WrapUpCardPresentation
    let unfinishedCount: Int                 // undecided tasks of the active sprint (SprintCheckPolicy)
    let suggestionCount: Int                 // nextSprintSuggestions(...).count (PL TSD 3)
    let startStep: WrapUpStep                // start rule (7.4), evaluated on the same data
    var isNothingLeft: Bool { unfinishedCount == 0 && suggestionCount == 0 }
}

/// Output of WrapUpCardPolicy: what to show and what (if anything) to remember.
struct WrapUpCardEvaluation: Hashable, Sendable {
    let card: WrapUpCard?
    let memoryToRecord: WrapUpCardMemory?    // nil: the stored memory is already right
}

/// What S-03a lists.
struct SprintCheckSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let sprintStart: CalendarDay
    let items: [PlacedTask]                  // undecided tasks, ordered (7.2); placement always .thisSprint
}

enum SprintCheckUpdate: Hashable, Sendable {
    case snapshot(SprintCheckSnapshot)
    case ended                               // the sprint is no longer current, or the check period no longer applies
}

enum WrapUpFlowStatus: Hashable, Sendable {
    case open
    case ended                               // the sprint the flow is about has ended; the sheet closes by itself
}
```

There is no "decision" entity. A task's decision is its placement (7.5): done in this sprint, in the next sprint, or in no sprint. An undecided task is one whose placement is `.thisSprint` and that is open. Un-doing a done task (AC-34) makes it undecided again with no bookkeeping, and the rollover needs nothing from this feature.

---

## 3. Ownership split with the PL TSD

As PL TSD 3: this TSD owns `WrapUpCard`, the title rule, full and compact, the card memory, the check day, "Not now", the S-03 container, the start rule and S-03a. PL owns the suggestion count and S-03b.

1. **The memory records "compact", not only "dismissed".** APP-FLOW 4.3 and PL UX doc 2.4: the card goes compact when nothing is left to show and never returns to full for that sprint. So "nothing left to show" is remembered too, as `isCompact = true`; a dismissal also sets it.
2. **Hosting.** Each step is a `WrapUpHostedStep` (a view and an `onFlowClosed` closure) from its builder (8.1). In V1 both steps return a no-op `onFlowClosed`: the check records nothing on close, and closing planning skips nothing (PL AC-8, AC-47; decided 2026-12-28). The hook stays so the container contract and the PL builder signature are uniform.
3. **The planning input.** `suggestionCount = nextSprintSuggestions(tasks:buckets:schedule:today:).count`, computed from the same merged streams, so the card updates live. Untouched suggestions keep counting after planning or the flow is closed; only an explicit Skip (or an Add) removes one, and an Undo of a Skip counts it again. "Everything handled" = `unfinishedCount == 0 && suggestionCount == 0`. Planning never writes card state.

---

## 4. Persistence models (Data/Persistence, visible only to Managers)

One record, owned by `SwiftDataSprintManager`. CloudKit-compatible per PATTERNS 4: defaulted fields, no `@Attribute(.unique)`, no relationship.

```swift
/// One row per device store. Absent until a card first exists.
@Model final class WrapUpCardRecord {
    var sprintStartDayKey: Int? = nil            // yyyymmdd (BT TSD day-key rule)
    var isCompact: Bool = false
}
```

Mapping:
- No record, or `sprintStartDayKey == nil` -> `nil` memory.
- More than one record (defensive): the latest `sprintStartDayKey` wins; the others are deleted on the next write.
- Never cleared at rollover. A memory for an earlier sprint is ignored by `WrapUpCardPolicy` and replaced the next time a card exists. No card history (SC 5).

Kept apart from `SprintScheduleRecord` so card writes never conflict with the schedule compare-and-set (SP TSD 3).

`TaskRecord` is unchanged: `sprintStartDayKey`, `carriedCount` and `doneDayKey` hold every choice. Writing a nil membership writes `carriedCount = 0` (SP TSD 3); send back and expiry rely on this (AC-40, AC-50).

---

## 5. Services and Managers

No new Service or Manager. `SprintManager` carries the card memory (applied in SP TSD 4.3):

```swift
func wrapUpCardMemory() async throws -> WrapUpCardMemory?
func wrapUpCardMemoryUpdates() -> AsyncStream<WrapUpCardMemory?>       // current value, then after every write
func setWrapUpCardMemory(_ memory: WrapUpCardMemory) async throws       // user actions: "Not now", closing S-03; latest wins
func replaceWrapUpCardMemory(expected: WrapUpCardMemory?, with updated: WrapUpCardMemory) async throws -> Bool
    // compare-and-set for the card recorder (6.4); false when the stored value != expected
```

A failed save rolls back and throws `PersistenceError.saveFailed`; each write saves once.

Used unchanged: `TaskManager` (`taskUpdates()`, `task(_:)`, `update(_:)`), `BucketManager` (`bucketUpdates()`), `SprintManager` (`schedule()`, `scheduleUpdates()`), `DayManager` (`today()`, `dayUpdates()`), `TransientBarManager` via `recordDataChange()`.

No Manager calls another. Every check write is one `TaskManager.update` or one `SprintManager` card write.

---

## 6. CoreInteractor

`CoreInteractor.swift` is unchanged (stored managers and `init` only, PATTERNS 3).

### 6.1 Extensions

| File | Conforms to | Responsibilities |
|---|---|---|
| `CoreInteractor+SprintCheck.swift` | `SprintCheckInteractor` | `sprintCheckUpdates(for:)` (6.7); `applyChoice(_:to:for:)` (6.5). |
| `CoreInteractor+WrapUpFlow.swift` | `WrapUpFlowInteractor` | `wrapUpFlowUpdates(for:)`, `closeWrapUpFlow(for:)` (6.6). |
| `CoreInteractor+WrapUpCard.swift` (private helpers) | — | `wrapUpCardEvaluation(tasks:buckets:schedule:memory:today:)` (6.3); `markWrapUpCardCompact(sprintStart:)`; `recordWrapUpCardIfNeeded(...)`. Used by `+MySprint`, `+WrapUpFlow`, `+AppLaunch`. |
| `CoreInteractor+MySprint.swift` (SP, extended) | `MySprintInteractor` | `MySprintSnapshot.wrapUpCard` from `wrapUpCardEvaluation(...).card`; merges `wrapUpCardMemoryUpdates()`; `dismissWrapUpCard(for:)` (6.6). |
| `CoreInteractor+AppLaunch.swift` (BT / SP, extended) | `AppLaunchInteractor` | `observeWrapUpCard()`, the card recorder (6.4). |

Each file stays under about 200 lines.

### 6.2 Data-change rule (BT TSD 5.2, APP-FLOW O-1)

- `applyChoice` changes task data: after a successful write it calls `recordDataChange()`, so with VoiceOver or Switch Control running it ends held toasts (AC-45, AC-48).
- `applyChoice` never calls `showUndo(_:)`: no toast for any choice (AC-36).
- `dismissWrapUpCard`, `closeWrapUpFlow` and the recorder do not call `recordDataChange()` (card memory is not task, bucket or sprint data; SP TSD 5.2). Leaving the check never ends a held toast (AC-48).
- Reads, subscriptions and `.ended` never touch toasts.
- Bucket deletion (BT `deleteBucket`) ends the pending undo toasts of its tasks through `UndoInvalidationPolicy.barsEndedByBucketDeletion`. The check builds nothing for it: such a task cannot return through its own toast; the bucket's Undo restores it with its membership, and an unfinished one is listed again (6.7).

### 6.3 Card evaluation (private helper, pure composition)

`wrapUpCardEvaluation(tasks:buckets:schedule:memory:today:) -> WrapUpCardEvaluation`:
1. `placed` = tasks with `SprintPlacementPolicy` against `schedule.currentSprint` and bucket names.
2. `unfinishedCount = SprintCheckPolicy.undecided(placed).count`.
3. `suggestionCount = nextSprintSuggestions(tasks:buckets:schedule:today:).count`.
4. `WrapUpCardPolicy.evaluate(currentSprint:, today:, memory:, unfinishedCount:, suggestionCount:)`.

Every caller passes the same inputs, so My Sprint, the recorder and the dismissal agree.

### 6.4 Card recorder `observeWrapUpCard()` (SC 3.1; AC-43, AC-44, AC-46)

The card is recorded whichever tab is shown, even if My Sprint is never opened (decided, "Technical points accepted"). `RootViewModel.start()` runs it with `observeDayChanges()` (SP TSD 5.3):
1. Merge `taskUpdates()`, `bucketUpdates()`, `scheduleUpdates()`, `wrapUpCardMemoryUpdates()`, `dayUpdates()`. Skip a nil schedule or `evaluatedThrough < today` (SP snapshot gating).
2. `evaluation = wrapUpCardEvaluation(...)`.
3. If `evaluation.memoryToRecord` is non-nil and differs from `memory`: `replaceWrapUpCardMemory(expected: memory, with:)`. `false` means a user action won; the memory stream re-emits and the loop evaluates again.
4. Failures are logged and retried on the next emission. Never calls `recordDataChange()`, never writes a task.

It writes exactly two transitions: "a card now exists, full" and "full with nothing left, now compact". Triggers include an unfinished task added, a deadline edited or extended into the next sprint, an Undo of a deletion or of a Skip, and a date evaluation. All other transitions are user actions (6.6).

### 6.5 Apply a choice `applyChoice(_ choice:, to taskID:, for sprintStart:)` (SC 3.3; AC-5, AC-6, AC-9, AC-10, AC-12, AC-19, AC-29, AC-36)

1. `schedule = currentSchedule()` (runs `ensureDayEvaluated()`), so a choice in the second after midnight on the last day is judged against the new sprint.
2. If `schedule.currentSprint.start != sprintStart` or `!NinetyPercentPolicy.isInCheckPeriod(schedule.currentSprint, today:)`: throw `SprintCheckError.checkNotAvailable` (AC-2, AC-35).
3. Load the task (missing: `TaskActionError.taskNotFound`); `placement = SprintPlacementPolicy.placement(task, currentSprint:)`.
4. If `!SprintCheckPolicy.isUndecided(task, placement:)`: throw `SprintCheckError.noLongerUndecided` (done, sent back, carried, deleted or expired meanwhile).
5. Updated task, by choice:
   - `.done`: `TaskCompletionPolicy.complete(task, placement: .thisSprint, today:)` (BT 6.8): `.done(today)`, membership kept, lands in Done; `offersUndo` false. Same rule as marking done anywhere.
   - `.carryToNextSprint`: `SprintCarryPolicy.carry(task, placement:, schedule:)` (7.3).
   - `.sendBackToBucket`: SP `SprintMembershipPolicy.sendBack(task:, placement:)`.
6. `taskManager.update(updated)` (one task, one save) -> `recordDataChange()`. No toast.

Title, effort, deadline and bucket never change (AC-19, AC-37). No other task is written (AC-10).

### 6.6 Card and flow intents

**"Not now"** `dismissWrapUpCard(for sprintStart:)` (AC-14, AC-41):
1. `schedule = currentSchedule()`. If `currentSprint.start != sprintStart`, return.
2. If `wrapUpCardEvaluation(...).card == nil`, return.
3. `markWrapUpCardCompact(sprintStart:)` = `setWrapUpCardMemory(WrapUpCardMemory(sprintStart:, isCompact: true))`; a plain set, so the dismissal always wins over the recorder.
4. Throws `PersistenceError` (O-5 in My Sprint; the card stays full).

**Closing S-03** `closeWrapUpFlow(for sprintStart:)` (APP-FLOW S-03; AC-13), from any entry, including the More menu:
1. Read `sprintManager.schedule()` as stored. If nil, `evaluatedThrough < today`, or `currentSprint.start != sprintStart`: return (the sprint may be ending).
2. If the evaluation has a card (recorded, or existing by the rule but not yet recorded): `markWrapUpCardCompact(sprintStart:)`.
3. Never throws; failures are logged; no warning (AC-13).
4. Before the check day, or on days 1 and 2, no card exists, so nothing is written. Closing decides nothing about any task or suggestion.

**Flow status** `wrapUpFlowUpdates(for sprintStart:)`: merges `scheduleUpdates()` and `dayUpdates()` with gating; emits `.open`, then `.ended` and finishes once `currentSprint.start != sprintStart` (APP-FLOW S-03, 4.5 step 7).

### 6.7 Check snapshot `sprintCheckUpdates(for sprintStart:)` (AC-3, AC-16 to AC-18, AC-31 to AC-33, AC-42, AC-45)

1. Merge `taskUpdates()`, `bucketUpdates()`, `scheduleUpdates()`, `dayUpdates()`; gate as in 6.4; drop equal consecutive values.
2. If `currentSprint.start != sprintStart` or the check period no longer applies: emit `.ended` and finish.
3. Otherwise `placed` -> `SprintCheckPolicy.undecided` -> `TaskOrderingPolicy.deadlineOrderFirmFirst` -> `.snapshot`.

Rebuilt on every task change: edits show current values and positions (AC-18); deleted tasks and tasks of a deleted bucket leave (AC-17); tasks restored by a task or bucket Undo come back (AC-42, AC-45); tasks done elsewhere leave (AC-16); expired tasks leave (AC-31); new or un-done unfinished tasks appear (AC-33, AC-34).

### 6.8 Rollover of undecided tasks (SC 3.4; AC-7, AC-27, AC-35, AC-49, AC-50)

The check adds nothing to the day evaluation. SP `SprintRolloverPolicy.normalize` (SP TSD 6.2) already gives the check's outcome, because "undecided" is "placement `.thisSprint`":
- An undecided task of the ended sprint has `sprintStart <= previousSprintStart`: carried, `carriedCount += 1`, status unchanged; once however many sprints passed (AC-27, AC-35).
- A task carried in the check has `sprintStart == current.start` after a normal rollover: untouched, keeps its count (AC-7).
- A task that sat in a passed Next sprint section has `sprintStart > previousSprintStart`: moved to `current.start` with no new carry and its count kept, so "Carried once" stays "Carried once" (AC-35, AC-49).
- Expiry runs first (EX TSD 5.3): an expired task has left the sprint with count 0, is not carried, and shows no mark if it returns to a sprint later (AC-50).
- The ended sprint's card memory is stale, so the card is gone (AC-41). An open S-03 closes on `.ended` (6.6).

No change to `SprintRolloverPolicy`; its tests gain the rows in section 11.

---

## 7. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them. Time arrives as `today: CalendarDay`.

### 7.1 `NinetyPercentPolicy` (SC 3.1; AC-25, AC-38)
- `checkDayNumber(for length: SprintLength) -> Int` = `min((9 * days + 9) / 10, days - 1)`, `days = length.days` (integer ceil(0.9 × days)). 7 -> 6, 14 -> 13, 21 -> 19, 28 -> 26.
- `checkDay(of sprint: Sprint) -> CalendarDay` = `sprint.start.adding(days: checkDayNumber(for: sprint.length) - 1)`; uses `sprint.length`, never `schedule.nextLength` (AC-25).
- `isInCheckPeriod(_ sprint: Sprint, today: CalendarDay) -> Bool` = `checkDay(of: sprint) <= today && today <= sprint.lastDay`; begins at local midnight because days are whole `CalendarDay`s.
- Invariant: `checkDayNumber < days` for every allowed length (AC-38).

### 7.2 `SprintCheckPolicy` (SC 3.2; AC-3, AC-31, AC-32)
- `isUndecided(_ task: Task, placement: SprintPlacement) -> Bool`: `placement == .thisSprint && task.status == .open && task.expiredOn == nil` (the last test is defensive; expiry clears membership).
- `undecided(_ placed: [PlacedTask]) -> [PlacedTask]`: never done, Next sprint, no-sprint or expired tasks (AC-3, AC-31).
- Order (decided, AC-32): CoreInteractor applies BT `TaskOrderingPolicy.deadlineOrderFirmFirst`: deadline day ascending, Someday last; same day Firm before Soft; then oldest created first (`createdAt`); then `id`. The same rule orders planning suggestions and the Expired list.

### 7.3 `SprintCarryPolicy` (SC 3.3; AC-6, AC-19, AC-29)
- `carry(_ task: Task, placement: SprintPlacement, schedule: SprintSchedule) -> Result<Task, SprintCheckError>`.
- `.thisSprint` and open -> `sprintMembership = SprintMembership(sprintStart: schedule.currentSprint.nextSprintStart, carriedCount: old + 1)`. Bucket, effort, deadline, title, `planningMemory` unchanged.
- Anything else -> `.noLongerUndecided`. No limit, no flag for repeated carries (AC-29).
- The only way to move a task from this sprint to the next; `SprintMembershipPolicy.pull` still rejects it elsewhere (SP AC-44).

### 7.4 `WrapUpCardPolicy` (SC 3.1; AC-1, AC-14, AC-15, AC-33, AC-39, AC-41, AC-43, AC-44)
- `evaluate(currentSprint: Sprint, today: CalendarDay, memory: WrapUpCardMemory?, unfinishedCount: Int, suggestionCount: Int) -> WrapUpCardEvaluation`.
- `inPeriod = NinetyPercentPolicy.isInCheckPeriod(currentSprint, today:)`; `current = memory` if `memory?.sprintStart == currentSprint.start`, else nil; `something = unfinishedCount > 0 || suggestionCount > 0`.

| inPeriod | current memory | something | card | memoryToRecord |
|---|---|---|---|---|
| no | any | any | nil | nil |
| yes | none | yes | full | `(start, isCompact: false)` (AC-1, AC-43) |
| yes | none | no | nil | nil (AC-15) |
| yes | full | yes | full | nil |
| yes | full | no | compact | `(start, isCompact: true)` (AC-44) |
| yes | compact | any | compact | nil (AC-14, AC-33, AC-41) |

- Title rule: `unfinishedCount > 0` -> `.wrapUpThisSprint`; else `suggestionCount > 0` -> `.planNextSprint`; else `.wrapUpThisSprint` (AC-39; APP-FLOW 4.3).
- Start rule: `startStep(unfinishedCount:, suggestionCount:) -> WrapUpStep`: `unfinishedCount > 0` -> `.sprintCheck`; else `suggestionCount > 0` -> `.planning(.planNextSprint)`; else `.sprintCheck` ("Nothing left to decide.").
- Compact never returns to full for that sprint; arrivals change only counts and title (AC-33).
- The check day is never day 1 or 2, so a card never appears for this-sprint planning (PL AC-27, AC-38).

### 7.5 Carried count rules (SC 3.3, 3.4, 3.5; AC-6, AC-7, AC-29, AC-35, AC-40, AC-49, AC-50)

| Event | Count | Where |
|---|---|---|
| Carry in the check | +1 | `SprintCarryPolicy` |
| Sprint ends, task undecided | +1 | SP `SprintRolloverPolicy` |
| Missed sprints, task undecided | +1 once | SP `SprintRolloverPolicy` |
| Task moves in from a passed Next sprint section | kept (AC-49) | SP `SprintRolloverPolicy` (`sprintStart > previous`) |
| Next sprint task at a normal rollover | kept | no rule applies |
| Send back to bucket (check, This or Next sprint section) | 0 | nil membership writes 0 (SP TSD 3) |
| Expires while in a sprint | 0 (AC-50) | `ExpiryPolicy` clears membership; nil writes 0 |
| Added to a sprint (picker, O-3, offer, planning) | starts at 0 | SP `SprintMembershipPolicy.pull` |
| Done, un-done, edited | unchanged | membership kept |
| Deleted (task or bucket), then Undo | restored | the restored `Task` value (BT) |

Display (SC-D3): "Carried once" / "Carried 2 times" via BT `TaskRowDisplayMapper.carriedText`, shown only in the `.mySprint` and `.sprintCheck` contexts; nil in My Buckets, the picker, planning, the editor and Expired. Count 0 shows nothing (AC-40, AC-50).

### 7.6 Reused, unchanged
`TaskCompletionPolicy`, `SprintPlacementPolicy`, `TaskOrderingPolicy`, `EffortPolicy`, `UndoInvalidationPolicy` (BT); `SprintMembershipPolicy`, `SprintRolloverPolicy`, `SprintWindowPolicy`, `PlanningEntryPolicy` (SP); `ExpiryPolicy` (EX); `PlanningWindowPolicy`, `PlanningSuggestionPolicy` through `nextSprintSuggestions` (PL).

---

## 8. Feature interactor protocols (exact signatures)

All `@MainActor`, in `Features/Sprint/` (or `Features/App/`), domain types only. Streams emit the current value on subscription, then on every relevant change, equal consecutive values dropped.

```swift
// Features/Sprint/SprintCheckInteractor.swift  (S-03a)
@MainActor
protocol SprintCheckInteractor {
    func sprintCheckUpdates(for sprintStart: CalendarDay) -> AsyncStream<SprintCheckUpdate>
        // finishes after .ended
    func applyChoice(_ choice: SprintCheckChoice, to taskID: TaskID, for sprintStart: CalendarDay) async throws
        // throws SprintCheckError, TaskActionError, PersistenceError
}

// Features/Sprint/WrapUpFlowInteractor.swift  (S-03 container)
@MainActor
protocol WrapUpFlowInteractor {
    func wrapUpFlowUpdates(for sprintStart: CalendarDay) -> AsyncStream<WrapUpFlowStatus>
        // .open, then .ended once that sprint is no longer current; finishes after .ended
    func closeWrapUpFlow(for sprintStart: CalendarDay) async
        // the user closed the sheet; marks the card compact if one exists; never throws
}

// Features/Sprint/MySprintInteractor.swift  (SP TSD protocol; member owned here)
@MainActor
protocol MySprintInteractor {
    // ... SP TSD members ...
    func dismissWrapUpCard(for sprintStart: CalendarDay) async throws     // "Not now"; throws PersistenceError; not a data change
}

// Features/App/AppLaunchInteractor.swift  (BT / SP TSD protocol; member owned here)
@MainActor
protocol AppLaunchInteractor {
    // ... BT, SP and EX TSD members ...
    func observeWrapUpCard() async                                       // card recorder; runs until cancelled
}
```

No edit, delete, bulk or create method (AC-37; SC 3.3 "no shortcuts"). The card is the only entry to the check (AC-2).

### 8.1 Builders (PATTERNS 7)

```swift
// Features/Sprint/WrapUpFlowBuilder.swift
struct WrapUpLaunch: Hashable, Identifiable {          // MySprintSheet.wrapUp(WrapUpLaunch) (SP TSD 8.3)
    let sprintStart: CalendarDay
    let rootStep: WrapUpStep
    var id: Self { self }
}

struct WrapUpFlowActions {
    let closeFlow: @MainActor () -> Void               // user close (Close, Done); same path as swipe down
    let pushPlanningNextSprint: @MainActor () -> Void  // S-03a "Next: plan next sprint" and "Plan next sprint"
}

struct WrapUpHostedStep {
    let view: AnyView
    let onFlowClosed: @MainActor () -> Void           // called once when the sheet closes by any means; no-op for both V1 steps
}

WrapUpFlowBuilder(
    interactor: WrapUpFlowInteractor,
    launch: WrapUpLaunch,
    stepBuilder: @MainActor (WrapUpStep, WrapUpFlowActions) -> WrapUpHostedStep,
    dismissSheet: @MainActor () -> Void                // MySprintView clears its sheet item
)

// Features/Sprint/SprintCheckBuilder.swift
SprintCheckBuilder(
    interactor: SprintCheckInteractor,
    sprintStart: CalendarDay,
    actions: WrapUpFlowActions
).makeHostedStep() -> WrapUpHostedStep                 // onFlowClosed: no-op
```

App builds `stepBuilder`:
- `.sprintCheck` -> `SprintCheckBuilder(interactor: core, sprintStart: launch.sprintStart, actions:).makeHostedStep()`;
- `.planning(mode)` -> PL TSD 7: `SprintPlanningBuilder(interactor: core, mode:, pickerBuilder:, closeFlow: actions.closeFlow).makeHostedStep()` (no-op `onFlowClosed`).

`MySprintView` receives the container as `wrapUpBuilder: (WrapUpLaunch) -> AnyView` (SP TSD 7), so `MySprintViewModel` sees only `MySprintInteractor`.

---

## 9. ViewModels, state and display models

All `@MainActor @Observable final class`, each holding only its feature protocol. Strings come from the ViewModel or a pure mapper; Views only lay out. Dates use `DayFormatter`. Copy from APP-FLOW (S-03, S-03a, 4.3) and the SC and PL UX docs. The check shows no effort total (SC 3.2); its only hours are each row's effort ("2h", "10h+"; VoiceOver "10 hours or more"). Totals behind the sheet (S-02 effort line, Next sprint header) use SP `EffortTotal` / `EffortTextFormatter` with "+" (DS-4) and update live.

### 9.1 Card in `MySprintViewModel` (SP TSD 8.3)

```swift
struct WrapUpCardDisplay: Hashable {
    enum Style: Hashable { case full, compact }
    let style: Style
    let title: String                    // "Wrap up this sprint" | "Plan next sprint"
    let detail: String                   // rules below
    let accessibilityLabel: String       // "Wrap up this sprint, 3 tasks to decide, 2 tasks due in the next sprint"
    let accessibilityHint: String        // "Opens the sprint check" | "Opens planning for the next sprint"
    let showsNotNow: Bool                // true only for .full
    let notNowHint: String               // "Keeps this as a row at the top of My Sprint"
}
```

`WrapUpCardDisplayMapper` (Features/Sprint, pure): `WrapUpCard -> WrapUpCardDisplay`.
- Detail: `unfinishedCount > 0`: the non-zero parts of "1 task to decide" / "3 tasks to decide" and "1 task due in the next sprint" / "2 tasks due in the next sprint", joined with " · "; only suggestions: "1 task is due in the next sprint." / "2 tasks are due in the next sprint."; nothing left: "Nothing left to decide".
- Accessibility label: title and parts joined with ", "; the button trait reads "button". Hint: `startStep == .sprintCheck` -> "Opens the sprint check"; otherwise "Opens planning for the next sprint".

`MySprintViewModel` members (SP TSD 8.3): `card: WrapUpCardDisplay?`; `openWrapUp()` -> `.wrapUp(WrapUpLaunch(sprintStart: card.sprintStart, rootStep: card.startStep))` from the latest snapshot; `openPlanning()` -> `.wrapUp(WrapUpLaunch(sprintStart: snapshot.sprint.start, rootStep: .planning(snapshot.planningEntry)))`; `dismissCard()` -> `dismissWrapUpCard(for:)`, on `PersistenceError` O-5 "Nothing was changed. Try again." with retry, card stays full. No check entry in the More menu (AC-2).

### 9.2 `WrapUpFlowViewModel` (S-03 container)

- `init(interactor: WrapUpFlowInteractor, launch: WrapUpLaunch)`.
- `path: [WrapUpStep]` (pushed steps; the root is `launch.rootStep`); `shouldDismiss: Bool` (the View then calls `dismissSheet()`).
- Private `closeReason: CloseReason?` (`.user`, `.system`) and `onFlowClosedHandlers: [WrapUpStep: () -> Void]`, filled as each hosted step is built (cached in `@State`), removed when it is popped.
- Intents: `start()` (View `.task`; follows `wrapUpFlowUpdates`; `.ended` -> `finish(.system)`); `push(_ step:)`; `closeTapped()` -> `finish(.user)`, bound to every Close and to `WrapUpFlowActions.closeFlow`; `sheetDidDisappear()` (`.onDisappear`, covers swipe down) -> `finish(.user)` unless a reason is set.
- `finish(_ reason:)` is idempotent: calls each live step's `onFlowClosed` once, then, for `.user` only, awaits `closeWrapUpFlow(for:)`, then sets `shouldDismiss = true`. A planning `.ended` that calls `closeFlow()` is a `.user` finish; `closeWrapUpFlow` writes nothing if the sprint already changed (6.6).
- No alert: closing never shows an error (AC-13). Every step has "Close" (system close role); pushed steps have the system Back button.

### 9.3 `SprintCheckViewModel` (S-03a)

- `init(interactor: SprintCheckInteractor, sprintStart: CalendarDay)`.
- `state: State` = `.loading` | `.populated(SprintCheckDisplay)` | `.nothingLeft(SprintCheckCompleteDisplay)` | `.ended` (shows nothing new; the container closes via its own stream).
- `inFlight: Set<TaskID>`: a row's three buttons are disabled from the tap until the row leaves or the call fails; other rows stay usable (AC-12).
- `alert: SaveErrorAlert?`: O-5 action variant "Couldn't save" / "Nothing was changed. Try again."; "Try Again" repeats the same `applyChoice`; "OK" closes it and the row stays (AC-23).
- `announcement: String?`: set when the snapshot after a successful choice no longer contains the row.

```swift
struct SprintCheckDisplay: Hashable {                // populated; the View shows the bottom toolbar only in this state (SC-D2)
    let title: String                    // "Wrap up this sprint"
    let headerText: String               // "Choose what happens to each unfinished task. Carry moves it to the next sprint now. Anything you leave is carried when this sprint ends."
    let footerText: String               // "Done tasks need no decision."
    let rows: [SprintCheckRowDisplay]
    let nextButtonTitle: String          // "Next: plan next sprint" (bottom toolbar, always enabled)
    let nextButtonHint: String           // "Undecided tasks stay in this sprint."
}

struct SprintCheckRowDisplay: Identifiable, Hashable {
    let id: TaskID
    let title: String                    // never truncated
    let metaText: String                 // "2h · Firm · Due Sat 12 Jan · Work"; "1h · Someday · Home · Carried once" (AC-4)
    let firmLabel: String?               // "Firm" or nil
    let accessibilityLabel: String       // "Call bank. 2 hours, Firm, due Saturday 12 January. Work." (+ " Carried once.")
    let choices: [SprintCheckChoiceDisplay]   // always the three, in SprintCheckChoice.allCases order
    let isBusy: Bool                     // id in inFlight
}

struct SprintCheckChoiceDisplay: Hashable {          // text only (SC-D1): no symbol, style or emphasis field
    let choice: SprintCheckChoice
    let title: String                    // "Done" | "Carry to next sprint" | "Send back to bucket"
    let accessibilityLabel: String       // "Done, Call bank"
    let accessibilityHint: String        // "Moves it to Done in this sprint." | "Moves it to the next sprint now." | "Takes it out of the sprint. It stays in Work."
}

struct SprintCheckCompleteDisplay: Hashable {        // "Nothing left to decide."; no bottom toolbar (SC-D2)
    let title: String                    // "Nothing left to decide."
    let planButtonTitle: String          // "Plan next sprint" (in-content borderless button)
    let planButtonHint: String           // "Opens planning for the next sprint"
}
```

Rules:
- The View draws all three choices as borderless text buttons with one style, equal width, stacking in the same order when they do not fit (SC UX doc 2.3). Nothing can be preselected or emphasised (AC-28).
- The row has no tap action, swipe or context menu; its only custom actions are the three choices (AC-37).
- Row text from BT `TaskRowDisplayMapper` (`.sprintCheck`): no done button, no badge, carried text shown, Firm label as everywhere (AC-4, BT AC-26).
- `items.isEmpty` -> `.nothingLeft`, else `.populated`. One state for "all decided", "reopened with nothing to decide" and "nothing was unfinished" (AC-24, AC-44). No summary anywhere.
- Announcements (normal priority): "Call bank, marked done" / "Call bank, carried to next sprint" / "Call bank, sent back to Work"; when the list became empty, plus " Nothing left to decide.". Changes the user did not make post a layout change only.

Intents: `start()` (View `.task`; follows `sprintCheckUpdates`); `choose(_ choice:, for id:)` (inserts into `inFlight`, calls `applyChoice`, removes when the row leaves or the call fails). The View binds "Next: plan next sprint" and "Plan next sprint" to `actions.pushPlanningNextSprint` and "Close" to `actions.closeFlow`; the ViewModel holds no navigation closures.

Error mapping: `PersistenceError` -> `alert`. `SprintCheckError.*` and `TaskActionError.taskNotFound` -> ignored; the stream shows the truth.

---

## 10. Error handling

```swift
enum SprintCheckError: Error, Equatable {           // Domain/Entities
    case checkNotAvailable      // not in the check period, or the sprint is no longer current
    case noLongerUndecided      // the task was decided, deleted or expired before the write
}
```

Reused: `PersistenceError`, `TaskActionError`, `UndoError`.

Surfacing:
- A choice fails to save (including a failed `ensureDayEvaluated()`): O-5 in S-03a. The Manager rolled back; every earlier choice was its own save and stays (AC-23).
- "Not now" fails: O-5 in My Sprint; the card stays full.
- Closing S-03 fails to record: logged only (AC-13); the card is full again next time.
- The recorder fails: logged, retried on the next emission.
- Guards: silent. Stream read failures: keep the last good value, logged.

Races:
- **A choice and the day evaluation.** `applyChoice` runs `ensureDayEvaluated()` first and writes after a fresh read; a choice is never applied to the old sprint after midnight, and the rollover cannot carry a task just decided.
- **"Not now" or Close versus the recorder.** User writes are plain sets; the recorder's compare-and-set can never turn a compact card back to full.
- **Two choices on different rows.** Independent single-task writes on the main actor (AC-12).
- **The same task decided in S-02 while the check is open.** The second write fails the `isUndecided` guard and is ignored.
- **Bucket deleted while a task's deletion toast is up.** BT ends that toast (6.2); a late Undo tap finds `UndoError.noLongerAvailable` and writes nothing.

---

## 11. Testing approach (PATTERNS 10)

- **Policies**, table-driven, `Tests/Domain/Policies/`:
  - `NinetyPercentPolicyTests`: 1 to 4 weeks; before, on and after the check day; last day; day after; a pending `nextLength`.
  - `SprintCheckPolicyTests`: every placement, done, expired.
  - `SprintCarryPolicyTests`: count 0 -> 1, 2 -> 3; non-`.thisSprint` rejected; attributes unchanged.
  - `WrapUpCardPolicyTests`: every row of 7.4, title rule, start rule, stale memory.
  - `TaskOrderingPolicyTests` (BT suite): `deadlineOrderFirmFirst` rows for same date and type, oldest created first.
  - `SprintRolloverPolicyTests` (SP suite) rows: `carriedInCheck_keepsCountAtRollover`, `undecided_carriedPlusOne_neverDone`, `missedSprints_undecidedCarriedOnce`, `passedNextSprintSection_carriedOnce_keepsCountOne`.
- **CoreInteractor** with `FakeTaskManager`, `FakeBucketManager`, `FakeSprintManager` (card memory with controllable compare-and-set), `FakeTransientBarManager`, `FakeDayManager`: `CoreInteractorSprintCheckTests`, `CoreInteractorWrapUpCardTests`, `CoreInteractorWrapUpFlowTests`, additions to `CoreInteractorMySprintTests` and `CoreInteractorDayEvaluationTests`.
- **ViewModels**: `SprintCheckViewModelTests` (`FakeSprintCheckInteractor`), `WrapUpFlowViewModelTests` (`FakeWrapUpFlowInteractor`), `MySprintViewModelTests` additions (`FakeMySprintInteractor`), `WrapUpCardDisplayMapperTests`; en_GB.
- **Managers**: `SwiftDataSprintManagerTests` (card memory mapping, compare-and-set, relaunch on an on-disk temporary store); `SwiftDataTaskManagerTests` (choices survive relaunch; nil membership writes count 0).
- **XCUITest** `SprintCheckUITests` (fixed clock on the check day, in-memory store, BT TSD 10): card opens the check; done, carry, send back; Close and reopen from the compact row; relaunch keeps choices and the compact card; "Nothing left to decide." without the bottom toolbar; an S-02 deletion Undo restoring a row in the open check.

---

## 12. Acceptance criteria coverage

| AC | Type(s) | Test(s) |
|---|---|---|
| AC-1 | `NinetyPercentPolicy`, `WrapUpCardPolicy` (full, wrap title, start `.sprintCheck`), recorder, `openWrapUp` | `WrapUpCardPolicyTests.checkDay_unfinished_noMemory_fullWrap_recordsShown`; `CoreInteractorMySprintTests.test_checkDayBegins_snapshotHasFullWrapCard`; `MySprintViewModelTests.test_openWrapUp_unfinished_presentsFlowOnSprintCheck`; UI `SprintCheckUITests.test_checkDay_cardOpensCheck` |
| AC-2 | `WrapUpCardPolicy` (no card outside the period); `applyChoice` guard; no More-menu entry | `WrapUpCardPolicyTests.beforeCheckDay_noCard_noRecord`; `CoreInteractorSprintCheckTests.test_applyChoice_beforeCheckDay_throwsCheckNotAvailable_noWrite`; `MySprintViewModelTests.test_moreMenu_hasNoCheckEntry` |
| AC-3 | `SprintCheckPolicy.undecided`, `sprintCheckUpdates` | `SprintCheckPolicyTests.onlyThisSprintOpen_listed_doneNextNoneExpiredExcluded`; `CoreInteractorSprintCheckTests.test_snapshot_listsExactlyUndecidedTasks` |
| AC-4 | `TaskRowDisplayMapper` (`.sprintCheck`), `SprintCheckRowDisplay` | `SprintCheckViewModelTests.test_row_titleEffortTypeDateBucket_firmLabel`; `.test_softAndSomedayRows_noFirmLabel_noDate`; `.test_row_carriedTask_showsCarriedOnce` |
| AC-5 | `applyChoice(.done)` -> `TaskCompletionPolicy`; SP `SprintBoardPolicy` | `CoreInteractorSprintCheckTests.test_done_markedDone_inDoneSection_leavesCheck`; UI `SprintCheckUITests.test_done_rowLeaves_taskInDoneSection` |
| AC-6 | `applyChoice(.carryToNextSprint)` -> `SprintCarryPolicy` | `SprintCarryPolicyTests.carry_nextSprintStart_countPlusOne_attributesUnchanged`; `CoreInteractorSprintCheckTests.test_carry_inNextSprintSection_carried_notInActiveSprint`; UI `SprintCheckUITests.test_carry_rowInNextSprintSection_carriedOnce` |
| AC-7 | SP `SprintRolloverPolicy` (task at `current.start` untouched) | `SprintRolloverPolicyTests.carriedInCheck_keepsCountAtRollover`; `CoreInteractorDayEvaluationTests.test_carriedTask_afterRollover_inThisSprint_stillCarried` |
| AC-8 | `SprintCarryPolicy` keeps `bucketID`; BT `badgeText` (`.nextSprint`) | `CoreInteractorSprintCheckTests.test_carry_bucketDetailShowsNextSprintBadge`; `TaskRowDisplayMapperTests.test_badges_thisSprint_nextSprint_carriedOrNot` (BT) |
| AC-9 | `applyChoice(.sendBackToBucket)` -> SP `sendBack` | `CoreInteractorSprintCheckTests.test_sendBack_outOfSprint_notDone_inBucket_attributesUnchanged` |
| AC-10 | `applyChoice` writes one task | `CoreInteractorSprintCheckTests.test_eachChoice_updatesOnlyThatTask` |
| AC-11 | Only `evaluateDay` writes without a user action; the recorder writes card memory only | `CoreInteractorWrapUpCardTests.test_recorder_neverWritesTasks`; `CoreInteractorSprintCheckTests.test_openCheck_noChoice_noTaskWrite` |
| AC-12 | Per-task `applyChoice`; `inFlight` per row | `SprintCheckViewModelTests.test_choiceOnOneRow_othersStayEnabled`; `CoreInteractorSprintCheckTests.test_threeTasks_threeDifferentChoices_allApplied` |
| AC-13 | `finish(.user)`; `closeWrapUpFlow` never throws; one save per choice | `WrapUpFlowViewModelTests.test_close_callsCloseWrapUpFlow_noAlert`; `CoreInteractorWrapUpFlowTests.test_closeAfterSomeChoices_choicesKept_cardCompact` |
| AC-14 | `WrapUpCardPolicy` (compact memory), start rule; undecided stay listed | `WrapUpCardPolicyTests.compactMemory_unfinished_compactWrap_startCheck`; `CoreInteractorWrapUpFlowTests.test_closeUndecided_tasksStillThisSprint_cardCompact_reopenListsThem`; UI `SprintCheckUITests.test_close_reopenFromCompactRow` |
| AC-15 | `WrapUpCardPolicy` (nothing -> nil; suggestions only -> plan) | `WrapUpCardPolicyTests.checkDay_nothingUnfinished_noSuggestions_noCard`; `.checkDay_allDone_suggestions_fullPlan` |
| AC-16 | `sprintCheckUpdates` on `taskUpdates()` | `CoreInteractorSprintCheckTests.test_markedDoneInMySprint_notListed` |
| AC-17 | Same; BT deletion and bucket deletion | `CoreInteractorSprintCheckTests.test_taskDeleted_leavesList`; `.test_bucketDeleted_itsTasksLeaveList` |
| AC-18 | Same; ordering re-applied | `CoreInteractorSprintCheckTests.test_taskEdited_currentValuesAndNewPosition`; `SprintCheckViewModelTests.test_snapshotChange_rowTextUpdates` |
| AC-19 | `SprintCarryPolicy`, SP `sendBack` change membership only | `SprintCarryPolicyTests.carry_deadlineUnchanged`; `SprintMembershipPolicyTests.sendBack_thisAndNext_clearsMembershipOnly` (SP); `CoreInteractorSprintCheckTests.test_carryAndSendBack_deadlineTypeAndDateUnchanged` |
| AC-20 | No networking import or entitlement | Review checklist; UI `SprintCheckUITests` with no network client |
| AC-21 | In-app card; no notification or permission API, no usage keys | Review checklist; UI `SprintCheckUITests.test_checkDay_cardOpensCheck` asserts no system alert |
| AC-22 | `SwiftDataTaskManager`, `SwiftDataSprintManager` (card memory) | `SwiftDataTaskManagerTests.test_checkChoices_surviveContainerRecreation`; `SwiftDataSprintManagerTests.test_wrapUpCardMemory_survivesContainerRecreation`; UI `SprintCheckUITests.test_relaunch_choicesKept_cardCompact` |
| AC-23 | `SprintCheckViewModel.alert` with retry; Manager rollback | `SprintCheckViewModelTests.test_choiceFails_alert_rowStays_retrySucceeds`; `.test_choiceFails_earlierChoicesUntouched`; `SwiftDataTaskManagerTests.test_failedSave_rollsBack` (BT) |
| AC-24 | `.nothingLeft` (`SprintCheckCompleteDisplay`, no toolbar); no summary type | `SprintCheckViewModelTests.test_lastRowLeaves_nothingLeft_noSummary_closeAvailable`; UI `SprintCheckUITests.test_allDecided_showsNothingLeft_noBottomToolbar` |
| AC-25 | `NinetyPercentPolicy.checkDay` uses `sprint.length` | `NinetyPercentPolicyTests.pendingLengthChange_usesActiveSprintLength`; `CoreInteractorMySprintTests.test_lengthChangedMidSprint_cardOnOriginalCheckDay` |
| AC-26 | As AC-11 | `CoreInteractorWrapUpCardTests.test_checkPeriod_noUserAction_tasksUnchanged_untilRollover` |
| AC-27 | SP `SprintRolloverPolicy` (+1, status kept) | `SprintRolloverPolicyTests.undecided_carriedPlusOne_neverDone`; `CoreInteractorDayEvaluationTests.test_sprintEnds_undecidedCarried_noneDeletedOrDone` |
| AC-28 | `SprintCheckChoiceDisplay` (three, fixed order, text only, no emphasis field); one style in the View | `SprintCheckViewModelTests.test_row_hasThreeChoicesInOrder_noneSelected`; UI `SprintCheckUITests.test_threeChoices_sameStyle_noneSelected` |
| AC-29 | `SprintCarryPolicy` (+1, no limit); `carriedText` | `SprintCarryPolicyTests.carriedTwice_carriedAgain_countThree`; `TaskRowDisplayMapperTests.test_carriedText_onceAndTwoTimes` (BT) |
| AC-30 | SP `sendBack` for `.nextSprint` | `CoreInteractorSprintCommandsTests.test_sendBackCarriedTask_leavesNextSprint_staysInBucket` (SP) |
| AC-31 | `ExpiryPolicy` clears membership; `SprintCheckPolicy` | `SprintCheckPolicyTests.expiredTask_notListed`; `CoreInteractorSprintCheckTests.test_deadlinePassedBeforeCheckDay_notListed` |
| AC-32 | `TaskOrderingPolicy.deadlineOrderFirmFirst` | `TaskOrderingPolicyTests.deadlineOrderFirmFirst_soonestFirst_firmBeforeSoft_oldestCreatedFirst_somedayLast` (BT); `CoreInteractorSprintCheckTests.test_snapshot_sameDateAndType_oldestCreatedFirst` |
| AC-33 | `sprintCheckUpdates`; `WrapUpCardPolicy` records nothing once memory exists | `CoreInteractorSprintCheckTests.test_taskAddedWhileOpen_listed`; `WrapUpCardPolicyTests.existingMemory_newUnfinished_noRecord_presentationUnchanged` |
| AC-34 | SP `markNotDone`; `SprintCheckPolicy` lists it again | `CoreInteractorSprintCheckTests.test_doneFromCheck_markNotDone_listedAgain`; `MySprintViewModelTests.test_doneCheckmark_callsMarkNotDone_rowTap_opensEditorOnly` (SP) |
| AC-35 | `applyChoice` / `sprintCheckUpdates` reject other sprints; SP rollover; stale memory | `CoreInteractorDayEvaluationTests.test_missedSprints_noCardForEndedSprint_undecidedCarriedOnce_nextSectionNoNewCarry`; `WrapUpCardPolicyTests.staleMemory_treatedAsNone` |
| AC-36 | `applyChoice` never calls `showUndo` | `CoreInteractorSprintCheckTests.test_eachChoice_noTransientBar_noOtherTaskChanged` |
| AC-37 | No edit method on `SprintCheckInteractor`; no row action | Review checklist; `SprintCheckViewModelTests.test_row_offersOnlyThreeChoices_noEdit` |
| AC-38 | `NinetyPercentPolicy.checkDayNumber` | `NinetyPercentPolicyTests` rows 7 -> 6, 14 -> 13, 21 -> 19, 28 -> 26; `.everyLength_checkDayBeforeLastDay` |
| AC-39 | Title rule; `WrapUpCardDisplayMapper`; start rule | `WrapUpCardPolicyTests.titleRule_unfinished_wrap_onlySuggestions_plan`; `WrapUpCardDisplayMapperTests.test_planVariant_detailCopy`; `MySprintViewModelTests.test_openWrapUp_onlySuggestions_presentsPlanningRoot` |
| AC-40 | SP `sendBack` (0), SP `pull` (starts at 0) | `SprintMembershipPolicyTests.sendBackCarried_thenPull_countZero` (SP); `CoreInteractorSprintCheckTests.test_carriedTwice_sendBack_readd_noCarriedMark` |
| AC-41 | `WrapUpCardPolicy` (compact; out of period -> nil); `dismissWrapUpCard` | `CoreInteractorWrapUpCardTests.test_notNow_compactUntilSprintEnds_goneAfterRollover`; `MySprintViewModelTests.test_dismissCard_callsInteractor_compactRowReopens` |
| AC-42 | `sprintCheckUpdates`; BT undo restore; O-1 above the sheet | `CoreInteractorSprintCheckTests.test_undoDeletion_restoredTaskListedAgain`; `.test_bucketDeleted_bucketUndo_relistsUnfinished`; UI `SprintCheckUITests.test_undoFromMySprint_whileCheckOpen_rowReturns` |
| AC-43 | `WrapUpCardPolicy` (no memory, something arrives -> full, record); recorder | `WrapUpCardPolicyTests.noMemory_somethingArrives_full_recordsShown`; `CoreInteractorWrapUpCardTests.test_unfinishedAddedAfterCheckDayBegan_cardAppearsFull`; `.test_deadlineEditedIntoNextSprint_cardAppearsPlan`; `.test_undoSkip_noCardYet_cardAppearsPlan` |
| AC-44 | `WrapUpCardPolicy` (full and nothing -> compact, record); start `.sprintCheck`; `.nothingLeft` | `WrapUpCardPolicyTests.fullMemory_nothingLeft_compact_recordsCompact`; `CoreInteractorWrapUpCardTests.test_allHandled_compactUntilSprintEnds`; `SprintCheckViewModelTests.test_emptySnapshot_nothingLeft` |
| AC-45 | BT `TransientBarTimingPolicy`; close and reads do not call `recordDataChange()`; BT undo | `CoreInteractorWrapUpFlowTests.test_withAT_closeFlow_doesNotEndToast`; `CoreInteractorSprintCheckTests.test_withAT_undoDeletion_restoresIntoList` |
| AC-46 | Recorder and My Sprint stream on `dayUpdates()`; SP `DayManager` triggers | `CoreInteractorMySprintTests.test_dayBecomesCheckDay_cardAppears_withoutRelaunch`; `CoreInteractorWrapUpCardTests.test_appBecomesActiveOnCheckDay_recorderRecords` |
| AC-47 | BT `TaskCompletionPolicy` guard; `canMarkDone` false for `.nextSprint` | `TaskCompletionPolicyTests.nextSprint_isRejected` (BT); `CoreInteractorSprintCheckTests.test_carried_markDoneRejectedUntilNextSprintStarts` |
| AC-48 | 6.2: closing and "Not now" are not data changes; a choice is | `CoreInteractorWrapUpFlowTests.test_withAT_leaveCheck_toastStays`; `CoreInteractorSprintCheckTests.test_withAT_choice_endsToast`; `CoreInteractorWrapUpCardTests.test_withAT_notNow_doesNotEndToast` |
| AC-49 | SP `SprintRolloverPolicy` (`sprintStart > previous`: moved, count kept) | `SprintRolloverPolicyTests.passedNextSprintSection_carriedOnce_keepsCountOne` (SP); `CoreInteractorDayEvaluationTests.test_carriedInCheck_twoSprintsUnseen_inCurrentSprint_carriedOnce` |
| AC-50 | EX `ExpiryPolicy.expire` clears membership; nil membership writes 0 (SP 3); SP `pull` starts at 0 | `ExpiryPolicyTests.expire_inSprint_clearsMembership_statusOpen` (EX); `SwiftDataTaskManagerTests.test_nilMembership_writesCarriedCountZero`; `CoreInteractorDayEvaluationTests.test_carriedTwiceExpires_countZero_extendedAndAdded_noCarriedMark` |

---

## 13. Changes to other TSDs

Item numbers are kept because other TSDs cite them. All earlier requests are applied by their owners (BT TSD 12, SP TSD 12.1, PL TSD 7 and 13).

### Buckets and Tasks TSD
1. `TaskOrderingPolicy.deadlineOrderFirmFirst`: applied (BT 6.5).
2. `TaskRowContext.sprintCheck`: applied (BT 8.0). Its accessibility label, which BT 8.0 refers to here: "Call bank. 2 hours, Firm, due Saturday 12 January. Work." plus " Carried once." when the count is above zero; effort 10 reads "10 hours or more"; Someday reads "Someday, no deadline" (SC UX doc 2.6).
3. `carriedCount` comment pointing to 7.5: applied (BT 2).

### Sprints TSD
1 to 7: applied (SP TSD 12.1): card memory methods and `WrapUpCardRecord`; `MySprintSnapshot.wrapUpCard`; `dismissWrapUpCard(for:)` and the reworded data-change rule; `MySprintSheet.wrapUp(WrapUpLaunch)`; `observeWrapUpCard()`; the test rows; carry met. New: the `SprintRolloverPolicyTests` row `passedNextSprintSection_carriedOnce_keepsCountOne` and the two `CoreInteractorDayEvaluationTests` rows of AC-49 and AC-50 (section 12).

### Sprint Planning TSD
1. `SprintPlanningBuilder.makeHostedStep()`: applied, with a no-op `onFlowClosed` instead of `leave()` (decided; PL TSD 13 SC 1 is applied here in 3 and 8.1).
2. `deadlineOrderFirmFirst` for suggestions: applied (PL 6.2).
3. Contract met (PL 3). PL TSD 13 SC 2 (open point 7 obsolete) is applied in section 15.

### Expired Bucket TSD
1. Text only: EX TSD 3 and 13 cite "SC TSD 15 point 2" for the count lost on expiry. That point is now decided (AC-50) and lives in 7.5 here.

---

## 14. Fit with PATTERNS.md

- **Layers**: View -> ViewModel -> feature protocol -> CoreInteractor -> Managers -> Services. `SprintCheckViewModel`, `WrapUpFlowViewModel` and `MySprintViewModel` each know only their own protocol. Steps and the container arrive as builder closures from App; the container holds only opaque `onFlowClosed` closures (PATTERNS 1, 7).
- **CoreInteractor.swift** unchanged; conformances in `+SprintCheck` and `+WrapUpFlow`, shared logic in the private `+WrapUpCard`, each under about 200 lines (PATTERNS 3).
- **Model kinds**: `WrapUpCardMemory` and `WrapUpCard` are domain values; `WrapUpCardRecord` is CloudKit-compatible and seen only by `SwiftDataSprintManager`; display models stay in the ViewModel layer; no `@Query` (PATTERNS 4).
- **Policies**: `NinetyPercentPolicy` (named in PATTERNS 5), `SprintCheckPolicy`, `SprintCarryPolicy`, `WrapUpCardPolicy` are pure, take `today`, and are called only by CoreInteractor. The card is an in-app prompt from Policies through CoreInteractor, reusable by V2 notifications (PATTERNS 5).
- **Managers**: none calls another; card memory in `SprintManager`, task writes through `TaskManager`, ordered by CoreInteractor (PATTERNS 2).
- **Dependencies, sync, notifications**: none added (PATTERNS 11, Deferred to V2).

Therefore no ADR.

---

## 15. Open points and interpretations (no FSD text changed)

Answered by the decisions of 2026-12-28:
1. **Count after a passed Next sprint section**: kept (AC-35, AC-49; "FSD changes from the UX specs and TSDs"). Built by SP `SprintRolloverPolicy` as designed (6.8, 7.5).
2. **Count after expiry**: reset to 0; no mark if the task returns to a sprint (AC-50). A nil membership stores 0 (4, 7.5); no extra field.
3. **When a card exists**: the recorder records it whichever tab is shown, even if My Sprint is never opened ("Technical points accepted"; 6.4).
4. **Tie-break in the check list**: oldest created first, then `id` (AC-32; 7.2).
5. **SC UX doc choices**: SC-D1 text-only buttons (no symbol field, 9.3); SC-D2 bottom toolbar hidden in "Nothing left to decide." (`SprintCheckCompleteDisplay` has no toolbar, 9.3); SC-D3 carried marker in My Sprint and the check only (7.5, BT 8.0). DS-4 "+" totals come from SP `EffortTotal` (9).
6. **Interaction with planning's close** (former point 7): obsolete. Closing planning skips nothing and the S-03b `onFlowClosed` is a no-op; the card goes compact on "Not now" or a flow close and keeps counting untouched suggestions (3).
7. **Bucket deletion and pending undo toasts**: deleting a bucket ends its tasks' toasts (BT AC-51); the check needs nothing extra (6.2).

Decided by the product owner (2026-12-28):
1. **Clock set back before the check day** while the check is open (decided 2026-12-28, consistent with "the sprint never moves back"): the check and container streams emit `.ended` and the sheet closes, but the card stays visible until the sprint ends, in its current state, as sprint-planning UX 2.2 says. The memory stays, and nothing is written. (Earlier text hid the card until the check day returned; that is replaced.)
