Status: Draft

# TSD: Sprints

Sources: `docs/fsd/sprints.md` (Approved, "SP"), `docs/arch/PATTERNS.md` (law), `docs/tsd/buckets-and-tasks.md` (Draft, "BT TSD"; shared entities and names reused), `docs/design/ux/APP-FLOW.md` (Approved; S-01, S-02, S-04, S-05, S-06, O-1, O-5, Global states, 4.5), `docs/DECISIONS.md`. For consistency only: `docs/design/ux/sprints.md` (Draft, "SP UX doc"), `docs/fsd/sprint-check.md` ("SC"), `docs/fsd/sprint-planning.md` ("PL"), `docs/fsd/expired-bucket.md` ("EX").

This document says how V1 feature 2 is built: onboarding and the sprint length, the sprint schedule and its rollover, the date check (launch, foreground, midnight), pulling tasks in and sending them back, My Sprint, the Add tasks picker and Sprint settings. It completes `Sprint`, `SprintMembership`, `SprintManager` and `DayManager`, which the BT TSD left to this design.

No ADR was needed: everything below fits PATTERNS.md (section 13). Changes to the BT TSD are listed in section 12.

---

## 1. Scope

In scope: S-01 Onboarding; S-02 My Sprint (header, sections, rows, states, More menu entry label); S-04 Add tasks picker (My Sprint variant, reusable by planning); S-06 Sprint settings; the sprint schedule and rollover, including missed sprints; carrying at sprint end; the day evaluation at launch, on return to the foreground and at local midnight; what "Add to this sprint", "Add to next sprint", "Send back to bucket" and "Mark not done" do; a task created from My Sprint landing in the active sprint.

Owned by other TSDs and only called or reserved here:
- Sprint check TSD: the check day (`NinetyPercentPolicy`), the "Wrap up this sprint" card, its memory and lifecycle (SP AC-51, AC-58, AC-59), "Carry to next sprint", closing S-03 at rollover. This TSD reserves `MySprintSnapshot.wrapUpCard` and the card row in `MySprintViewModel`.
- Sprint planning TSD: suggestions, skip memory, S-03b and the "Added to next sprint" / "Added to this sprint" toasts. This TSD defines `PlanningEntryPolicy` (which More menu entry shows, SP AC-60) and the picker interactor that planning pushes.
- Expired bucket TSD: `ExpiryPolicy`, the Expired list, Extend. This TSD calls `ExpiryPolicy` inside the day evaluation and states what it needs from it (section 6.9).
- BT TSD: task editor, undo toasts and their timing, bucket deletion, `markDone`, the "Add to this sprint?" offer.

---

## 2. Domain entities (Domain/Entities, Foundation only)

All `struct`/`enum`, `Sendable`, `Hashable`. No SwiftUI, SwiftData or UIKit import. Entities from the BT TSD are reused unchanged unless section 12 says otherwise: `TaskID`, `BucketID`, `CalendarDay`, `Effort`, `Deadline`, `TaskStatus`, `SprintMembership`, `Task`, `Bucket`, `SprintPlacement`, `SprintSlot`, `PlacedTask`, `TaskEditorOrigin`.

```swift
/// Whole weeks, 1...4 (SP 3.1).
struct SprintLength: Hashable, Comparable, Sendable {
    let weeks: Int
    init?(weeks: Int)                                // nil outside 1...4
    static let allowedWeeks: ClosedRange<Int> = 1...4
    static let `default`: SprintLength               // 2 weeks
    var days: Int { weeks * 7 }
}

/// Completes the BT TSD's minimum Sprint (start, lastDay, nextSprintStart kept as is).
struct Sprint: Hashable, Sendable {
    let start: CalendarDay
    let length: SprintLength                         // the length in force when this sprint began
    let lastDay: CalendarDay                         // start + days - 1, inclusive (SP 3.3)
    let nextSprintStart: CalendarDay                 // lastDay + 1, no gap (SP AC-10)
}

/// The one persisted sprint state. There is no sprint history (SP 3.3).
struct SprintSchedule: Hashable, Sendable {
    let firstSprintStart: CalendarDay                // day onboarding finished; identifies sprint 1 (SP AC-60)
    let currentSprint: Sprint                        // exactly one active sprint (SP AC-11)
    let nextLength: SprintLength                     // latest choice; used by every sprint after the current one (SP AC-7, AC-9)
    let previousSprintStart: CalendarDay?            // current sprint start before the most recent rollover; nil in sprint 1
    let evaluatedThrough: CalendarDay                // latest day the day evaluation has been applied for
    var isFirstSprint: Bool { currentSprint.start == firstSprintStart }
}

/// "Day 5 of 14, last day Sat 12 Jan" (SP AC-5, AC-45).
struct SprintPosition: Hashable, Sendable {
    let dayNumber: Int                               // 1...lengthInDays (clamped, see 6.1)
    let lengthInDays: Int
    let lastDay: CalendarDay
}

/// "9 of 18h done" (SP AC-38). No capacity, no limit.
struct SprintEffortSummary: Hashable, Sendable {
    let doneHours: Int
    let totalHours: Int
    let includesOpenEnded: Bool                      // a 10-point ("10h+") task is counted; lets the UI choose DS-4 A or B
}

enum PlanningEntry: Hashable, Sendable { case planNextSprint, planThisSprint }   // More menu label (SP AC-60)

struct SprintLengthOption: Hashable, Sendable {
    let length: SprintLength
    let lastDay: CalendarDay                         // last day of a first sprint of that length starting today
}

enum AppRoute: Hashable, Sendable { case onboarding, main }
```

Read models built by CoreInteractor and returned by feature protocols:

```swift
struct OnboardingSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let options: [SprintLengthOption]                // 1, 2, 3, 4 weeks, in that order
}

struct MySprintSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let sprint: Sprint
    let position: SprintPosition
    let nextSprint: Sprint                           // starts sprint.nextSprintStart, uses schedule.nextLength
    let thisSprintTasks: [PlacedTask]                // placement .thisSprint, ordered (6.5)
    let nextSprintTasks: [PlacedTask]                // placement .nextSprint, ordered (6.5)
    let doneTasks: [PlacedTask]                      // placement .doneInThisSprint, ordered (6.5)
    let effort: SprintEffortSummary                  // this sprint + done; next sprint not counted
    let nextSprintHours: Int                         // Next sprint section header
    let hasPullCandidates: Bool                      // drives "Add existing tasks" in empty states (SP AC-18)
    let planningEntry: PlanningEntry
    let wrapUpCard: WrapUpCard?                      // type and rules: Sprint check TSD; nil until that TSD fills it
}

struct PullCandidateSection: Hashable, Sendable {
    let bucket: Bucket                               // bucket creation order
    let tasks: [PlacedTask]                          // TaskOrderingPolicy.bucketOrder
}

enum PullEmptyReason: Hashable, Sendable {
    case noOpenTasks                                 // no open task and nothing in Expired
    case allInSprint
    case onlyExpired
    case inSprintOrExpired
}

struct PullCandidatesSnapshot: Hashable, Sendable {
    let sections: [PullCandidateSection]             // empty iff emptyReason != nil
    let emptyReason: PullEmptyReason?
}

struct SprintSettingsSnapshot: Hashable, Sendable {
    let currentSprint: Sprint
    let nextLength: SprintLength                     // checked row
    var isChangePending: Bool { nextLength != currentSprint.length }
}
```

---

## 3. Persistence models (Data/Persistence, visible only to Managers)

CloudKit-compatible per PATTERNS 4: every property defaulted or optional, no `@Attribute(.unique)`, no relationships.

```swift
/// One row per device store. Owned by SprintManager. Absent until onboarding completes (SP AC-4).
@Model final class SprintScheduleRecord {
    var firstSprintStartDayKey: Int? = nil           // yyyymmdd
    var currentSprintStartDayKey: Int? = nil
    var currentLengthWeeks: Int = 2
    var nextLengthWeeks: Int = 2
    var previousSprintStartDayKey: Int? = nil
    var evaluatedThroughDayKey: Int? = nil
}
```

`TaskRecord` (BT TSD) already carries `sprintStartDayKey` and `carriedCount`. Mapping rules for them, in `SwiftDataTaskManager`:
- `sprintStartDayKey == nil` -> `sprintMembership = nil`. Writing `nil` membership also writes `carriedCount = 0`, so "count reset" is a storage fact, not a separate step (SP 3.4, AC-49).
- `sprintStartDayKey != nil` -> `SprintMembership(sprintStart:, carriedCount: max(0, carriedCount))`.

`SwiftDataSprintManager` mapping rules:
- No record, or a record with a nil `firstSprintStartDayKey` or `currentSprintStartDayKey` -> `schedule() == nil` (onboarding not finished).
- Lengths outside 1...4 fall back to `SprintLength.default` and are logged; the app never crashes on a bad record.
- More than one record (defensive, e.g. a future sync merge): the one with the earliest `firstSprintStartDayKey` wins; the others are deleted on the next write.
- `Sprint.lastDay` and `nextSprintStart` are not stored; they are derived from start and length through `SprintWindowPolicy` when mapping.

---

## 4. Services and Managers

### 4.1 Services (Data/Services)

| Service | Shape | Used by |
|---|---|---|
| `PersistenceService` | BT TSD, unchanged | `SwiftDataSprintManager` |
| `ClockService` | BT TSD, unchanged: `now()`, `calendar`, `sleep(for:)` | `DefaultDayManager` |
| `TimeChangeService` (new) | `func timeChanges() -> AsyncStream<TimeChange>`; `enum TimeChange { case calendarDayChanged, clockChanged, timeZoneChanged }`. `SystemTimeChangeService` wraps Foundation `NotificationCenter` notifications `.NSCalendarDayChanged`, `.NSSystemClockDidChange`, `.NSSystemTimeZoneDidChange`. No logic. | `DefaultDayManager` |

No network service and no permission-requesting API exists in this feature (SP AC-26, AC-27).

### 4.2 `DayManager` (Data/Managers; named by the BT TSD)

```swift
protocol DayManager: Sendable {                      // DefaultDayManager (actor; now/today are nonisolated)
    func now() -> Date
    func today() -> CalendarDay                      // CalendarDay(date: clock.now(), calendar: clock.calendar)
    func dayUpdates() -> AsyncStream<CalendarDay>    // current day on subscription, then each time the day differs from the last value
    func appDidBecomeActive() async                  // re-reads the clock; emits on every stream if the day changed
}
```

`DefaultDayManager` re-reads the clock, and emits only when the `CalendarDay` differs from the last emitted value, on each of these triggers:
- a sleep until the next local midnight plus one second (`ClockService.sleep`), re-armed after every trigger, so the day changes with the app open (SP AC-55);
- any `TimeChangeService` event: midnight while suspended, manual clock change, time zone change (SP AC-42);
- `appDidBecomeActive()`, called when the scene becomes active (SP AC-54; see 5.3).

Each `dayUpdates()` call returns its own stream; the actor keeps a list of continuations and removes them on termination. It never calls another Manager.

### 4.3 `SprintManager` (Data/Managers; full definition of the BT TSD stub)

```swift
protocol SprintManager: Sendable {                   // SwiftDataSprintManager (@ModelActor)
    func schedule() async throws -> SprintSchedule?              // nil before onboarding finishes (BT TSD)
    func scheduleUpdates() -> AsyncStream<SprintSchedule?>       // current value, then after every write (BT TSD)
    func startFirstSprint(_ schedule: SprintSchedule) async throws -> SprintSchedule
        // inserts only if no schedule exists; otherwise returns the stored one unchanged (double tap, relaunch race)
    func setNextLength(_ length: SprintLength) async throws      // field write; latest call wins (SP AC-9)
    func replaceSchedule(expected: SprintSchedule, with updated: SprintSchedule) async throws -> Bool
        // compare-and-set used only by the day evaluation; false when the stored schedule != expected
}
```

As in the BT TSD: a failed save rolls back and throws `PersistenceError.saveFailed`; each write saves once.

### 4.4 `TaskManager` additions (see section 12)

```swift
func update(_ tasks: [Task]) async throws                        // one save; all or none (picker, SP UX 4.3)
func replaceIfUnchanged(_ replacements: [TaskReplacement]) async throws -> Set<TaskID>
    // one save; applies each replacement only if the stored task still equals `expected`;
    // returns the IDs skipped because a user write got there first
struct TaskReplacement: Hashable, Sendable { let expected: Task; let updated: Task }
```

`replaceIfUnchanged` exists so the day evaluation never overwrites a user's edit made while it was running (section 9.3). User actions keep using `update`, so the user's latest action always wins.

---

## 5. CoreInteractor

`CoreInteractor.swift` is unchanged from the BT TSD: `taskManager`, `bucketManager`, `sprintManager`, `transientBarManager`, `dayManager`, and `init`. No new stored property. Today is always `dayManager.today()`, passed into Policies.

### 5.1 Extensions

| File | Conforms to | Responsibilities |
|---|---|---|
| `CoreInteractor+AppLaunch.swift` (extends the BT TSD file) | `AppLaunchInteractor` | After the Inbox seed: run `evaluateDay()`. Route from `scheduleUpdates()` (nil -> onboarding). Forward foreground to `dayManager.appDidBecomeActive()`. Run the day-change loop. |
| `CoreInteractor+Onboarding.swift` | `OnboardingInteractor` | Options with last days from `SprintWindowPolicy`, re-emitted on day change. Start sprint 1 today. |
| `CoreInteractor+MySprint.swift` | `MySprintInteractor` | Combine task, bucket, schedule and day streams into `MySprintSnapshot` with `SprintPlacementPolicy`, `SprintBoardPolicy`, `SprintEffortPolicy`, `PullCandidatePolicy`, `PlanningEntryPolicy`. |
| `CoreInteractor+AddTasksPicker.swift` | `AddTasksPickerInteractor` | Build `PullCandidatesSnapshot` with `PullCandidatePolicy`; add several tasks in one write. |
| `CoreInteractor+SprintSettings.swift` | `SprintSettingsInteractor` | Snapshot from the schedule; write the next length. |
| `CoreInteractor+SprintCommands.swift` (shared, non-private methods) | — | `addToSprint(_:slot:)`, `sendBackToBucket(_:)`, `markNotDone(_:)`. One method satisfies the identical requirement in `BucketDetailInteractor`, `TaskEditorInteractor` and `MySprintInteractor` (same technique as the BT TSD's `+TaskCommands`). Also `placeInActiveSprint(_:)` used by the BT TSD's create-task step 4. |
| `CoreInteractor+DayEvaluation.swift` (private helpers) | — | `evaluateDay()`, `ensureDayEvaluated()`, `currentSchedule()` (section 5.4). Called by AppLaunch, by every sprint-dependent mutation, and by the BT TSD's undo of a bucket deletion. |

`markDone(_:)` and `deleteTask(_:)` in `MySprintInteractor` are satisfied by the existing BT TSD methods in `+TaskCommands`. Each extension stays under about 200 lines; the snapshot assembly of `+MySprint` moves to a private helper extension if it grows past that.

### 5.2 Data-change rule

Every mutating method here follows the BT TSD rule 5.2: after its write succeeds it calls `recordDataChange()`. That includes `addToSprint`, `sendBackToBucket`, `markNotDone`, `startFirstSprint` and `setNextSprintLength` (APP-FLOW O-1 lists "changing the sprint length" as a data change). The day evaluation is not a user action and never calls `recordDataChange()`, so a midnight rollover never ends a toast held by VoiceOver or Switch Control (APP-FLOW Global states, O-1).

No toast is shown for marking done in the active sprint, marking not done, sending back, or adding from the picker or the pull-in choice (SP UX doc 3.3, 4.2; SC 3.3 "no undo toast for these choices"). The way back is the opposite action.

### 5.3 Launch, foreground and midnight (SP 3.3, AC-41, AC-42, AC-54, AC-55)

- Launch: the root view's `.task` calls `prepareForLaunch()` (Inbox seed from the BT TSD, then `evaluateDay()`), then subscribes to `appRouteUpdates()`, then calls `observeDayChanges()`, which runs until the task is cancelled.
- Foreground: the root view forwards `scenePhase == .active` to `RootViewModel.sceneBecameActive()`, which calls `appDidBecomeActive()`. That calls `dayManager.appDidBecomeActive()`; if the day changed, the day stream emits.
- `observeDayChanges()`: `for await _ in dayManager.dayUpdates() { await evaluateDay() }`. One loop, so evaluations from the stream run one after another.
- Every snapshot stream also listens to `dayManager.dayUpdates()`, so headers and the More menu label update at midnight even when nothing is written.

### 5.4 Day evaluation (`CoreInteractor+DayEvaluation.swift`)

`evaluateDay()`:
1. `today = dayManager.today()`.
2. `schedule = sprintManager.schedule()`. If nil (before onboarding), stop: there are no tasks yet (no tab bar before onboarding, APP-FLOW 1.1).
3. `advanced = SprintWindowPolicy.advance(schedule, today:)`. If it differs, `sprintManager.replaceSchedule(expected: schedule, with: advanced)`. If that returns false (the user changed the length meanwhile), re-read and repeat from step 2, at most 3 times.
4. `tasks = taskManager.tasks()`. For each task: `ExpiryPolicy` first (Expired TSD; an expired task leaves its sprint, section 6.9), then `SprintRolloverPolicy.normalize(_:schedule: advanced)`. Collect a `TaskReplacement` for each task that changed.
5. `taskManager.replaceIfUnchanged(replacements)`. If any IDs come back, repeat step 4 for them only, at most 3 times. Anything still skipped is handled by the next evaluation.

Properties:
- The schedule is written before tasks. `previousSprintStart` stays stored, so if the app stops between steps 3 and 5, the next evaluation still knows which tasks to carry (6.2 is idempotent).
- Expiry runs before carrying, so an expired task is never carried (SC 3.5, APP-FLOW 4.5 step 1).
- Failures are logged, not shown (no screen talks about dates, SP AC-41). The next trigger retries.

`ensureDayEvaluated()`: if `schedule.evaluatedThrough < dayManager.today()`, run `evaluateDay()` first. Every sprint-dependent mutation (`addToSprint`, `sendBackToBucket`, `markDone`, `markNotDone`, create from My Sprint, the BT TSD's offer accept) calls it before reading the schedule. So an action taken in the second after midnight goes into the new sprint, not the old one, and is never wrongly carried (SP UX doc 5.1 "the sprint active at the moment of saving"). If it throws, the mutation throws `PersistenceError` and the user sees O-5.

`currentSchedule()`: `ensureDayEvaluated()`, then returns the schedule, or throws `TaskActionError.noActiveSprint` when there is none.

Snapshot gating: sprint snapshots are built only from a schedule with `evaluatedThrough >= today`. A combination where the day has moved on but the evaluation has not been written yet is skipped, and the write that follows emits the correct snapshot, so the screen never shows the old sprint's state for the new day.

### 5.5 Orchestrations

Start first sprint (SP AC-2, AC-3, AC-46): `SprintWindowPolicy.firstSchedule(today:, length:)` -> `sprintManager.startFirstSprint` -> `recordDataChange()`. The route stream emits `.main`. Nothing else is created: no card, no planning offer, no task.

Set next sprint length (SP AC-6 to AC-9): if `length == schedule.nextLength`, return (no write, not a data change). Otherwise `sprintManager.setNextLength(length)` -> `recordDataChange()`. The current sprint is not touched.

Add to sprint, one task (SP AC-14, AC-16, AC-17, AC-37, AC-43, AC-44; BT AC-38): `currentSchedule()` -> load task (missing: `.taskNotFound`) -> `SprintPlacementPolicy` -> `SprintMembershipPolicy.pull(task, placement:, slot:, schedule:)` -> on `.unchanged` return; on `.updated(t)` `taskManager.update(t)` -> `recordDataChange()`. No bar, no message, even if the deadline is after the sprint (SP AC-34).

Add to sprint, several (picker, SP AC-12): `currentSchedule()` -> `taskManager.tasks()` -> run `pull` for each selected ID; quietly skip IDs that are no longer eligible (deleted or expired since they were listed; the list has already dropped them) -> one `taskManager.update(changed)` -> `recordDataChange()`. One save: all selected tasks are added, or none (SP UX doc 4.3).

Send back to bucket (SP AC-25, AC-44, AC-49): `currentSchedule()` -> load -> placement -> `SprintMembershipPolicy.sendBack` -> `update` -> `recordDataChange()`.

Mark not done (SP AC-31; BT AC-46): `currentSchedule()` -> load -> placement -> `SprintMembershipPolicy.markNotDone` -> `update` -> `recordDataChange()`.

Mark done (SP AC-24): the BT TSD's `markDone`, after `ensureDayEvaluated()`. For `.thisSprint` the membership is kept, so the task moves to Done; no toast (5.2).

Create from My Sprint (SP AC-19, AC-21, AC-22): the BT TSD's create flow; at step 4 it calls `placeInActiveSprint(task)`: `currentSchedule()` -> membership `SprintMembership(sprintStart: current.start, carriedCount: 0)`. Inserted in the same `taskManager.insert`. No offer (BT `SprintOfferPolicy` returns `.noOffer` for `.mySprint`).

Undo after a rollover (APP-FLOW O-1 "Day change"): the BT TSD runs `evaluateDay()` after restoring. A restored task whose membership points to a sprint that has ended is normalized by 6.2 like any other: unfinished in the ended sprint means carried; in a later sprint means moved without a mark.

---

## 6. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them. Time arrives as `today: CalendarDay`. Day arithmetic uses `CalendarDay.adding(days:)` and `CalendarDay.days(to:)`, which are pure Gregorian day counts (section 12), so daylight saving and time zones never move a sprint date (SC 3.9).

### 6.1 `SprintWindowPolicy` (named in PATTERNS 5)
- `sprint(start: CalendarDay, length: SprintLength) -> Sprint`: `lastDay = start.adding(days: length.days - 1)`, `nextSprintStart = start.adding(days: length.days)`.
- `firstSchedule(today:, length:) -> SprintSchedule`: sprint 1 starts today (SP 3.1); `nextLength = length`; `previousSprintStart = nil`; `evaluatedThrough = today`.
- `lengthOptions(today:) -> [SprintLengthOption]`: for weeks 1...4, the last day of `sprint(start: today, …)` (S-01 rows).
- `nextSprint(of schedule) -> Sprint`: `sprint(start: current.nextSprintStart, length: schedule.nextLength)`.
- `advance(_ schedule:, today:) -> SprintSchedule`:
  - `today <= current.lastDay`: same sprint; `evaluatedThrough = max(evaluatedThrough, today)`. This includes a clock moved back before the sprint start: sprints never move backwards (AC-42, SC 3.9).
  - `today > current.lastDay`: `first = nextSprint(of: schedule)`; `index = first.start.days(to: today) / nextLength.days`; the new current is `sprint(start: first.start.adding(days: index * nextLength.days), length: nextLength)`, the sprint containing today (AC-41). `previousSprintStart = old current.start`; `nextLength` unchanged; `evaluatedThrough = max(…, today)`. Arithmetic, no loop, so a year away costs the same. Sprints that passed unseen use `nextLength`, the length in force when each began (APP-FLOW S-02 "Opened after missed sprints").
  - Invariant (AC-10, AC-11): the new start is exactly the day after the previous sprint's last day, or a whole number of sprint lengths after it, so there is never a gap or overlap and exactly one sprint contains each day from `firstSprintStart` on.
- `position(of sprint:, today:) -> SprintPosition`: `dayNumber = clamp(sprint.start.days(to: today) + 1, 1, length.days)`. The clamp only matters when the clock was moved back before the sprint start.

### 6.2 `SprintRolloverPolicy` (SP 3.3, AC-41, AC-57; SC 3.4)
- Input: `task: Task`, `schedule: SprintSchedule`. Output: `Task` (unchanged when no rule applies).
- Applies only to an open task with `expiredOn == nil` and a membership whose `sprintStart < schedule.currentSprint.start`. Let `previous = schedule.previousSprintStart`:
  - `sprintStart <= previous`: unfinished in the sprint that just ended (or earlier) with no decision -> carried: `sprintStart = current.start`, `carriedCount += 1`. Only +1, however many sprints passed: carried once (AC-41).
  - `sprintStart > previous` (it was in the Next sprint section of a sprint that has passed unseen) -> moved: `sprintStart = current.start`, `carriedCount` unchanged, so no new "carried" mark (AC-57). A count the check gave earlier stays (SC AC-7).
- Everything else is unchanged:
  - Done tasks: they drop out of Done because `SprintPlacementPolicy` returns `.completed` for a done task of a past sprint (AC-32). No write.
  - Tasks with no membership: never touched. The app never adds a task on its own (AC-15).
  - Tasks already at or after `current.start`, including normal-rollover Next sprint tasks, which now match the current sprint (AC-52, SC AC-7).
- Idempotent: running it twice gives the same result, which 5.4 depends on.

### 6.3 `SprintMembershipPolicy`
- `pull(task:, placement:, slot:, schedule:) -> Result<PullOutcome, TaskActionError>`, where `PullOutcome = .updated(Task) | .unchanged`:
  - `status` done -> `.doneCannotBePulled` (AC-17).
  - `expiredOn != nil` -> `.expiredCannotBePulled` (AC-37).
  - placement `.thisSprint` with slot `.thisSprint`, or `.nextSprint` with `.nextSprint` -> `.unchanged`. Never duplicated (AC-16).
  - placement `.thisSprint` with slot `.nextSprint`, or the reverse -> `.alreadyInSprint`. There is no move outside the check (AC-44).
  - placement `.none` -> `.updated` with `SprintMembership(sprintStart: slot == .thisSprint ? current.start : current.nextSprintStart, carriedCount: 0)`. Title, effort, deadline and bucket untouched (AC-14).
- `sendBack(task:, placement:) -> Result<Task, TaskActionError>`: `.thisSprint` or `.nextSprint` -> `sprintMembership = nil` (count reset, AC-49), nothing else changed (AC-25). Any other placement -> `.notInSprint`.
- `markNotDone(task:, placement:) -> Result<Task, TaskActionError>`: `.doneInThisSprint` -> `status = .open`, membership kept (AC-31). Otherwise -> `.markNotDoneNotAllowed`. A task completed outside a sprint can only come back through its undo toast (SP AC-48).

### 6.4 `PullCandidatePolicy` (SP AC-12, AC-16, AC-17, AC-37; S-04)
- Input: `tasks: [Task]`, `buckets: [Bucket]`, `schedule: SprintSchedule`. Output: `PullCandidatesSnapshot`.
- Eligible: open, no membership, not expired, and the bucket exists. Grouped by bucket in creation order; buckets with no eligible task are left out; each group ordered with `TaskOrderingPolicy.bucketOrder` (BT TSD 6.5). The deadline is not a filter (AC-34).
- Empty reason, when nothing is eligible. "In sprint" means open, not expired, with a membership; "expired" means open and expired:
  - neither -> `.noOpenTasks`;
  - only in sprint -> `.allInSprint`;
  - only expired -> `.onlyExpired`;
  - both -> `.inSprintOrExpired`.

### 6.5 `SprintBoardPolicy` (SP 3.5, AC-33, AC-39)
- Input: `placed: [PlacedTask]`. Output: `(thisSprint, nextSprint, done)`.
- Splits by placement (`.thisSprint`, `.nextSprint`, `.doneInThisSprint`) and orders each part with `TaskOrderingPolicy.bucketOrder`: deadline soonest first, none last, then `createdAt`, then `id`. "Not-done before done" (AC-39) holds by construction, because This sprint is listed above Done.
- Next sprint uses the same order (SP UX PF-1, not yet decided; section 14).

### 6.6 `SprintEffortPolicy` (SP AC-38)
- Input: `thisSprint: [Task]`, `done: [Task]`. Output: `SprintEffortSummary`. `totalHours` = sum of `EffortPolicy.hours(for:)` over both lists; `doneHours` = the same over `done`. A 10-point task counts as 10. `includesOpenEnded` is true if any task is 10 points. There is no limit and no warning.
- `hours(of: [Task]) -> Int` for the Next sprint header.

### 6.7 `PlanningEntryPolicy` (SP 3.5, AC-60; PL 3.1)
- Input: `schedule`, `today`. Output: `PlanningEntry`.
- `.planThisSprint` when `!schedule.isFirstSprint` and `position.dayNumber` is 1 or 2; otherwise `.planNextSprint`. The Planning TSD reuses it for the sheet's mode. No card is ever produced for it.

### 6.8 Reused from the BT TSD
`SprintPlacementPolicy`, `TaskOrderingPolicy`, `TaskCompletionPolicy`, `EffortPolicy`, `DefaultBucketPolicy`, `TaskDraftPolicy`, `SprintOfferPolicy`, `TransientBarTimingPolicy`: unchanged.

### 6.9 What this design needs from `ExpiryPolicy` (Expired TSD)
- `expire(_ task: Task, today: CalendarDay) -> Task`: for an open task with `expiredOn == nil` and `deadline.day < today`, set `expiredOn` and set `sprintMembership = nil` (leaves the sprint, AC-36). It never clears `expiredOn`, so changing the clock never brings a task back (AC-42). The Expired TSD owns the value of `expiredOn` and everything else.

---

## 7. Feature interactor protocols (exact signatures)

All are `@MainActor`, live in `Features/<Feature>/`, and use only domain types. Streams emit the current value on subscription, then on every relevant change (tasks, buckets, schedule, day), with equal consecutive values dropped. The streams are merged by hand in a private helper with a `TaskGroup` (no third-party async library).

```swift
// Features/App/AppLaunchInteractor.swift  (BT TSD protocol, extended; see 12)
@MainActor
protocol AppLaunchInteractor {
    func prepareForLaunch() async throws                 // BT: seed Inbox. SP: evaluateDay(). Throws PersistenceError.loadFailed
    func appRouteUpdates() -> AsyncStream<AppRoute>      // .onboarding while no schedule exists (SP AC-1, AC-4)
    func appDidBecomeActive() async                      // scene became active (SP AC-54)
    func observeDayChanges() async                       // runs until cancelled (SP AC-55)
}

// Features/Sprint/OnboardingInteractor.swift  (S-01)
@MainActor
protocol OnboardingInteractor {
    func onboardingUpdates() -> AsyncStream<OnboardingSnapshot>
    func startFirstSprint(length: SprintLength) async throws -> Sprint      // throws PersistenceError
}

// Features/Sprint/MySprintInteractor.swift  (S-02)
@MainActor
protocol MySprintInteractor {
    func mySprintUpdates() -> AsyncStream<MySprintSnapshot>
    func markDone(_ taskID: TaskID) async throws                            // BT TSD implementation
    func markNotDone(_ taskID: TaskID) async throws
    func sendBackToBucket(_ taskID: TaskID) async throws
    func deleteTask(_ taskID: TaskID) async throws                          // BT TSD implementation
    // The Sprint check TSD adds the card intents (for example dismissing the card) here.
}

// Features/Sprint/AddTasksPickerInteractor.swift  (S-04; the planning variant pushes the same screen with a fixed slot)
@MainActor
protocol AddTasksPickerInteractor {
    func pullCandidateUpdates() -> AsyncStream<PullCandidatesSnapshot>
    func addToSprint(_ taskIDs: [TaskID], slot: SprintSlot) async throws    // one save; throws PersistenceError
}

// Features/Sprint/SprintSettingsInteractor.swift  (S-06)
@MainActor
protocol SprintSettingsInteractor {
    func sprintSettingsUpdates() -> AsyncStream<SprintSettingsSnapshot>
    func setNextSprintLength(_ length: SprintLength) async throws           // throws PersistenceError
}
```

The behavior behind these BT TSD signatures is defined here (5.5): `BucketDetailInteractor.addToSprint(_:slot:)`, `TaskEditorInteractor.addToSprint(_:slot:)`, `.sendBackToBucket(_:)`, `.markNotDone(_:)`, and `createTask(_:newBucketName:origin: .mySprint)`.

Builders (PATTERNS 7): `OnboardingBuilder(interactor: OnboardingInteractor)`, `MySprintBuilder(interactor: MySprintInteractor)`, `AddTasksPickerBuilder(interactor: AddTasksPickerInteractor, fixedSlot: SprintSlot?)` (nil shows the segment control; planning passes a fixed slot), `SprintSettingsBuilder(interactor: SprintSettingsInteractor)`. `RootBuilder(interactor: AppLaunchInteractor)` hosts the route. App passes the one `CoreInteractor` to each. The sheets that My Sprint opens (Task editor, picker, settings, wrap-up, planning) are passed to `MySprintView` as builder closures from App, so `MySprintViewModel` never sees another protocol (same technique as the BT TSD's Extend closure).

---

## 8. ViewModels, state and display models

All `@MainActor @Observable final class`, each holding only its feature protocol. Strings are produced in the ViewModel; Views only lay out. Dates are formatted by the shared `DayFormatter` (Features/Shared, pure: `CalendarDay` -> "Sat 12 Jan" in the device locale, and a long form for VoiceOver, "Saturday 12 January"). Rows come from the BT TSD's `TaskRowDisplayMapper` with the `.mySprint` context (section 12).

### 8.1 `RootViewModel` (Features/App)
- `route: Route` = `.launching` | `.onboarding` | `.main` | `.loadFailed`.
- `start()`: `prepareForLaunch()`, then follows `appRouteUpdates()`, then `observeDayChanges()` (the View's `.task`, so it is cancelled with the scene).
- `sceneBecameActive()` -> `appDidBecomeActive()`.
- Onboarding to main switches straight to the tab view on My Sprint; nothing is shown in between (SP AC-46).

### 8.2 `OnboardingViewModel` (S-01)
- `rows: [LengthRowDisplay]` { `length`, `title` "2 weeks · last day Sat 12 Jan", `accessibilityLabel` "2 weeks, last day Saturday 12 January", `isSelected` }.
- `selected: SprintLength` starts at `.default` and is never read from storage (SP AC-1, AC-4).
- `isStarting: Bool`, `alert: StartErrorAlert?` ("Couldn't start your sprint" / "Your choice is still selected. Try again.", "Try Again" / "OK"). The selection is kept on failure.
- Intents: `select(_:)`, `start()`. There is no skip or close intent (SP AC-1). Rows recompute when the snapshot's `today` changes (APP-FLOW 2.1 step 8).

### 8.3 `MySprintViewModel` (S-02)
- `state` = `.loading` | `.loaded(MySprintDisplay)`.
- `MySprintDisplay`:
  - `header: HeaderDisplay` { `positionText` "Day 5 of 14, last day Sat 12 Jan" (AC-5, AC-45); `effortText: String?` "9 of 18h done", nil when This sprint and Done are both empty (AC-38); `accessibilityLabel` "Day 5 of 14, last day Saturday 12 January. 9 of 18 hours done." }. With `includesOpenEnded`, DS-4 decides whether "+" is added; until it is decided, no "+" is added (DS-4 A).
  - `card: WrapUpCardDisplay?`: built from `snapshot.wrapUpCard`; copy and states as defined by the Sprint check TSD.
  - `content`, one of:
    - `.fullEmpty(EmptyStateDisplay)`: This sprint, Next sprint and Done are all empty. Title "Nothing in this sprint yet". The description adds the My Buckets sentence when `hasPullCandidates`. `showsAddExisting = hasPullCandidates` (AC-18).
    - `.sections(thisSprint: ThisSprintDisplay, nextSprint: NextSprintSectionDisplay?, done: [TaskRowDisplay])`.
  - `ThisSprintDisplay` is one of:
    - `.rows([TaskRowDisplay])`;
    - `.inlineEmpty(showsAddExisting:)`: "Nothing in this sprint yet.";
    - `.allDone(text:, showsAddExisting:)`: "Everything in this sprint is done. The next sprint starts Sun 13 Jan." (SP 3.7).
  - `NextSprintSectionDisplay` { `headerText` "Next sprint · starts Sun 13 Jan · 6h"; `footerText` "You can mark these done once the next sprint starts."; `rows` } is nil when empty (AC-33).
  - `planMenuTitle`: "Plan next sprint" | "Plan this sprint" (AC-60).
- Row flags come from the mapper: `canMarkDone` is false for Next sprint rows (AC-52); Done rows have `canMarkNotDone`; `carriedText` is "Carried once" / "Carried 2 times" (AC-40); My Sprint rows have no badge.
- `presented: MySprintSheet?` = `.newTask` | `.editTask(TaskID)` | `.addTasks` | `.settings` | `.planning(PlanningEntry)` | `.wrapUp` (the last two are built by the Planning and Sprint check TSDs' builders).
- `alert: SaveErrorAlert?`: the O-5 action variant "Nothing was changed. Try again.", with a retry closure.
- Intents: `toggleDone(_:)` (This sprint row -> `markDone`; Done row -> `markNotDone`, AC-31), `openTask(_:)` (row tap; changes nothing, AC-31), `sendBack(_:)`, `delete(_:)`, `newTask()`, `addExisting()`, `openSettings()`, `openPlanning()`.

### 8.4 `AddTasksPickerViewModel` (S-04)
- `fixedSlot: SprintSlot?` (from the builder). `slot: SprintSlot` starts at `.thisSprint` (D-7 A). `showsSegment = fixedSlot == nil`. The segment's two labels are "This sprint" and "Next sprint" (AC-43).
- `sections: [PickerSectionDisplay]` { `title` (bucket name), `rows: [TaskRowDisplay]` }. `selection: Set<TaskID>`; on each snapshot it is pruned to the IDs still listed.
- `emptyMessage: String?` from `PullEmptyReason` (S-04 copy). `buttonTitle`: "Add tasks" (disabled) / "Add 1 task" / "Add 3 tasks". `isAddEnabled = !selection.isEmpty`.
- `alert: SaveErrorAlert?` (action variant). The selection and the segment are kept on failure. `didFinish`.
- Intents: `toggle(_:)`, `setSlot(_:)` (the selection is kept), `add()`, `cancel()`.

### 8.5 `SprintSettingsViewModel` (S-06)
- `rows: [LengthRowDisplay]` (1 to 4 weeks; `isSelected` is `nextLength`).
- `footerText`:
  - unchanged: "Sprints are 2 weeks. This sprint's last day is Sat 12 Jan.";
  - pending: "From the next sprint, starting Sun 13 Jan, sprints are 3 weeks. This sprint keeps its last day, Sat 12 Jan." (AC-8);
  - singular for 1 week.
- `announcement: String?`: set after a successful change, so the View posts it (SP UX 6.4).
- `alert: SaveErrorAlert?`: the previous row stays checked.
- Intents: `select(_:)` (tapping the checked row does nothing), `done()`.

### 8.6 Task editor from My Sprint
The BT TSD's `TaskEditorViewModel` with `mode: .new(.mySprint)`: caption "Adds to this sprint"; it keeps its draft on error (AC-29) and switches in place to the expired variant (AC-62). No new type.

---

## 9. Error handling

### 9.1 Error types (Domain/Entities)
BT TSD types are reused. `TaskActionError` gains cases (section 12):

```swift
enum TaskActionError: Error, Equatable {
    case taskNotFound, bucketNotFound, markDoneNotAllowedInNextSprint      // BT TSD
    case noActiveSprint, doneCannotBePulled, expiredCannotBePulled,
         alreadyInSprint, notInSprint, markNotDoneNotAllowed               // this TSD
}
```

### 9.2 Surfacing
- `PersistenceError` from any action -> O-5 action variant, "Try Again" repeats the same call. Onboarding uses its own alert (8.2). The task editor keeps its draft (BT TSD).
- The `TaskActionError` pull, send-back and not-done cases are guards: the UI never offers those actions (Policies decide row flags and lists). If one does happen (for example, a stale row tapped as midnight passes), it is ignored silently, and the stream already shows the true state.
- `taskNotFound`: the row is already leaving through the stream; no alert.
- Day evaluation failures: logged and retried at the next trigger or at the next sprint-dependent action (5.4). Never shown.
- `prepareForLaunch` failing to read the schedule: `RootViewModel.route = .loadFailed` (section 14, open point 1).

### 9.3 Concurrency and write conflicts
- CoreInteractor is `@MainActor`, and its awaits can interleave. The day evaluation uses compare-and-set writes (`replaceSchedule`, `replaceIfUnchanged`) and re-reads on conflict, so a user's edit, send-back or length change made during an evaluation is never lost or overwritten.
- Two evaluations at once (stream loop plus `ensureDayEvaluated`) are safe: both are idempotent and compare-and-set.
- User actions write with plain `update` after a fresh read; the latest user action wins (as in the BT TSD).
- Accepted risk: if the app stops between the schedule write and the task write and then stays closed through another whole sprint, Next sprint tasks of the first passed sprint get one "carried" mark they should not have. No data is lost. A cross-Manager transaction would need an ADR (PATTERNS 11) and is not proposed for V1.

---

## 10. Testing approach (PATTERNS 10)

- Policies: table-driven unit tests in `Tests/Domain/Policies/`: `SprintWindowPolicyTests`, `SprintRolloverPolicyTests`, `SprintMembershipPolicyTests`, `PullCandidatePolicyTests`, `SprintBoardPolicyTests`, `SprintEffortPolicyTests`, `PlanningEntryPolicyTests`, `CalendarDayTests` (arithmetic across month, year and leap-day boundaries).
- CoreInteractor extensions: unit tests with `FakeTaskManager`, `FakeBucketManager`, `FakeSprintManager`, `FakeTransientBarManager`, `FakeDayManager` (manual `today` and a controllable `dayUpdates`). Suites: `CoreInteractorAppLaunchTests`, `CoreInteractorOnboardingTests`, `CoreInteractorMySprintTests`, `CoreInteractorAddTasksPickerTests`, `CoreInteractorSprintSettingsTests`, `CoreInteractorSprintCommandsTests`, `CoreInteractorDayEvaluationTests` (including conflict tests where the fake makes `replaceIfUnchanged` and `replaceSchedule` lose once).
- ViewModels: `RootViewModelTests`, `OnboardingViewModelTests`, `MySprintViewModelTests`, `AddTasksPickerViewModelTests`, `SprintSettingsViewModelTests`, with `FakeAppLaunchInteractor`, `FakeOnboardingInteractor`, `FakeMySprintInteractor`, `FakeAddTasksPickerInteractor`, `FakeSprintSettingsInteractor`. Formatting tests pin the locale to en_GB.
- Managers: `SwiftDataSprintManagerTests` (in-memory; relaunch on an on-disk store in a temporary directory), additions to `SwiftDataTaskManagerTests`, and `DefaultDayManagerTests` with `FakeClockService` and `FakeTimeChangeService`.
- XCUITest (fixed clock and in-memory store via launch arguments, as in the BT TSD): `OnboardingUITests` (the PATTERNS "start sprint" flow), `MySprintUITests` (create in sprint, pull with the picker, mark done and un-done, send back), `SprintSettingsUITests`.

---

## 11. Acceptance criteria coverage

| AC | Type(s) that implement it | Test(s) that cover it |
|---|---|---|
| AC-1 | `AppRoute.onboarding` from a nil schedule; `OnboardingViewModel` (four rows, `.default` selected, no skip intent) | `RootViewModelTests.test_noSchedule_routesToOnboarding`; `OnboardingViewModelTests.test_initial_fourOptions_twoWeeksSelected`; UI `OnboardingUITests.test_firstLaunch_showsOnboarding_noSkipOrClose` |
| AC-2 | `SprintWindowPolicy.firstSchedule`, `CoreInteractor+Onboarding.startFirstSprint` | `SprintWindowPolicyTests.firstSchedule_startsToday_14Days`; `CoreInteractorOnboardingTests.test_startDefault_twoWeeksFromToday`; UI `OnboardingUITests.test_acceptDefault_showsDay1of14` |
| AC-3 | Same, with another `SprintLength` | `OnboardingViewModelTests.test_selectThreeWeeks_start_passesThreeWeeks`; `CoreInteractorOnboardingTests.test_startOneWeek_lastDayIsDay7` |
| AC-4 | Nothing is written before `startFirstSprint`; `selected` never read from storage | `CoreInteractorAppLaunchTests.test_relaunchBeforeOnboarding_routesOnboarding`; `SwiftDataSprintManagerTests.test_noScheduleUntilStarted_afterContainerRecreation` |
| AC-5 | `SprintWindowPolicy.position`, `MySprintViewModel.header`, `DayFormatter` | `SprintWindowPolicyTests.position_day5of14`; `MySprintViewModelTests.test_header_day5of14_lastDaySat12Jan` |
| AC-6 | `setNextSprintLength` writes `nextLength` only | `CoreInteractorSprintSettingsTests.test_setLength_currentSprintUnchanged`; `SprintSettingsViewModelTests.test_change_headerSprintUnchanged` |
| AC-7 | `SprintWindowPolicy.advance` uses `nextLength` | `SprintWindowPolicyTests.advance_newSprintHasNextLength`; `CoreInteractorDayEvaluationTests.test_rolloverAfterLengthChange_newLength` |
| AC-8 | `SprintSettingsViewModel.footerText`, `announcement` | `SprintSettingsViewModelTests.test_afterChange_footerSaysFromNextSprintWithDate` |
| AC-9 | `SprintManager.setNextLength` (latest wins) | `SwiftDataSprintManagerTests.test_setNextLengthTwice_lastWins`; `CoreInteractorSprintSettingsTests.test_twoChanges_rolloverUsesLatest` |
| AC-10 | `SprintWindowPolicy.sprint` / `advance` (`nextSprintStart = lastDay + 1`) | `SprintWindowPolicyTests.advance_nextStartsDayAfterLastDay_noGap` |
| AC-11 | One `SprintSchedule.currentSprint`; single record | `SprintWindowPolicyTests.exactlyOneSprintContainsEachDay` (table over 3 years and every length mix); `SwiftDataSprintManagerTests.test_duplicateRecords_earliestWins` |
| AC-12 | `PullCandidatePolicy`, `AddTasksPickerViewModel` multi-select | `PullCandidatePolicyTests.allBucketsListed_excludesInSprintAndExpired`; `AddTasksPickerViewModelTests.test_selectSeveral_addPassesAll`; `CoreInteractorAddTasksPickerTests.test_addSeveral_oneSave` |
| AC-13 | `TaskRowDisplayMapper` (`.mySprint`) | `MySprintViewModelTests.test_row_titleEffortTypeDateBucket`; `TaskRowDisplayMapperTests.test_mySprintContext_noBadge` |
| AC-14 | `SprintMembershipPolicy.pull` keeps attributes; BT badge | `SprintMembershipPolicyTests.pull_keepsBucketEffortDeadline`; `CoreInteractorSprintCommandsTests.test_addToNextSprint_bucketDetailShowsNextSprintBadge` |
| AC-15 | `SprintRolloverPolicy` ignores tasks with no membership; create from My Buckets sets none | `SprintRolloverPolicyTests.noMembership_untouched`; `CoreInteractorDayEvaluationTests.test_rollover_neverAddsTasks`; `CoreInteractorMySprintTests.test_freshSprint_noTasks` |
| AC-16 | `SprintMembershipPolicy.pull` (`.unchanged`); one membership field; picker excludes | `SprintMembershipPolicyTests.alreadyInSameSlot_unchanged`; `PullCandidatePolicyTests.excludesTasksInAnySprint` |
| AC-17 | `SprintMembershipPolicy.pull` (`.doneCannotBePulled`), `PullCandidatePolicy` | `SprintMembershipPolicyTests.done_rejected`; `PullCandidatePolicyTests.excludesDone` |
| AC-18 | `MySprintViewModel.content` `.fullEmpty`, `hasPullCandidates` | `MySprintViewModelTests.test_emptyWithCandidates_offersNewAndExisting`; `.test_emptyWithoutCandidates_offersNewOnly` |
| AC-19 | BT create flow + `placeInActiveSprint`; `DefaultBucketPolicy` | `CoreInteractorTaskEditorTests.test_createFromMySprint_titleOnly_defaults_inActiveSprint`; UI `MySprintUITests.test_createTask_appearsInThisSprint` |
| AC-20 | `TaskDraftPolicy` (.titleEmpty), `TaskEditorViewModel` (BT TSD) | `TaskDraftPolicyTests` empty rows; `TaskEditorViewModelTests.test_mySprintOrigin_emptyTitle_showsMessage_noCall` |
| AC-21 | `createTask` origin `.mySprint` stores the chosen `bucketID` | `CoreInteractorTaskEditorTests.test_createFromMySprint_listedInChosenBucketDetail` |
| AC-22 | Same, with the bucket chip changed | `CoreInteractorTaskEditorTests.test_createFromMySprint_changedBucket_savedThereAndInSprint` |
| AC-23 | BT `updateTask` keeps `sprintMembership`; snapshot rebuild | `CoreInteractorTaskEditorTests.test_updateTaskInSprint_keepsMembership`; `CoreInteractorMySprintTests.test_editedTask_snapshotShowsChange` |
| AC-24 | BT `markDone` (`.thisSprint` keeps membership); `SprintBoardPolicy` | `CoreInteractorMySprintTests.test_markDone_movesToDone_absentFromBucketDetail` |
| AC-25 | `SprintMembershipPolicy.sendBack` | `SprintMembershipPolicyTests.sendBack_thisAndNext_clearsMembershipOnly`; `CoreInteractorSprintCommandsTests.test_sendBack_leavesSnapshot_staysInBucket` |
| AC-26 | No network dependency (no `URLSession` / `Network` import, no network entitlement) | Review checklist; Manager and UI suites run with no network client in the target |
| AC-27 | No permission API used; no usage-description keys in Info.plist | Review checklist; UI suites assert no system permission alert appears |
| AC-28 | `SwiftDataSprintManager`, `SwiftDataTaskManager` (membership fields) | `SwiftDataSprintManagerTests.test_schedule_survivesContainerRecreation`; `SwiftDataTaskManagerTests.test_membership_survivesContainerRecreation` |
| AC-29 | `TaskEditorViewModel` keeps the draft (BT TSD); Manager rollback | `TaskEditorViewModelTests.test_mySprintOrigin_saveFails_keepsDraft_retrySucceeds` |
| AC-30 | `MySprintViewModel.newTask()`; BT My Buckets "+" | `MySprintViewModelTests.test_newTask_presentsEditorFromMySprint`; UI `MySprintUITests.test_plusInBothTabs_opensEditor` |
| AC-31 | `SprintMembershipPolicy.markNotDone`; `MySprintViewModel.toggleDone` / `openTask` | `SprintMembershipPolicyTests.markNotDone_doneInThisSprint_reopensKeepsMembership`; `MySprintViewModelTests.test_doneCheckmark_callsMarkNotDone_rowTap_opensEditorOnly` |
| AC-32 | `SprintPlacementPolicy` (.completed for past sprints), `SprintBoardPolicy` | `CoreInteractorDayEvaluationTests.test_rollover_doneSectionEmpty`; `SprintPlacementPolicyTests.doneInPastSprint_isCompleted` |
| AC-33 | `SprintMembershipPolicy.pull(.nextSprint)`, `SprintBoardPolicy` | `SprintBoardPolicyTests.nextSprintMembership_inNextSectionOnly`; `MySprintViewModelTests.test_nextSprintSection_shownOnlyWithTasks` |
| AC-34 | `addToSprint` shows no bar and no message | `CoreInteractorSprintCommandsTests.test_addDeadlineAfterSprintEnd_noTransientBar` |
| AC-35 | BT `deleteTask` / `deleteBucket` (membership is a task field) | `CoreInteractorTaskCommandsTests.test_deleteTask_removesFromSprint_showsUndo` (BT); `CoreInteractorMySprintTests.test_deletedTask_leavesSnapshot` |
| AC-36 | `ExpiryPolicy` contract (6.9) inside `evaluateDay` | `CoreInteractorDayEvaluationTests.test_deadlinePassed_inSprint_expiredAndMembershipCleared` |
| AC-37 | `SprintMembershipPolicy.pull` (.expiredCannotBePulled), `PullCandidatePolicy`; BT `canAddToSprint` false for expired | `SprintMembershipPolicyTests.expired_rejected`; `PullCandidatePolicyTests.onlyExpired_reason`; `TaskRowDisplayMapperTests.test_expired_cannotAddToSprint` |
| AC-38 | `SprintEffortPolicy`, `MySprintViewModel.header.effortText` | `SprintEffortPolicyTests` (done/total, 10 counts as 10); `MySprintViewModelTests.test_effortLine_9of18h_noWarning` |
| AC-39 | `SprintBoardPolicy` + `TaskOrderingPolicy` | `SprintBoardPolicyTests.order_deadlineThenCreated_noneLast_doneAfterOpen` |
| AC-40 | `SprintRolloverPolicy` (`carriedCount`), `TaskRowDisplay.carriedText` | `SprintRolloverPolicyTests.unfinished_carriedPlusOne`; `TaskRowDisplayMapperTests.test_carriedText_onceAndTwoTimes` |
| AC-41 | `SprintWindowPolicy.advance` (arithmetic), `SprintRolloverPolicy` (+1 once); no screen | `SprintWindowPolicyTests.advance_severalMissed_sprintContainsToday`; `CoreInteractorDayEvaluationTests.test_missedSprints_carriedOnce_noTransientBar` |
| AC-42 | `CalendarDay` keys; `advance` never moves back; `ExpiryPolicy` never clears; `DefaultDayManager` reacts to `TimeChangeService` | `SprintWindowPolicyTests.todayBeforeStart_noChange_positionClamped`; `CoreInteractorDayEvaluationTests.test_clockSetBack_expiredTasksStay`; `DefaultDayManagerTests.test_timeZoneChange_emitsNewDay` |
| AC-43 | `SprintSlot`; picker segment; BT O-3 | `AddTasksPickerViewModelTests.test_segment_twoChoices_startsThisSprint_forwardsSlot`; `BucketDetailViewModelTests.test_pullInChoice_offersExactlyTwo_forwardsSlot` (BT) |
| AC-44 | `SprintMembershipPolicy.pull` (.alreadyInSprint); no move action in any row or editor action set | `SprintMembershipPolicyTests.thisSprintToNext_rejected`; `CoreInteractorSprintCommandsTests.test_sendBackThenAddNext_inNextSection` |
| AC-45 | `SprintWindowPolicy.position` / `advance` | `SprintWindowPolicyTests.lastDay_isDay14of14_stillActive`; `.nextMidnight_nextSprintActive`; `MySprintViewModelTests.test_header_lastDay` |
| AC-46 | `RootViewModel` goes from `.onboarding` to `.main` directly; `startFirstSprint` creates nothing else | `RootViewModelTests.test_afterStart_routesMain_noIntermediate`; `CoreInteractorOnboardingTests.test_start_noCardNoBars` |
| AC-47 | BT bucket deletion and undo (Done entries are task records) | `CoreInteractorBucketDeletionTests.test_deleteBucket_removesDoneSectionTasks_undoRestoresThem` (BT); `CoreInteractorMySprintTests.test_undoBucketDeletion_doneBack` |
| AC-48 | BT `TaskCompletionPolicy` (`.none`), `UndoPayload.completedOutsideSprint`; `markNotDone` rejects `.completed` | `CoreInteractorTaskCommandsTests.test_markDone_noSprint_showsUndo_noDoneEntry` (BT); `SprintMembershipPolicyTests.markNotDone_completed_rejected` |
| AC-49 | `SprintMembershipPolicy.sendBack` (nil membership = count 0); `pull` starts at 0 | `SprintMembershipPolicyTests.sendBackCarried_thenPull_countZero`; `SwiftDataTaskManagerTests.test_nilMembership_writesCarriedZero` |
| AC-50 | BT `SprintOfferPolicy`; accept calls `addToSprint(.thisSprint)` | `SprintOfferPolicyTests` (BT); `CoreInteractorTransientBarsTests.test_acceptOffer_addsToThisSprint` (BT) |
| AC-51 | Card rules: Sprint check TSD (`WrapUpCard`); rendering: `MySprintViewModel.card` | `MySprintViewModelTests.test_cardInSnapshot_shownAboveSections`; rule tests in the Sprint check TSD (dismissed card stays until the sprint ends) |
| AC-52 | BT `TaskCompletionPolicy` guard, mapper `canMarkDone`; `SprintRolloverPolicy` / placement at rollover | `TaskRowDisplayMapperTests.test_nextSprint_cannotMarkDone` (BT); `CoreInteractorDayEvaluationTests.test_rollover_nextSprintTask_becomesThisSprint_canMarkDone` |
| AC-53 | BT `TransientBarTimingPolicy`, `DefaultTransientBarManager` | `TransientBarTimingPolicyTests` (BT); `DefaultTransientBarManagerTests.test_undoBar_removedAfter6s_withFakeClock` / `.test_withAT_barOutlives6s` (BT) |
| AC-54 | `RootViewModel.sceneBecameActive`, `DayManager.appDidBecomeActive`, `evaluateDay` | `RootViewModelTests.test_sceneActive_callsAppDidBecomeActive`; `DefaultDayManagerTests.test_becameActiveAfterMidnight_emits`; `CoreInteractorAppLaunchTests.test_dayEmission_runsEvaluation` |
| AC-55 | `DefaultDayManager` midnight sleep; snapshot streams listen to `dayUpdates` | `DefaultDayManagerTests.test_emitsAtLocalMidnight_withFakeClock`; `CoreInteractorMySprintTests.test_dayChange_newSnapshot_positionRolloverExpiry` |
| AC-56 | BT `DefaultBucketPolicy` | `DefaultBucketPolicyTests.lastUsedDeleted_fallsBackToFirstInCreationOrder` (BT); `CoreInteractorTaskEditorTests.test_newTaskContext_mySprint_afterLastUsedDeleted` |
| AC-57 | `SprintRolloverPolicy` (`sprintStart > previous` moves with no increment) | `SprintRolloverPolicyTests.passedNextSprintTask_movedWithoutCarry`; `CoreInteractorDayEvaluationTests.test_missedSprints_nextSectionTask_notCarried` |
| AC-58 | Card rules: Sprint check TSD; the snapshot re-emits on task changes | `CoreInteractorMySprintTests.test_taskChange_reemitsSnapshot`; rule tests in the Sprint check TSD (card appears when something arrives) |
| AC-59 | Card rules: Sprint check TSD; rendering: `MySprintViewModel.card` | `MySprintViewModelTests.test_compactCard_rendered`; rule tests in the Sprint check TSD (compact, "Nothing left to decide.") |
| AC-60 | `PlanningEntryPolicy`, `MySprintViewModel.planMenuTitle`; no card from it | `PlanningEntryPolicyTests` (sprint 1 days 1-2 next; sprint 2 days 1-2 this; day 3 next); `MySprintViewModelTests.test_planMenuTitle_followsEntry` |
| AC-61 | BT data-change rule; evaluation never calls `recordDataChange()` | `CoreInteractorDataChangeTests.test_withAT_readsAndSubscriptions_doNotEndToasts` (BT); `CoreInteractorDayEvaluationTests.test_evaluation_doesNotEndToasts` |
| AC-62 | `evaluateDay` + `ExpiryPolicy` clear membership; BT `TaskEditorViewModel` switches in place | `CoreInteractorDayEvaluationTests.test_midnight_expiresSprintTask_editorSnapshotIsExpired`; `TaskEditorViewModelTests.test_taskExpiresWhileEditing_switchesInPlace_keepsTitleAndEffort` (BT) |

---

## 12. Changes to other TSDs

All changes are to `docs/tsd/buckets-and-tasks.md`. That file is not edited here; the owner of that TSD applies these changes or rejects them. Each change is additive except item 2.

1. **`Sprint`** gains `let length: SprintLength`. `start`, `lastDay` and `nextSprintStart` stay as defined.
2. **`CalendarDay` arithmetic**: replace `adding(days:calendar:)` with `adding(days:) -> CalendarDay` and add `days(to other: CalendarDay) -> Int`. Both are pure Gregorian day counts (a civil-day number algorithm), with no `Calendar` parameter, so day arithmetic can never be shifted by daylight saving. `init(date:calendar:)` stays and uses Gregorian components in the calendar's time zone.
3. **`SprintManager`**: the stub's two methods are kept; `startFirstSprint`, `setNextLength` and `replaceSchedule(expected:with:)` are added (4.3).
4. **`TaskManager`**: add `update(_ tasks: [Task])` (one save) and `replaceIfUnchanged(_:) -> Set<TaskID>` with `TaskReplacement` (4.4).
5. **`DayManager`**: defined in 4.2 with the names the BT TSD used: `now()`, `today()`, and the day-change updates are `dayUpdates()`. Adds `appDidBecomeActive()`. A new Service `TimeChangeService` is injected into it, alongside `ClockService`.
6. **`AppLaunchInteractor`**: adds `appRouteUpdates()`, `appDidBecomeActive()`, `observeDayChanges()`. `prepareForLaunch()` keeps its signature and also runs the day evaluation.
7. **`TaskActionError`**: adds `noActiveSprint`, `doneCannotBePulled`, `expiredCannotBePulled`, `alreadyInSprint`, `notInSprint`, `markNotDoneNotAllowed`.
8. **`TaskRowDisplay` / `TaskRowDisplayMapper`**:
   - add `carriedText: String?` ("Carried once", "Carried 2 times") and `canMarkNotDone: Bool`;
   - the mapper takes a `context: TaskRowContext` (`.myBuckets`, `.mySprint`, `.picker`), so `badgeText` is nil in My Sprint and the picker (SP UX 3.3, 4.1);
   - the accessibility label adds ", carried 2 times".
9. **"Marked done" toast in the active sprint**: the BT TSD 5.3 says this TSD owns that toast for `.thisSprint`. Decision here: there is none (SP UX doc 3.3, SC 3.3). The only "Marked done" toast is the BT TSD's `completedOutsideSprint`.
10. **Day evaluation helper name**: the BT TSD's "day evaluation helper of the Sprints/Expired TSDs" (run after undoing a bucket deletion) is `evaluateDay()` (5.4). Every sprint-dependent BT mutation (`markDone`, offer accept, create from My Sprint) calls `ensureDayEvaluated()` first.

Expected of TSDs not written yet:
- Sprint check: "Carry to next sprint" sets `sprintStart = current.nextSprintStart` and `carriedCount += 1`, through `SprintMembershipPolicy` or its own policy, after `ensureDayEvaluated()`. It defines `WrapUpCard`, the card memory (stored by `SprintManager`) and its intents on `MySprintInteractor`.
- Expired: `ExpiryPolicy.expire` as in 6.9.
- Planning: reuses `PlanningEntryPolicy` and `AddTasksPickerBuilder(fixedSlot:)`.

---

## 13. Fit with PATTERNS.md

- Layers: View -> ViewModel -> feature protocol -> CoreInteractor -> Manager -> Service. `RootViewModel` and every screen ViewModel know only their own protocol; the other sheets come in as builder closures from App (PATTERNS 1, 7).
- `CoreInteractor.swift` is unchanged (stored managers and `init`); behavior lives in per-feature extensions and private helpers, each under about 200 lines (PATTERNS 3).
- Three model kinds are kept apart; `SprintScheduleRecord` is CloudKit-compatible; no `@Query` (PATTERNS 4).
- Policies are pure, take `today` as a parameter, and are called only by CoreInteractor; the day evaluation computes in CoreInteractor and only writes through Managers (PATTERNS 5).
- No Manager calls another: `DayManager` uses only Services; cross-Manager steps (schedule, then tasks) are ordered in CoreInteractor (PATTERNS 2).
- Foreground arrives as a View event (`scenePhase`) forwarded downward; midnight and clock changes come from a thin Foundation wrapper Service. No UIKit in Managers.
- No third-party dependency: the stream merging is written by hand. No sync and no notifications (PATTERNS 11, Deferred to V2).

Therefore no ADR.

---

## 14. Open points and interpretations (no FSD text changed)

1. **Store cannot be opened at launch.** Neither APP-FLOW nor the FSD defines a screen for this. `RootViewModel.route = .loadFailed` is reserved. Proposed: a system alert "Couldn't open your tasks" with "Try Again", which retries `prepareForLaunch()`. Needs a UX decision.
2. **Next sprint section order** (SP UX PF-1, open): uses the bucket order (deadline, then creation). If PF-1 is decided otherwise, only `SprintBoardPolicy` changes.
3. **Effort 10 in totals** (SP UX DS-4, open): counted as 10. `includesOpenEnded` lets either display option work without a domain change.
4. **Clock moved back before the current sprint's start**: the sprint stays and the header shows "Day 1 of N". No sprint ever moves backwards (SC 3.9).
5. **"Carried once" after several missed sprints**: +1, not one per missed sprint (SP 3.3 "carried … once").
6. **Done-section tasks** have no "Send back to bucket" (APP-FLOW S-02 Done section); `sendBack` rejects them.
