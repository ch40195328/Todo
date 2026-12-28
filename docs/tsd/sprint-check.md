Status: Draft

# TSD: Sprint Check

Sources: `docs/fsd/sprint-check.md` (Approved, "SC"), `docs/arch/PATTERNS.md` (law), `docs/tsd/buckets-and-tasks.md` (Draft, "BT TSD"), `docs/tsd/sprints.md` (Draft, "SP TSD"), `docs/tsd/sprint-planning.md` (Draft, "PL TSD"), `docs/design/ux/APP-FLOW.md` (Approved; S-02 item 3, S-03, S-03a, O-1, O-5, Global states, 4.3, 4.5), `docs/DECISIONS.md`. The changes each Draft TSD proposes to the others (SP TSD 12, PL TSD 13) are assumed applied. For consistency only: `docs/design/ux/sprint-check.md` (Draft, "SC UX doc"), `docs/design/ux/sprint-planning.md` (Draft, "PL UX doc", sections 2 and 3 for the card and container).

This document says how V1 feature 4 is built: the check day, the "Wrap up this sprint" card (both titles, full and compact, memory, lifecycle, "Not now"), the S-03 container and its start rule, S-03a with its three choices, the carried count rules, and how undecided tasks are rolled over (by the SP TSD's `SprintRolloverPolicy`, unchanged).

AC IDs without a prefix are SC ACs. No ADR was needed (section 14). Changes to other TSDs are in section 13.

---

## 1. Scope

In scope:
- `NinetyPercentPolicy` (PATTERNS 5): the check day and the check period.
- The card: `WrapUpCard`, the title rule, full and compact states, the card memory and its storage, the rule for when a card exists, "Not now".
- The S-03 container: one sheet, one NavigationStack, a root step, "Close" on every step, closing counts as dismissal, `onFlowClosed` for every hosted step, closing by itself when its sprint ends.
- The start rule (APP-FLOW S-03).
- S-03a: the list, its order, the three choices (Done, Carry to next sprint, Send back to bucket), its states, live updates, save errors.
- Carried count rules, across every action that touches the count.
- Rollover of undecided tasks: which rule does it, and why no extra state is needed.

Owned by other TSDs and only called here:
- SP TSD: `SprintRolloverPolicy`, `SprintMembershipPolicy.sendBack` / `markNotDone`, `SprintWindowPolicy`, `evaluateDay()`, `ensureDayEvaluated()`, `currentSchedule()`, `MySprintViewModel` (which renders the card), `DayManager`, `SprintManager` (extended here), the stream-merge helper, `DayFormatter`.
- PL TSD: S-03b, `SprintPlanningBuilder`, `PlanningViewModel.leave()`, `nextSprintSuggestions(tasks:buckets:schedule:today:)`.
- BT TSD: `TaskCompletionPolicy`, `SprintPlacementPolicy`, `TaskRowDisplayMapper`, `recordDataChange()`, undo toasts, O-5 `SaveErrorAlert`.
- Expired TSD: `ExpiryPolicy.expire` (contract in SP TSD 6.9).

---

## 2. Domain entities (Domain/Entities, Foundation only)

All `struct` / `enum`, `Sendable`, `Hashable`. Reused unchanged: `TaskID`, `CalendarDay`, `Task`, `SprintMembership` (its `carriedCount` rules are owned here, section 7.5), `Sprint` (with `length`), `SprintSchedule`, `SprintPlacement`, `PlacedTask`, `PlanningEntry`.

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
    let sprintStart: CalendarDay             // the sprint the card belongs to; its existence means "a card exists for this sprint"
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
    let items: [PlacedTask]                  // undecided tasks, ordered (7.2); placement is always .thisSprint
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

There is no "decision" entity. A task's decision is its placement (section 7.5): done in this sprint, in the next sprint, or in no sprint. An undecided task is simply one whose placement is `.thisSprint`. Un-doing a done task (SC AC-34) therefore makes it undecided again with no extra bookkeeping, and the rollover needs nothing from this feature.

---

## 3. Ownership split with the PL TSD

The PL TSD section 3 assigns to this TSD: the `WrapUpCard` type, the title rule, full and compact states, card memory, the check day, "Not now", the S-03 container (root step, `onFlowClosed` on each hosted step), the start rule and S-03a. This design builds exactly that split, with two explicit adjustments:

1. **The memory records "compact", not only "dismissed".** APP-FLOW 4.3 and PL UX doc 2.4 say the card goes compact when nothing is left to show and never returns to full for that sprint. So "nothing left to show" is remembered too, as `isCompact = true`. The PL TSD's wording ("dismissed for sprint X") is covered: a dismissal also sets `isCompact`.
2. **How the container gets `onFlowClosed`.** Each step is built as a `WrapUpHostedStep` (a view plus its `onFlowClosed` closure), returned by the step's builder (section 8.3). `SprintPlanningBuilder` gains `makeHostedStep()` for this (section 13, PL 1). Its existing parameters are unchanged; `closeFlow` comes from the container's `WrapUpFlowActions`.

The planning input is consumed exactly as the PL TSD contract says: `suggestionCount = nextSprintSuggestions(tasks:buckets:schedule:today:).count`, computed from the same merged streams, so the card updates live. "Everything handled" = `unfinishedCount == 0 && suggestionCount == 0`. Planning never writes card state.

---

## 4. Persistence models (Data/Persistence, visible only to Managers)

One new record, owned by `SwiftDataSprintManager`. CloudKit-compatible per PATTERNS 4: defaulted fields, no `@Attribute(.unique)`, no relationship.

```swift
/// One row per device store. Absent until a card first exists.
@Model final class WrapUpCardRecord {
    var sprintStartDayKey: Int? = nil            // yyyymmdd (BT TSD day-key rule)
    var isCompact: Bool = false
}
```

Mapping:
- No record, or `sprintStartDayKey == nil` -> `nil` memory.
- More than one record (defensive): the one with the latest `sprintStartDayKey` wins; the others are deleted on the next write.
- The record is never cleared at rollover. A memory for an earlier sprint is ignored by `WrapUpCardPolicy` and replaced the next time a card exists. There is no card history (SC 5 "no sprint history").

The card memory is kept apart from `SprintScheduleRecord` so that card writes never conflict with the day evaluation's compare-and-set on the schedule (SP TSD 4.3).

`TaskRecord` is unchanged: `sprintStartDayKey`, `carriedCount` and `doneDayKey` (BT TSD, SP TSD 3) hold every choice.

---

## 5. Services and Managers

No new Service. No new Manager.

`SprintManager` (SP TSD 4.3) gains (section 13, SP 1):

```swift
func wrapUpCardMemory() async throws -> WrapUpCardMemory?
func wrapUpCardMemoryUpdates() -> AsyncStream<WrapUpCardMemory?>       // current value, then after every write
func setWrapUpCardMemory(_ memory: WrapUpCardMemory) async throws       // user actions: "Not now", closing S-03; latest wins
func replaceWrapUpCardMemory(expected: WrapUpCardMemory?, with updated: WrapUpCardMemory) async throws -> Bool
    // compare-and-set for the card recorder (6.4); false when the stored value != expected
```

As elsewhere: a failed save rolls back and throws `PersistenceError.saveFailed`; each write saves once.

Used unchanged: `TaskManager` (`taskUpdates()`, `task(_:)`, `update(_:)`), `BucketManager` (`bucketUpdates()`), `SprintManager` (`schedule()`, `scheduleUpdates()`), `DayManager` (`today()`, `dayUpdates()`), `TransientBarManager` via `recordDataChange()`.

No Manager calls another. Every check write is one `TaskManager.update` or one `SprintManager` card write.

---

## 6. CoreInteractor

`CoreInteractor.swift` is unchanged (stored managers and `init` only, PATTERNS 3).

### 6.1 Extensions

| File | Conforms to | Responsibilities |
|---|---|---|
| `CoreInteractor+SprintCheck.swift` | `SprintCheckInteractor` | `sprintCheckUpdates(for:)`: merge task, bucket, schedule and day streams; build `SprintCheckSnapshot` or emit `.ended`. `applyChoice(_:to:for:)` (6.5). |
| `CoreInteractor+WrapUpFlow.swift` | `WrapUpFlowInteractor` | `wrapUpFlowUpdates(for:)`: `.open`, then `.ended` once the sprint is no longer current. `closeWrapUpFlow(for:)`: marks the card compact if a card exists (6.6). |
| `CoreInteractor+WrapUpCard.swift` (private helpers) | — | `wrapUpCardEvaluation(tasks:buckets:schedule:memory:today:)` (6.3); `markWrapUpCardCompact(sprintStart:)`; `recordWrapUpCardIfNeeded(...)`. Used by `+MySprint`, `+WrapUpFlow` and `+AppLaunch`. |
| `CoreInteractor+MySprint.swift` (SP TSD, extended) | `MySprintInteractor` | Fills `MySprintSnapshot.wrapUpCard` from `wrapUpCardEvaluation(...).card`; merges `wrapUpCardMemoryUpdates()` into its streams. Adds `dismissWrapUpCard(for:)` (6.6). |
| `CoreInteractor+AppLaunch.swift` (BT / SP TSD, extended) | `AppLaunchInteractor` | Adds `observeWrapUpCard()`, the card recorder loop (6.4). |

Each file stays under about 200 lines.

### 6.2 Data-change rule (BT TSD 5.2, APP-FLOW O-1)

- `applyChoice` changes task data. After a successful write it calls `recordDataChange()`, so with VoiceOver or Switch Control running it ends held toasts (APP-FLOW O-1: "carrying" and "marking done", "sending back"; SC AC-45, AC-48).
- `applyChoice` never calls `showUndo(_:)`. No toast for any choice (SC AC-36).
- `dismissWrapUpCard`, `closeWrapUpFlow` and the card recorder do **not** call `recordDataChange()`. "Not now" and closing a sheet are not data changes (PL UX doc 2.5, APP-FLOW O-1 "opening or closing a sheet (including the Wrap-up flow …)"), so leaving the check never ends a held toast (SC AC-48).
- Reads, subscriptions and `.ended` never touch toasts.

### 6.3 Card evaluation (private helper, pure composition)

`wrapUpCardEvaluation(tasks:buckets:schedule:memory:today:) -> WrapUpCardEvaluation`:
1. `placed` = tasks with `SprintPlacementPolicy` against `schedule.currentSprint` and bucket names (same as `+MySprint`).
2. `unfinishedCount = SprintCheckPolicy.undecided(placed).count`.
3. `suggestionCount = nextSprintSuggestions(tasks:buckets:schedule:today:).count` (PL TSD helper).
4. `WrapUpCardPolicy.evaluate(currentSprint:, today:, memory:, unfinishedCount:, suggestionCount:)`.

Every caller passes the same inputs, so My Sprint, the recorder and the dismissal agree.

### 6.4 Card recorder `observeWrapUpCard()` (SC 3.1 lifecycle, AC-43, AC-44, AC-46)

The card's existence must not depend on which tab is on screen. So a single loop, started by the root view next to `observeDayChanges()`, records it:

1. Merge `taskUpdates()`, `bucketUpdates()`, `scheduleUpdates()`, `wrapUpCardMemoryUpdates()` and `dayUpdates()` with the SP TSD merge helper. Skip any combination with `schedule.evaluatedThrough < today` (SP TSD 5.4 snapshot gating) or a nil schedule.
2. `evaluation = wrapUpCardEvaluation(...)`.
3. If `evaluation.memoryToRecord` is non-nil and differs from `memory`, call `sprintManager.replaceWrapUpCardMemory(expected: memory, with: evaluation.memoryToRecord)`. A `false` result means a user action got there first; the memory stream re-emits and the loop evaluates again.
4. Failures are logged and retried on the next emission. It never calls `recordDataChange()` and never writes a task.

It writes exactly two transitions: "a card now exists, full" and "full with nothing left to show, now compact". All other transitions are user actions (6.6).

### 6.5 Apply a choice `applyChoice(_ choice:, to taskID:, for sprintStart:)` (SC 3.3; AC-5, AC-6, AC-9, AC-10, AC-12, AC-19, AC-29, AC-36)

1. `schedule = currentSchedule()` (runs `ensureDayEvaluated()` first, SP TSD 5.4). So a choice in the second after midnight on the last day is judged against the new sprint.
2. If `schedule.currentSprint.start != sprintStart`, or `!NinetyPercentPolicy.isInCheckPeriod(schedule.currentSprint, today:)`, throw `SprintCheckError.checkNotAvailable`. The check cannot be used early (AC-2) or for an ended sprint (AC-35).
3. Load the task. Missing: `TaskActionError.taskNotFound`. `placement = SprintPlacementPolicy.placement(task, currentSprint:)`.
4. If `!SprintCheckPolicy.isUndecided(task, placement:)`, throw `SprintCheckError.noLongerUndecided`. This covers a task done, sent back, carried, deleted or expired elsewhere in the meantime.
5. Compute the updated task, by choice:
   - `.done`: `TaskCompletionPolicy.complete(task, placement: .thisSprint, today:)` (BT TSD 6.8). Status `.done(today)`, membership kept, so it lands in the Done section. `offersUndo` is false for `.thisSprint`. This is the same rule as marking done anywhere (SC 3.3, 3.3 "General").
   - `.carryToNextSprint`: `SprintCarryPolicy.carry(task, placement:, schedule:)` (7.3).
   - `.sendBackToBucket`: `SprintMembershipPolicy.sendBack(task:, placement:)` (SP TSD 6.3), the same action as everywhere (SC 3.3).
6. `taskManager.update(updated)`: one task, one save. Then `recordDataChange()`. No toast.

Title, effort, deadline and bucket are never changed by any branch (AC-19, AC-37). No other task is read for writing (AC-10).

### 6.6 Card and flow intents

**"Not now"** `dismissWrapUpCard(for sprintStart:)` (SC 3.1, AC-14, AC-41):
1. `schedule = currentSchedule()`. If `currentSprint.start != sprintStart`, return (the card is already gone).
2. If `wrapUpCardEvaluation(...).card == nil`, return.
3. `markWrapUpCardCompact(sprintStart:)`: `sprintManager.setWrapUpCardMemory(WrapUpCardMemory(sprintStart:, isCompact: true))`. A plain set, so the user's dismissal always wins over the recorder.
4. Throws `PersistenceError` on failure (O-5 in My Sprint, the card stays full; PL UX doc 2.6).

**Closing S-03** `closeWrapUpFlow(for sprintStart:)` (APP-FLOW S-03 "Closing at any point counts as dismissal"; AC-13):
1. Read `sprintManager.schedule()` as stored; no evaluation, no user-facing error. If it is nil, if `evaluatedThrough < today`, or if `currentSprint.start != sprintStart`, return: the sprint may be ending, and a card of an ended sprint does not matter.
2. If the evaluation has a card (from memory, or one that exists by the rule right now but is not yet recorded), call `markWrapUpCardCompact(sprintStart:)`.
3. Never throws; failures are logged. No warning, no error (AC-13).
4. From the More menu before the check day, or on days 1 and 2, no card exists, so nothing is written.

**Flow status** `wrapUpFlowUpdates(for sprintStart:)`: merges `scheduleUpdates()` and `dayUpdates()` with gating. Emits `.open` first. Emits `.ended` and finishes as soon as `currentSprint.start != sprintStart` (APP-FLOW S-03, 4.5 step 7).

### 6.7 Check snapshot `sprintCheckUpdates(for sprintStart:)` (AC-3, AC-16 to AC-18, AC-31 to AC-33, AC-42, AC-45)

1. Merge `taskUpdates()`, `bucketUpdates()`, `scheduleUpdates()`, `dayUpdates()`. Gate as in 6.4. Drop equal consecutive values.
2. If `currentSprint.start != sprintStart` or the check period no longer applies (for example a clock set back before the check day), emit `.ended` and finish.
3. Otherwise `placed` -> `SprintCheckPolicy.undecided(placed)` -> `TaskOrderingPolicy.deadlineOrderFirmFirst` (7.2) -> emit `.snapshot`.

Because the list is rebuilt from `taskUpdates()` on every change, edits show current values (AC-18), deleted tasks and tasks of a deleted bucket leave (AC-17), restored tasks come back (AC-42, AC-45), tasks done elsewhere leave (AC-16), expired tasks leave (AC-31), and tasks newly added to the sprint appear (AC-33).

### 6.8 Rollover of undecided tasks (SC 3.4; AC-7, AC-27, AC-35)

The check adds nothing to the day evaluation. The SP TSD's `SprintRolloverPolicy` (SP TSD 6.2) already gives the check's outcome, because "undecided" is "placement `.thisSprint`":
- An undecided task of the sprint that just ended has `sprintStart <= previousSprintStart`, so it is carried: `sprintStart = current.start`, `carriedCount += 1`, status unchanged (never done, never deleted) (AC-27).
- A task carried in the check already has `sprintStart == new current.start`, so it is left as is and keeps the count it got at the choice (AC-7).
- After missed sprints, the undecided tasks are carried once (+1 however many sprints passed), and tasks from a passed Next sprint section move without an increment (AC-35; SP AC-41, AC-57).
- Expiry runs first, so a task whose deadline passed is in Expired and is not carried (SC 3.5).
- The card memory of the ended sprint becomes stale (2, "stale"), so the card is gone (AC-41). An open S-03 closes on `wrapUpFlowUpdates` `.ended` (6.6).

This TSD requests no change to `SprintRolloverPolicy`. Its table tests gain the rows in section 11 so the check's cases are pinned.

---

## 7. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them. Time arrives as `today: CalendarDay`.

### 7.1 `NinetyPercentPolicy` (PATTERNS 5; SC 3.1, AC-25, AC-38; DECISIONS 2026-12-28 correction)
- `checkDayNumber(for length: SprintLength) -> Int` = `min((9 * days + 9) / 10, days - 1)` with `days = length.days`. The first term is ceil(0.9 × days) in integer arithmetic, so no floating point is involved. Results: 7 -> 6, 14 -> 13, 21 -> 19, 28 -> 26.
- `checkDay(of sprint: Sprint) -> CalendarDay` = `sprint.start.adding(days: checkDayNumber(for: sprint.length) - 1)`. It uses `sprint.length`, the length in force when the sprint began, never `schedule.nextLength` (AC-25).
- `isInCheckPeriod(_ sprint: Sprint, today: CalendarDay) -> Bool` = `checkDay(of: sprint) <= today && today <= sprint.lastDay`. The period begins at local midnight of the check day because days are whole `CalendarDay`s (SC 3.1).
- Invariant: `checkDayNumber < days` for every allowed length (AC-38).

### 7.2 `SprintCheckPolicy` (SC 3.2; AC-3, AC-31, AC-32)
- `isUndecided(_ task: Task, placement: SprintPlacement) -> Bool`: `placement == .thisSprint && task.status == .open && task.expiredOn == nil`. Expiry clears membership (SP TSD 6.9), so the last test is defensive.
- `undecided(_ placed: [PlacedTask]) -> [PlacedTask]`: the `isUndecided` ones. Done tasks, Next sprint tasks, tasks in no sprint and expired tasks are never included (AC-3, AC-31).
- Order: CoreInteractor then applies `TaskOrderingPolicy.deadlineOrderFirmFirst` (section 13, BT 1): deadline day ascending; Someday last; on the same day Firm before Soft (AC-32); then `createdAt` ascending; then `id`. The last two are the tie-break PF-3 of the SC UX doc proposes (section 15, point 4).

### 7.3 `SprintCarryPolicy` (SC 3.3 "Carry into next sprint"; AC-6, AC-19, AC-29)
- `carry(_ task: Task, placement: SprintPlacement, schedule: SprintSchedule) -> Result<Task, SprintCheckError>`.
- `.thisSprint` and open -> `sprintMembership = SprintMembership(sprintStart: schedule.currentSprint.nextSprintStart, carriedCount: (old count) + 1)`. Nothing else changes: bucket, effort, deadline, title, `planningMemory` stay (AC-6, AC-19).
- Anything else -> `.noLongerUndecided`.
- There is no limit on the count and no flag for repeated carries (AC-29).
- This is the only way to move a task from this sprint to the next. `SprintMembershipPolicy.pull` still rejects that move everywhere else (SP AC-44).

### 7.4 `WrapUpCardPolicy` (SC 3.1; AC-1, AC-14, AC-15, AC-33, AC-39, AC-41, AC-43, AC-44)
- `evaluate(currentSprint: Sprint, today: CalendarDay, memory: WrapUpCardMemory?, unfinishedCount: Int, suggestionCount: Int) -> WrapUpCardEvaluation`.
- Let `inPeriod = NinetyPercentPolicy.isInCheckPeriod(currentSprint, today:)`, `current = memory` if `memory?.sprintStart == currentSprint.start`, else nil, and `something = unfinishedCount > 0 || suggestionCount > 0`.

| inPeriod | current memory | something | card | memoryToRecord |
|---|---|---|---|---|
| no | any | any | nil | nil |
| yes | none | yes | full | `(start, isCompact: false)`: the card now exists (AC-1, AC-43) |
| yes | none | no | nil | nil (AC-15) |
| yes | full | yes | full | nil |
| yes | full | no | compact | `(start, isCompact: true)` (AC-44) |
| yes | compact | any | compact | nil (AC-14, AC-33, AC-41) |

- Title rule (both presentations): `unfinishedCount > 0` -> `.wrapUpThisSprint`; else `suggestionCount > 0` -> `.planNextSprint`; else `.wrapUpThisSprint` (AC-39; APP-FLOW 4.3 "when nothing is left to show it reads 'Wrap up this sprint'").
- Start rule (APP-FLOW S-03): `startStep(unfinishedCount:, suggestionCount:) -> WrapUpStep`: `unfinishedCount > 0` -> `.sprintCheck`; else `suggestionCount > 0` -> `.planning(.planNextSprint)`; else `.sprintCheck` (shows "Nothing left to decide.").
- A compact card never becomes full again for that sprint. New arrivals change only its counts and title (AC-33: no new prompt).
- The policy needs no "is this sprint 1" input. The check day is never day 1 or 2, so a card never appears for this-sprint planning (PL AC-27, AC-38).

### 7.5 Carried count rules (SC 3.3, 3.4; AC-6, AC-7, AC-29, AC-35, AC-40)

`SprintMembership.carriedCount` changes only here:

| Event | Rule | Where |
|---|---|---|
| Carry in the check | +1 | `SprintCarryPolicy` |
| Sprint ends, task undecided | +1 | `SprintRolloverPolicy` (SP) |
| Missed sprints, task undecided | +1 once | `SprintRolloverPolicy` (SP) |
| Task in a passed sprint's Next sprint section | unchanged | `SprintRolloverPolicy` (SP); see 15 point 1 |
| Next sprint task at a normal rollover | unchanged | no rule applies |
| Send back to bucket (check, This or Next sprint section) | 0 | membership nil writes 0 (SP TSD 3) |
| Added to a sprint (picker, O-3, offer, planning) | starts at 0 | `SprintMembershipPolicy.pull` (SP) |
| Done, un-done, edited | unchanged | membership kept |
| Deleted, then Undo | restored | the restored `Task` value (BT) |
| Expired while in a sprint | 0 | membership nil writes 0 (SP TSD 3, 6.9); see 15 point 2 |

Display: "Carried once" / "Carried 2 times" via `TaskRowDisplayMapper.carriedText` (SP TSD 12, BT 8). Count 0 shows nothing (AC-40).

### 7.6 Reused, unchanged
`TaskCompletionPolicy`, `SprintPlacementPolicy`, `TaskOrderingPolicy` (plus the BT 1 addition), `EffortPolicy` (BT TSD); `SprintMembershipPolicy`, `SprintRolloverPolicy`, `SprintWindowPolicy`, `PlanningEntryPolicy` (SP TSD); `PlanningWindowPolicy`, `PlanningSuggestionPolicy` through `nextSprintSuggestions` (PL TSD).

---

## 8. Feature interactor protocols (exact signatures)

All `@MainActor`, in `Features/Sprint/`, domain types only. Streams emit the current value on subscription, then on every relevant change, with equal consecutive values dropped.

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

// Features/Sprint/MySprintInteractor.swift  (SP TSD protocol; addition)
@MainActor
protocol MySprintInteractor {
    // ... SP TSD members unchanged ...
    func dismissWrapUpCard(for sprintStart: CalendarDay) async throws     // "Not now"; throws PersistenceError
}

// Features/App/AppLaunchInteractor.swift  (BT / SP TSD protocol; addition)
@MainActor
protocol AppLaunchInteractor {
    // ... BT and SP TSD members unchanged ...
    func observeWrapUpCard() async                                       // card recorder; runs until cancelled
}
```

The check protocol has no edit, delete, bulk or create method (AC-37; SC 3.3 "no shortcuts"). There is no entry point that opens the check other than the card (AC-2).

### 8.1 Builders (PATTERNS 7)

```swift
// Features/Sprint/WrapUpFlowBuilder.swift
struct WrapUpLaunch: Hashable, Identifiable {          // also the sheet item in MySprintView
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
    let onFlowClosed: @MainActor () -> Void           // called once when the sheet closes by any means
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
).makeHostedStep() -> WrapUpHostedStep                 // onFlowClosed is a no-op: the check records nothing on close
```

App builds `stepBuilder`:
- `.sprintCheck` -> `SprintCheckBuilder(interactor: core, sprintStart: launch.sprintStart, actions:).makeHostedStep()`;
- `.planning(mode)` -> `SprintPlanningBuilder(interactor: core, mode:, pickerBuilder:, closeFlow: actions.closeFlow).makeHostedStep()`, whose `onFlowClosed` is `PlanningViewModel.leave()` (PL TSD 8.1; section 13, PL 1).

App passes the one `CoreInteractor`. `MySprintView` receives `WrapUpFlowBuilder` as a closure `(WrapUpLaunch) -> AnyView` (SP TSD 7 technique), so `MySprintViewModel` sees only `MySprintInteractor`.

---

## 9. ViewModels, state and display models

All `@MainActor @Observable final class`, each holding only its feature protocol. Strings are produced in the ViewModel or in a pure mapper; Views only lay out. Dates use `DayFormatter` (SP TSD 8). Copy is from APP-FLOW (S-03, S-03a, 4.3) and, where APP-FLOW is silent, the SC and PL UX docs (Draft).

### 9.1 Card in `MySprintViewModel` (SP TSD 8.3, extended)

```swift
struct WrapUpCardDisplay: Hashable {
    enum Style: Hashable { case full, compact }
    let style: Style
    let title: String                    // "Wrap up this sprint" | "Plan next sprint"
    let detail: String                   // see rules below
    let accessibilityLabel: String       // "Wrap up this sprint, 3 tasks to decide, 2 tasks due in the next sprint"
    let accessibilityHint: String        // "Opens the sprint check" | "Opens planning for the next sprint"
    let showsNotNow: Bool                // true only for .full
    let notNowHint: String               // "Keeps this as a row at the top of My Sprint"
}
```

`WrapUpCardDisplayMapper` (Features/Sprint, pure): `WrapUpCard -> WrapUpCardDisplay`.
- Title from `WrapUpCardTitle`.
- Detail:
  - `unfinishedCount > 0`: the non-zero parts of "1 task to decide" / "3 tasks to decide" and "1 task due in the next sprint" / "2 tasks due in the next sprint", joined with " · ";
  - `unfinishedCount == 0 && suggestionCount > 0`: "1 task is due in the next sprint." / "2 tasks are due in the next sprint.";
  - nothing left: "Nothing left to decide".
- Accessibility label: title and parts joined with ", ". The button trait reads "button".
- Hint: `startStep == .sprintCheck` -> "Opens the sprint check"; otherwise "Opens planning for the next sprint".

`MySprintViewModel` additions:
- `card: WrapUpCardDisplay?` from `snapshot.wrapUpCard`.
- `openWrapUp()`: `presented = .wrapUp(WrapUpLaunch(sprintStart: card.sprintStart, rootStep: card.startStep))`, using the latest snapshot (start rule, AC-14, AC-41).
- `openPlanning()` (SP TSD): `presented = .wrapUp(WrapUpLaunch(sprintStart: snapshot.sprint.start, rootStep: .planning(snapshot.planningEntry)))`.
- `dismissCard()`: calls `dismissWrapUpCard(for:)`. On `PersistenceError`, `alert` = O-5 action variant "Nothing was changed. Try again." with a retry closure; the card stays full until the stream says otherwise.
- There is no check entry in the More menu (AC-2).

### 9.2 `WrapUpFlowViewModel` (S-03 container)

- `init(interactor: WrapUpFlowInteractor, launch: WrapUpLaunch)`.
- `path: [WrapUpStep]` (pushed steps; the root is `launch.rootStep`).
- `shouldDismiss: Bool`: the View then calls `dismissSheet()`.
- Private `closeReason: CloseReason?` (`.user`, `.system`) and `onFlowClosedHandlers: [WrapUpStep: () -> Void]`, filled by the View as it builds each hosted step once (cached in `@State`), and removed when that step is popped.
- Intents:
  - `start()`: the View's `.task`; follows `wrapUpFlowUpdates(for: launch.sprintStart)`. On `.ended`: `finish(.system)`.
  - `push(_ step:)`: appends to `path`. Used by `pushPlanningNextSprint`.
  - `closeTapped()`: `finish(.user)`. Bound to every step's Close and to `WrapUpFlowActions.closeFlow`.
  - `sheetDidDisappear()`: the View's `.onDisappear` on the NavigationStack, which runs for swipe down too. It calls `finish(.user)` unless a reason is already set.
- `finish(_ reason:)` is idempotent. It calls every live step's `onFlowClosed` once, then, only for `.user`, awaits `closeWrapUpFlow(for:)`, then sets `shouldDismiss = true`.
- No alert: closing never shows an error (AC-13).
- Every step's navigation bar has "Close" (system close role). Pushed steps have the system Back button.

### 9.3 `SprintCheckViewModel` (S-03a)

- `init(interactor: SprintCheckInteractor, sprintStart: CalendarDay)`.
- `state: State` = `.loading` | `.populated(SprintCheckDisplay)` | `.nothingLeft(SprintCheckCompleteDisplay)` | `.ended`. In `.ended`, the View shows nothing new; the container closes through its own stream (9.2).
- `inFlight: Set<TaskID>`: a row's three buttons are disabled from the tap until the row leaves or the call fails, so a double tap applies one choice. Other rows stay usable (AC-12).
- `alert: SaveErrorAlert?`: O-5 action variant, title "Couldn't save", message "Nothing was changed. Try again.", "Try Again" repeats the same `applyChoice` for the same task and choice; "OK" closes it and the row stays (AC-23).
- `announcement: String?`: set when the snapshot after a successful choice no longer contains the row.

```swift
struct SprintCheckDisplay: Hashable {
    let title: String                    // "Wrap up this sprint"
    let headerText: String               // "Choose what happens to each unfinished task. Carry moves it to the next sprint now. Anything you leave is carried when this sprint ends."
    let footerText: String               // "Done tasks need no decision."
    let rows: [SprintCheckRowDisplay]
    let nextButtonTitle: String          // "Next: plan next sprint" (always enabled)
    let nextButtonHint: String           // "Undecided tasks stay in this sprint."
}

struct SprintCheckRowDisplay: Identifiable, Hashable {
    let id: TaskID
    let title: String                    // never truncated
    let metaText: String                 // "2h · Firm · Due Sat 12 Jan · Work · Carried once" (AC-4)
    let firmLabel: String?               // "Firm" or nil
    let accessibilityLabel: String       // "Call bank. 2 hours, Firm, due Saturday 12 January. Work. Carried once."
    let choices: [SprintCheckChoiceDisplay]   // always the three, in SprintCheckChoice.allCases order
    let isBusy: Bool                     // id in inFlight
}

struct SprintCheckChoiceDisplay: Hashable {
    let choice: SprintCheckChoice
    let title: String                    // "Done" | "Carry to next sprint" | "Send back to bucket"
    let accessibilityLabel: String       // "Done, Call bank"
    let accessibilityHint: String        // "Moves it to Done in this sprint." | "Moves it to the next sprint now." | "Takes it out of the sprint. It stays in Work."
}

struct SprintCheckCompleteDisplay: Hashable {
    let title: String                    // "Nothing left to decide."
    let planButtonTitle: String          // "Plan next sprint"
    let planButtonHint: String           // "Opens planning for the next sprint"
    let showsNextToolbar: Bool           // SC UX doc SC-D2, open; false (option A) until decided
}
```

Rules:
- `SprintCheckChoiceDisplay` has no style, emphasis, default or selection field. The View draws all three with one borderless style (APP-FLOW S-03a, D-6 A), so none can be preselected or emphasised (AC-28). Symbols are not shown until SC UX doc SC-D1 is decided; adding them is one `systemImage` field with the same style for all three.
- The row has no tap action, no swipe, no context menu, and no custom action other than the three choices (AC-37).
- Row text comes from `TaskRowDisplayMapper` with the new `.sprintCheck` context (section 13, BT 2): no done button, no badge, carried text shown, Firm label as everywhere (AC-4, BT AC-26).
- State choice: `items.isEmpty` -> `.nothingLeft`; otherwise `.populated`. One shared state for "all decided", "reopened with nothing to decide" and "nothing was unfinished" (AC-24, AC-44; SC 3.7). No summary of outcomes anywhere.
- Announcements (normal priority): "Call bank, marked done" / "Call bank, carried to next sprint" / "Call bank, sent back to Work"; when the list became empty: the same plus " Nothing left to decide.". Live changes the user did not make post a layout change only.

Intents:
- `start()`: the View's `.task`; follows `sprintCheckUpdates(for: sprintStart)`.
- `choose(_ choice:, for id:)`: inserts into `inFlight`, calls `applyChoice`, and removes from `inFlight` when the row leaves or the call fails.
- The View binds "Next: plan next sprint" and "Plan next sprint" to `actions.pushPlanningNextSprint` and "Close" to `actions.closeFlow`. The ViewModel holds no navigation closures.

Error mapping:
- `PersistenceError` -> `alert`.
- `SprintCheckError.noLongerUndecided`, `SprintCheckError.checkNotAvailable`, `TaskActionError.taskNotFound` -> ignored silently. The stream already shows the truth (SP TSD 9.2 approach).

---

## 10. Error handling

### 10.1 Types (Domain/Entities)

```swift
enum SprintCheckError: Error, Equatable {
    case checkNotAvailable      // not in the check period, or the sprint is no longer current
    case noLongerUndecided      // the task was decided, deleted or expired before the write
}
```

Reused: `PersistenceError`, `TaskActionError`, `UndoError` (BT and SP TSDs).

### 10.2 Surfacing
- A choice fails to save: O-5 action variant in S-03a. The Manager rolled back, so nothing is half applied. Every earlier choice was its own save and stays (AC-23).
- "Not now" fails: O-5 action variant in My Sprint; the card stays full.
- Closing S-03 fails to record the dismissal: logged only (AC-13). Cost: the card is full again next time.
- The recorder fails: logged, retried on the next emission. Cost: at worst the card shows its full state until the write succeeds.
- Guards (`SprintCheckError`, `taskNotFound`): silent.
- Stream read failures: keep the last good value and log (BT TSD 9.2).

### 10.3 Races
- **A choice and the day evaluation.** `applyChoice` runs `ensureDayEvaluated()` first and then writes with plain `update` after a fresh read. The rollover cannot carry a task the user just decided, and a choice can never be applied to the old sprint after midnight.
- **"Not now" or Close versus the recorder.** User writes use `setWrapUpCardMemory` (latest wins). The recorder uses `replaceWrapUpCardMemory`, so it can never turn a compact card back to full.
- **Two choices at once on different rows.** Each is one task write on the main actor; they are independent (AC-12).
- **The same task decided in S-02 while the check is open.** The second write fails the `isUndecided` guard and is ignored; the row has already left.

---

## 11. Testing approach (PATTERNS 10)

- **Policies**, table-driven, `Tests/Domain/Policies/`:
  - `NinetyPercentPolicyTests`: 1 to 4 weeks; the day before, on, and after the check day; the last day; the day after the last day; a schedule whose `nextLength` differs from the current length.
  - `SprintCheckPolicyTests`: every placement, done, expired.
  - `SprintCarryPolicyTests`: count 0 -> 1, 2 -> 3; every non-`.thisSprint` placement rejected; attributes unchanged.
  - `WrapUpCardPolicyTests`: every row of the 7.4 table, the title rule, the start rule, a stale memory from the previous sprint.
  - `TaskOrderingPolicyTests` additions for `deadlineOrderFirmFirst`.
  - `SprintRolloverPolicyTests` additions (SP suite): `carriedInCheck_keepsCountAtRollover`, `undecided_carriedPlusOne_neverDone`, `missedSprints_undecidedCarriedOnce`.
- **CoreInteractor**, with `FakeTaskManager`, `FakeBucketManager`, `FakeSprintManager` (card memory with a controllable compare-and-set), `FakeTransientBarManager`, `FakeDayManager`:
  - `CoreInteractorSprintCheckTests`;
  - `CoreInteractorWrapUpCardTests` (recorder, evaluation, dismissal);
  - `CoreInteractorWrapUpFlowTests`;
  - additions to `CoreInteractorMySprintTests` and `CoreInteractorDayEvaluationTests`.
- **ViewModels**: `SprintCheckViewModelTests` (`FakeSprintCheckInteractor`), `WrapUpFlowViewModelTests` (`FakeWrapUpFlowInteractor`), `MySprintViewModelTests` additions (`FakeMySprintInteractor`), `WrapUpCardDisplayMapperTests`. Formatting is pinned to en_GB.
- **Managers**: `SwiftDataSprintManagerTests` additions (card memory mapping, compare-and-set, relaunch on an on-disk temporary store); `SwiftDataTaskManagerTests` (choices survive relaunch).
- **XCUITest** `SprintCheckUITests`, with a fixed clock on the check day and an in-memory store via launch arguments (BT TSD 10):
  - the card opens the check;
  - done, carry and send back;
  - Close, then reopen from the compact row;
  - relaunch keeps choices and the compact card;
  - the "Nothing left to decide." state;
  - a deletion Undo from S-02 restoring a row in the open check.

---

## 12. Acceptance criteria coverage

| AC | Type(s) that implement it | Test(s) that cover it |
|---|---|---|
| AC-1 | `NinetyPercentPolicy`, `WrapUpCardPolicy` (full, `.wrapUpThisSprint`, start `.sprintCheck`), `MySprintViewModel.openWrapUp` | `WrapUpCardPolicyTests.checkDay_unfinished_noMemory_fullWrap_recordsShown`; `CoreInteractorMySprintTests.test_checkDayBegins_snapshotHasFullWrapCard`; `MySprintViewModelTests.test_openWrapUp_unfinished_presentsFlowOnSprintCheck`; UI `SprintCheckUITests.test_checkDay_cardOpensCheck` |
| AC-2 | `WrapUpCardPolicy` (no card outside the period); `applyChoice` guard; no check entry in the More menu | `WrapUpCardPolicyTests.beforeCheckDay_noCard_noRecord`; `CoreInteractorSprintCheckTests.test_applyChoice_beforeCheckDay_throwsCheckNotAvailable_noWrite`; `MySprintViewModelTests.test_moreMenu_hasNoCheckEntry` |
| AC-3 | `SprintCheckPolicy.undecided`, `sprintCheckUpdates` | `SprintCheckPolicyTests.onlyThisSprintOpen_listed_doneNextNoneExpiredExcluded`; `CoreInteractorSprintCheckTests.test_snapshot_listsExactlyUndecidedTasks` |
| AC-4 | `TaskRowDisplayMapper` (`.sprintCheck`), `SprintCheckRowDisplay` | `SprintCheckViewModelTests.test_row_titleEffortTypeDateBucket_firmLabel`; `.test_softAndSomedayRows_noFirmLabel_noDate` |
| AC-5 | `applyChoice(.done)` -> `TaskCompletionPolicy` (`.thisSprint`), SP `SprintBoardPolicy` | `CoreInteractorSprintCheckTests.test_done_markedDone_inDoneSection_leavesCheck`; UI `SprintCheckUITests.test_done_rowLeaves_taskInDoneSection` |
| AC-6 | `applyChoice(.carryToNextSprint)` -> `SprintCarryPolicy` | `SprintCarryPolicyTests.carry_nextSprintStart_countPlusOne_attributesUnchanged`; `CoreInteractorSprintCheckTests.test_carry_inNextSprintSection_carried_notInActiveSprint`; UI `SprintCheckUITests.test_carry_rowInNextSprintSection_carriedOnce` |
| AC-7 | SP `SprintRolloverPolicy` (task at `current.start` untouched) | `SprintRolloverPolicyTests.carriedInCheck_keepsCountAtRollover`; `CoreInteractorDayEvaluationTests.test_carriedTask_afterRollover_inThisSprint_stillCarried` |
| AC-8 | `SprintCarryPolicy` keeps `bucketID`; BT `TaskRowDisplayMapper.badgeText` (`.nextSprint`) | `CoreInteractorSprintCheckTests.test_carry_bucketDetailShowsNextSprintBadge`; `TaskRowDisplayMapperTests.test_badges_thisSprint_nextSprint_carriedOrNot` (BT) |
| AC-9 | `applyChoice(.sendBackToBucket)` -> SP `SprintMembershipPolicy.sendBack` | `CoreInteractorSprintCheckTests.test_sendBack_outOfSprint_notDone_inBucket_attributesUnchanged` |
| AC-10 | `applyChoice` writes one task | `CoreInteractorSprintCheckTests.test_eachChoice_updatesOnlyThatTask` (fake records every write) |
| AC-11 | No code path changes a task without a user action except `evaluateDay`; the recorder writes card memory only | `CoreInteractorWrapUpCardTests.test_recorder_neverWritesTasks`; `CoreInteractorSprintCheckTests.test_openCheck_noChoice_noTaskWrite` |
| AC-12 | Per-task `applyChoice`; `inFlight` per row | `SprintCheckViewModelTests.test_choiceOnOneRow_othersStayEnabled`; `CoreInteractorSprintCheckTests.test_threeTasks_threeDifferentChoices_allApplied` |
| AC-13 | `WrapUpFlowViewModel.finish(.user)`; `closeWrapUpFlow` never throws; each choice is its own save | `WrapUpFlowViewModelTests.test_close_callsCloseWrapUpFlow_noAlert`; `CoreInteractorWrapUpFlowTests.test_closeAfterSomeChoices_choicesKept_cardCompact` |
| AC-14 | `WrapUpCardPolicy` (compact memory), start rule; `SprintCheckPolicy` keeps undecided tasks listed | `WrapUpCardPolicyTests.compactMemory_unfinished_compactWrap_startCheck`; `CoreInteractorWrapUpFlowTests.test_closeUndecided_tasksStillThisSprint_cardCompact_reopenListsThem`; UI `SprintCheckUITests.test_close_reopenFromCompactRow` |
| AC-15 | `WrapUpCardPolicy` (nothing to show -> nil; suggestions only -> plan) | `WrapUpCardPolicyTests.checkDay_nothingUnfinished_noSuggestions_noCard`; `.checkDay_allDone_suggestions_fullPlan` |
| AC-16 | `sprintCheckUpdates` rebuilt from `taskUpdates()` | `CoreInteractorSprintCheckTests.test_markedDoneInMySprint_notListed` |
| AC-17 | Same; BT deletion | `CoreInteractorSprintCheckTests.test_taskDeleted_leavesList`; `.test_bucketDeleted_itsTasksLeaveList` |
| AC-18 | Same; ordering re-applied | `CoreInteractorSprintCheckTests.test_taskEdited_currentValuesAndNewPosition`; `SprintCheckViewModelTests.test_snapshotChange_rowTextUpdates` |
| AC-19 | `SprintCarryPolicy`, SP `sendBack` change membership only | `SprintCarryPolicyTests.carry_deadlineUnchanged`; `SprintMembershipPolicyTests.sendBack_thisAndNext_clearsMembershipOnly` (SP); `CoreInteractorSprintCheckTests.test_carryAndSendBack_deadlineTypeAndDateUnchanged` |
| AC-20 | No networking import or entitlement in any check type | Review checklist; UI `SprintCheckUITests` run with no network client |
| AC-21 | The card is an in-app row; no notification or permission API; no usage-description keys | Review checklist; UI `SprintCheckUITests.test_checkDay_cardOpensCheck` asserts no system alert |
| AC-22 | `SwiftDataTaskManager` (status, membership, count), `SwiftDataSprintManager` (card memory) | `SwiftDataTaskManagerTests.test_checkChoices_surviveContainerRecreation`; `SwiftDataSprintManagerTests.test_wrapUpCardMemory_survivesContainerRecreation`; UI `SprintCheckUITests.test_relaunch_choicesKept_cardCompact` |
| AC-23 | `SprintCheckViewModel.alert` with retry; Manager rollback | `SprintCheckViewModelTests.test_choiceFails_alert_rowStays_retrySucceeds`; `.test_choiceFails_earlierChoicesUntouched`; `SwiftDataTaskManagerTests.test_failedSave_rollsBack` (BT) |
| AC-24 | `SprintCheckViewModel` `.nothingLeft`; no summary type exists | `SprintCheckViewModelTests.test_lastRowLeaves_nothingLeft_noSummary_closeAvailable`; UI `SprintCheckUITests.test_allDecided_showsNothingLeft` |
| AC-25 | `NinetyPercentPolicy.checkDay` uses `sprint.length` | `NinetyPercentPolicyTests.pendingLengthChange_usesActiveSprintLength`; `CoreInteractorMySprintTests.test_lengthChangedMidSprint_cardOnOriginalCheckDay` |
| AC-26 | As AC-11: no task write until sprint end or a user action | `CoreInteractorWrapUpCardTests.test_checkPeriod_noUserAction_tasksUnchanged_untilRollover` |
| AC-27 | SP `SprintRolloverPolicy` (+1, status kept) | `SprintRolloverPolicyTests.undecided_carriedPlusOne_neverDone`; `CoreInteractorDayEvaluationTests.test_sprintEnds_undecidedCarried_noneDeletedOrDone` |
| AC-28 | `SprintCheckChoiceDisplay` (three, fixed order, no emphasis field); one style in the View | `SprintCheckViewModelTests.test_row_hasThreeChoicesInOrder_noneSelected`; UI `SprintCheckUITests.test_threeChoices_sameStyle_noneSelected` (no selected trait, equal frames) |
| AC-29 | `SprintCarryPolicy` (+1, no limit); `TaskRowDisplayMapper.carriedText` | `SprintCarryPolicyTests.carriedTwice_carriedAgain_countThree`; `TaskRowDisplayMapperTests.test_carriedText_onceAndTwoTimes` (SP) |
| AC-30 | SP `sendBack` for `.nextSprint` | `CoreInteractorSprintCommandsTests.test_sendBackCarriedTask_leavesNextSprint_staysInBucket` (SP suite, new) |
| AC-31 | `ExpiryPolicy` clears membership (SP 6.9); `SprintCheckPolicy` | `SprintCheckPolicyTests.expiredTask_notListed`; `CoreInteractorSprintCheckTests.test_deadlinePassedBeforeCheckDay_notListed` |
| AC-32 | `TaskOrderingPolicy.deadlineOrderFirmFirst` | `TaskOrderingPolicyTests.deadlineOrderFirmFirst_soonestFirst_firmBeforeSoft_somedayLast` |
| AC-33 | `sprintCheckUpdates`; `WrapUpCardPolicy` writes nothing once memory exists | `CoreInteractorSprintCheckTests.test_taskAddedWhileOpen_listed`; `WrapUpCardPolicyTests.existingMemory_newUnfinished_noRecord_presentationUnchanged` |
| AC-34 | SP `markNotDone`; `SprintCheckPolicy` lists it again | `CoreInteractorSprintCheckTests.test_doneFromCheck_markNotDone_listedAgain`; `MySprintViewModelTests.test_doneCheckmark_callsMarkNotDone_rowTap_opensEditorOnly` (SP) |
| AC-35 | `applyChoice` / `sprintCheckUpdates` reject other sprints; SP rollover; stale card memory | `CoreInteractorDayEvaluationTests.test_missedSprints_noCardForEndedSprint_undecidedCarriedOnce_nextSectionUnmarked`; `WrapUpCardPolicyTests.staleMemory_treatedAsNone` |
| AC-36 | `applyChoice` never calls `showUndo` | `CoreInteractorSprintCheckTests.test_eachChoice_noTransientBar_noOtherTaskChanged` |
| AC-37 | `SprintCheckInteractor` has no edit method; `SprintCheckRowDisplay` has no tap or edit action | Review checklist; `SprintCheckViewModelTests.test_row_offersOnlyThreeChoices_noEdit` |
| AC-38 | `NinetyPercentPolicy.checkDayNumber` | `NinetyPercentPolicyTests` rows 7 -> 6, 14 -> 13, 21 -> 19, 28 -> 26; `.everyLength_checkDayBeforeLastDay` |
| AC-39 | `WrapUpCardPolicy` title rule; `WrapUpCardDisplayMapper` | `WrapUpCardPolicyTests.titleRule_unfinished_wrap_onlySuggestions_plan`; `WrapUpCardDisplayMapperTests.test_planVariant_detailCopy`; `MySprintViewModelTests.test_openWrapUp_onlySuggestions_presentsPlanningRoot` |
| AC-40 | SP `sendBack` (count 0), SP `pull` (starts at 0) | `SprintMembershipPolicyTests.sendBackCarried_thenPull_countZero` (SP); `CoreInteractorSprintCheckTests.test_carriedTwice_sendBack_readd_noCarriedMark` |
| AC-41 | `WrapUpCardPolicy` (compact memory; out of period -> nil); `dismissWrapUpCard` | `CoreInteractorWrapUpCardTests.test_notNow_compactUntilSprintEnds_goneAfterRollover`; `MySprintViewModelTests.test_dismissCard_callsInteractor_compactRowReopens` |
| AC-42 | `sprintCheckUpdates` on `taskUpdates()`; BT undo restore; BT O-1 hosting | `CoreInteractorSprintCheckTests.test_undoDeletion_restoredTaskListedAgain`; UI `SprintCheckUITests.test_undoFromMySprint_whileCheckOpen_rowReturns` |
| AC-43 | `WrapUpCardPolicy` (no memory, something arrives -> full, record) and recorder | `WrapUpCardPolicyTests.noMemory_somethingArrives_full_recordsShown`; `CoreInteractorWrapUpCardTests.test_unfinishedAddedAfterCheckDayBegan_cardAppearsFull`; `.test_deadlineEditedIntoNextSprint_cardAppearsPlan` |
| AC-44 | `WrapUpCardPolicy` (full and nothing -> compact, record); start rule `.sprintCheck`; `.nothingLeft` | `WrapUpCardPolicyTests.fullMemory_nothingLeft_compact_recordsCompact`; `CoreInteractorWrapUpCardTests.test_allHandled_compactUntilSprintEnds`; `SprintCheckViewModelTests.test_emptySnapshot_nothingLeft` |
| AC-45 | BT `TransientBarTimingPolicy`; `closeWrapUpFlow` and reads do not call `recordDataChange()`; BT undo restores | `CoreInteractorWrapUpFlowTests.test_withAT_closeFlow_doesNotEndToast`; `CoreInteractorSprintCheckTests.test_withAT_undoDeletion_restoresIntoList` |
| AC-46 | Recorder and My Sprint stream listen to `dayUpdates()`; SP `DayManager` triggers | `CoreInteractorMySprintTests.test_dayBecomesCheckDay_cardAppears_withoutRelaunch`; `CoreInteractorWrapUpCardTests.test_appBecomesActiveOnCheckDay_recorderRecords` |
| AC-47 | BT `TaskCompletionPolicy` guard; mapper `canMarkDone` false for `.nextSprint` | `TaskCompletionPolicyTests.nextSprint_isRejected` (BT); `CoreInteractorSprintCheckTests.test_carried_markDoneRejectedUntilNextSprintStarts` |
| AC-48 | 6.2: closing the flow and "Not now" are not data changes; a choice is | `CoreInteractorWrapUpFlowTests.test_withAT_leaveCheck_toastStays`; `CoreInteractorSprintCheckTests.test_withAT_choice_endsToast`; `CoreInteractorWrapUpCardTests.test_withAT_notNow_doesNotEndToast` |

---

## 13. Changes to other TSDs

Not edited here; the owner of each TSD applies or rejects them. All are additive.

### Buckets and Tasks TSD (`docs/tsd/buckets-and-tasks.md`)
1. **`TaskOrderingPolicy.deadlineOrderFirmFirst(_ tasks: [Task]) -> [Task]`**: deadline day ascending, Someday last, Firm before Soft on the same day, then `createdAt`, then `id`. It is used by the check (SC AC-32). It is the same rule as `PlanningSuggestionPolicy.suggestions`, so planning may reuse it (PL 2 below).
2. **`TaskRowContext.sprintCheck`** for `TaskRowDisplayMapper`: no badge, `canMarkDone` false (no done button), `carriedText` shown, Firm label as usual. The accessibility label follows SC UX doc 2.6 ("Call bank. 2 hours, Firm, due Saturday 12 January. Work. Carried once.").
3. **`SprintMembership.carriedCount`**: its comment points to this TSD section 7.5 for the rules. No field change.

### Sprints TSD (`docs/tsd/sprints.md`)
1. **`SprintManager`** gains `wrapUpCardMemory()`, `wrapUpCardMemoryUpdates()`, `setWrapUpCardMemory(_:)`, `replaceWrapUpCardMemory(expected:with:)` (section 5), with the new `WrapUpCardRecord` (section 4).
2. **`MySprintSnapshot.wrapUpCard`** is filled by `+MySprint` from `wrapUpCardEvaluation(...).card`. `mySprintUpdates()` merges `wrapUpCardMemoryUpdates()`.
3. **`MySprintInteractor.dismissWrapUpCard(for:)`** (section 8). It is not a data change (6.2), which is an exception to SP TSD 5.2 "every mutating method … calls `recordDataChange()`". That rule should read "every method that changes task, bucket or sprint data".
4. **`MySprintSheet`**: `.wrapUp` becomes `.wrapUp(WrapUpLaunch)`, and `.planning(PlanningEntry)` is replaced by `.wrapUp(WrapUpLaunch(rootStep: .planning(entry)))`. This is how the PL TSD's SP 3 ("App builds it as the S-03 container with S-03b as its root") is built. `MySprintViewModel` gains `card: WrapUpCardDisplay?`, `openWrapUp()`, `dismissCard()` (section 9.1). `openPlanning()` builds the launch.
5. **`AppLaunchInteractor.observeWrapUpCard()`**. `RootViewModel.start()` runs it in the same task group as `observeDayChanges()`, so both are cancelled with the scene.
6. **Tests**: `SprintRolloverPolicyTests` and `CoreInteractorDayEvaluationTests` gain the rows named in sections 11 and 12, and `CoreInteractorSprintCommandsTests.test_sendBackCarriedTask_leavesNextSprint_staysInBucket`. No rule change to `SprintRolloverPolicy`.
7. **SP TSD 12, "Expected of TSDs not written yet"** is met. Carry sets `sprintStart = current.nextSprintStart` and `carriedCount += 1` through `SprintCarryPolicy`, after `ensureDayEvaluated()`. `WrapUpCard` and the card memory (stored by `SprintManager`) are defined here, and the card intent is on `MySprintInteractor`.

### Sprint Planning TSD (`docs/tsd/sprint-planning.md`)
1. **`SprintPlanningBuilder.makeHostedStep() -> WrapUpHostedStep`**: returns the S-03b view and `onFlowClosed: { viewModel.leave() }`. The builder's parameters are unchanged; App passes `closeFlow: actions.closeFlow`.
2. **Optional:** `PlanningSuggestionPolicy.suggestions` orders with `TaskOrderingPolicy.deadlineOrderFirmFirst` (BT 1). Behaviour is identical.
3. **PL TSD 13, "Expected of the Sprint check TSD"** is met: the card consumes `nextSprintSuggestions(tasks:buckets:schedule:today:)`; the container takes a root step, calls each hosted step's `onFlowClosed` when the sheet closes by any means, and provides `closeFlow`; the start rule uses the same count.

---

## 14. Fit with PATTERNS.md

- **Layers**: View -> ViewModel -> feature protocol -> CoreInteractor -> Managers -> Services. `SprintCheckViewModel`, `WrapUpFlowViewModel` and `MySprintViewModel` each know only their own protocol. Steps and the container are passed in as builder closures from App. The container holds only opaque `onFlowClosed` closures, never another protocol (PATTERNS 1, 7).
- **CoreInteractor.swift** is unchanged. Conformances are in `+SprintCheck` and `+WrapUpFlow`; shared logic is in the private helper extension `+WrapUpCard`. Each is under about 200 lines (PATTERNS 3).
- **Model kinds**: `WrapUpCardMemory` and `WrapUpCard` are domain values. `WrapUpCardRecord` is a CloudKit-compatible persistence model seen only by `SwiftDataSprintManager`. Display models are in the ViewModel layer. No `@Query` (PATTERNS 4).
- **Policies**: `NinetyPercentPolicy` (named in PATTERNS 5), `SprintCheckPolicy`, `SprintCarryPolicy` and `WrapUpCardPolicy` are pure, take `today` as a parameter, and are called only by CoreInteractor. The card is a V1 in-app prompt produced by a Policy and surfaced through CoreInteractor, so a V2 notification can reuse `WrapUpCardPolicy` and `NinetyPercentPolicy` (PATTERNS 5).
- **Managers**: no Manager calls another. The card memory lives in `SprintManager`. Task writes go through `TaskManager`. CoreInteractor orders them (PATTERNS 2).
- **Dependencies, sync, notifications**: none added (PATTERNS 11, Deferred to V2).

Therefore no ADR.

---

## 15. Open points and interpretations (no FSD text changed)

1. **Count of a carried task that sat in a passed Next sprint section** (SC AC-35, SP AC-57; SC UX doc PF-1). The SP TSD keeps the count the check gave; this TSD follows it. A literal reading of "without a 'carried' mark" would reset it to 0. That is a product owner decision; if a reset is chosen, only one row of `SprintRolloverPolicy` changes.
2. **Count after expiry** (SC UX doc PF-2). Because a nil membership stores `carriedCount = 0` (SP TSD 3), a task that expires out of a sprint loses its count. This matches PF-2's proposal. If the product owner wants the count kept, `TaskRecord` needs to store the count apart from membership.
3. **When a card "exists"**. The recorder (6.4) records the card as soon as the rule holds while the app is running, whichever tab is shown. So if the user decides everything from My Buckets on the check day without opening My Sprint, they will still find the compact "Nothing left to decide" row. This reads SC 3.1 "the card appears at that moment" as "the moment the app evaluates it", not "the moment the user looks".
4. **Tie-break in the check list** (SC UX doc PF-3): creation date, then id, as in My Sprint and planning.
5. **SC UX doc decisions still open**: SC-D1 (symbols on the choices): not shown until decided; one field to add. SC-D2 (bottom toolbar in "Nothing left to decide."): `showsNextToolbar` is false until decided; one constant. SC-D3 (carried marker in My Buckets): BT `TaskRowDisplayMapper` `.myBuckets` context only; no domain change.
6. **Clock set back before the check day** while the check is open: the check and container streams emit `.ended`, so the sheet closes, and the card hides until the check day comes again. The card memory stays, so the card comes back in the same state. Nothing is written.
7. **Interaction with PL TSD open point 1** (leaving planning counts as skipping). If it stays as designed, closing the flow once from S-03b drops the card's suggestion count to 0. The card then goes compact by the 7.4 rule, which is consistent with "everything handled". No change here either way.
