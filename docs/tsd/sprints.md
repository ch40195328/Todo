Status: Draft

# TSD: Sprints

Sources: `docs/fsd/sprints.md` (Approved, "SP", AC-1 to AC-67), `docs/arch/PATTERNS.md` (law), `docs/DECISIONS.md` (2026-12-28 entries, in particular "UX specs: choices DP, DS, PL-D, SC-D, DX", "FSD changes from the UX specs and TSDs", "Technical points accepted"), `docs/tsd/buckets-and-tasks.md` (Draft, "BT TSD"; shared entities, already updated with this TSD's earlier changes, its section 12), `docs/tsd/sprint-check.md` ("SC TSD", section 13), `docs/tsd/sprint-planning.md` ("PL TSD", section 13), `docs/tsd/expired-bucket.md` ("EX TSD", section 13), `docs/design/ux/APP-FLOW.md` (Approved). For consistency only: `docs/design/ux/sprints.md` ("SP UX doc").

This document says how V1 feature 2 is built: onboarding and the sprint length, the sprint schedule and its rollover, the day evaluation (launch, foreground, midnight) and its failure reporting, pulling tasks in and sending them back, My Sprint, the Add tasks picker, Sprint settings and the launch state when the store cannot be opened. Every change the other TSDs asked of this TSD is applied; section 12 traces each one. No ADR was needed (section 13).

---

## 1. Scope

In scope: S-01 Onboarding; S-02 My Sprint (header, sections, rows, states, More menu, the card slot); S-04 Add tasks picker (both variants); S-06 Sprint settings; the root route and the launch alert "Can't open your tasks" (screen side); the sprint schedule, rollover and missed sprints; the day evaluation and the "Some tasks couldn't be updated" issue; "Add to this sprint", "Add to next sprint", "Send back to bucket", "Mark not done"; a task created from My Sprint landing in the active sprint.

Owned elsewhere, only called or hosted here:
- SC TSD: `NinetyPercentPolicy`, `WrapUpCard`, `WrapUpCardPolicy`, card memory rules, the card recorder, S-03 container, S-03a, carry. This TSD stores the memory (`SprintManager`), renders the card and hosts its intent.
- PL TSD: S-03b, suggestions, skip memory and its undo, the "Added to …" toasts.
- EX TSD: `ExpiryPolicy`, the Expired list, Extend, the evaluation issue copy.
- BT TSD: task editor, title trimming, entity limits, undo toasts, their timing, restore rules (BT 5.4.2), bucket deletion and the ending of its tasks' pending undo toasts (BT 5.5), `markDone`, the "Add to this sprint?" offer, the lazy store open (BT 5.6).

---

## 2. Domain entities (Domain/Entities, Foundation only)

All `struct`/`enum`, `Sendable`, `Hashable`. Reused from the BT TSD: `TaskID`, `BucketID`, `CalendarDay` (`adding(days:)`, `days(to:)`), `Effort`, `Deadline`, `TaskStatus`, `SprintMembership`, `Task`, `Bucket`, `Sprint` (with `length`), `SprintPlacement`, `SprintSlot`, `PlacedTask`, `TaskEditorOrigin`. From the SC TSD: `WrapUpCard`, `WrapUpCardMemory`, `WrapUpStep`. From the EX TSD: `DayEvaluationIssue`.

```swift
struct SprintLength: Hashable, Comparable, Sendable {          // whole weeks (SP 3.1)
    let weeks: Int
    init?(weeks: Int)                                          // nil outside allowedWeeks
    static let allowedWeeks: ClosedRange<Int> = 1...4          // entity-level limit; ViewModels read it, never a Policy
    static let `default`: SprintLength                         // 2 weeks
    var days: Int { weeks * 7 }
}

struct SprintSchedule: Hashable, Sendable {                    // the one persisted sprint state; no history (SP 3.3)
    let firstSprintStart: CalendarDay                          // identifies sprint 1 (AC-60)
    let currentSprint: Sprint                                  // exactly one active sprint (AC-11)
    let nextLength: SprintLength                               // latest choice, used by every later sprint (AC-7, AC-9)
    let previousSprintStart: CalendarDay?                      // current start before the latest rollover; nil in sprint 1
    let evaluatedThrough: CalendarDay                          // latest day the evaluation was applied for
    var isFirstSprint: Bool { currentSprint.start == firstSprintStart }
}

struct SprintPosition: Hashable, Sendable {                    // "Day 5 of 14, last day Sat 12 Jan"
    let dayNumber: Int                                         // 1...lengthInDays, clamped (AC-67)
    let lengthInDays: Int
    let lastDay: CalendarDay
}

struct EffortTotal: Hashable, Sendable {                       // DS-4
    let hours: Int                                             // a 10-point task counts as 10
    let includesOpenEnded: Bool                                // a 10h+ task is in the sum -> shown with "+"
}

struct SprintEffortSummary: Hashable, Sendable {               // "9 of 18h done" (AC-38); no capacity, no limit
    let done: EffortTotal                                      // Done section
    let total: EffortTotal                                     // This sprint + Done
}

enum PlanningEntry: Hashable, Sendable { case planNextSprint, planThisSprint }   // More menu label (AC-60)
struct SprintLengthOption: Hashable, Sendable { let length: SprintLength; let lastDay: CalendarDay }
enum AppRoute: Hashable, Sendable { case onboarding, main }
```

Read models (built by CoreInteractor, returned by feature protocols):

```swift
struct OnboardingSnapshot: Hashable, Sendable { let today: CalendarDay; let options: [SprintLengthOption] }  // 1...4 weeks

struct MySprintSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let sprint: Sprint
    let position: SprintPosition
    let nextSprint: Sprint                                     // starts sprint.nextSprintStart, length schedule.nextLength
    let thisSprintTasks: [PlacedTask]                          // ordered (6.5)
    let nextSprintTasks: [PlacedTask]                          // ordered (6.5, AC-63)
    let doneTasks: [PlacedTask]                                // ordered (6.5)
    let effort: SprintEffortSummary
    let nextSprintEffort: EffortTotal                          // Next sprint section header
    let hasPullCandidates: Bool                                // "Add existing tasks" in empty states (AC-18)
    let planningEntry: PlanningEntry
    let wrapUpCard: WrapUpCard?                                // SC TSD 6.3 wrapUpCardEvaluation(...).card
}

struct PullCandidateSection: Hashable, Sendable { let bucket: Bucket; let tasks: [PlacedTask] }
enum PullEmptyReason: Hashable, Sendable { case noOpenTasks, allInSprint, onlyExpired, inSprintOrExpired }
struct PullCandidatesSnapshot: Hashable, Sendable {
    let sections: [PullCandidateSection]                       // empty iff emptyReason != nil
    let emptyReason: PullEmptyReason?
}

struct SprintSettingsSnapshot: Hashable, Sendable {
    let currentSprint: Sprint
    let nextLength: SprintLength                               // checked row
    var isChangePending: Bool { nextLength != currentSprint.length }
}
```

---

## 3. Persistence models (Data/Persistence, visible only to Managers)

CloudKit-compatible (PATTERNS 4): defaulted or optional properties, no `@Attribute(.unique)`, no relationships.

```swift
@Model final class SprintScheduleRecord {                      // one row; owned by SwiftDataSprintManager; absent until onboarding ends (AC-4)
    var firstSprintStartDayKey: Int? = nil                     // yyyymmdd (BT day-key rule)
    var currentSprintStartDayKey: Int? = nil
    var currentLengthWeeks: Int = 2
    var nextLengthWeeks: Int = 2
    var previousSprintStartDayKey: Int? = nil
    var evaluatedThroughDayKey: Int? = nil
}
```

`WrapUpCardRecord` (SC TSD 4) is also owned by `SwiftDataSprintManager`, kept apart from the schedule so card writes never conflict with the schedule compare-and-set.

Mapping (`SwiftDataSprintManager`):
- No record, or nil first or current start key -> `schedule() == nil` (onboarding not finished).
- Lengths outside `SprintLength.allowedWeeks` fall back to `.default` and are logged; never a crash.
- More than one record (defensive): earliest `firstSprintStartDayKey` wins; the others are deleted on the next write.
- `lastDay` and `nextSprintStart` are derived through `SprintWindowPolicy`, not stored.

`TaskRecord` (BT TSD 3): `sprintStartDayKey == nil` <-> `sprintMembership == nil`; writing a nil membership writes `carriedCount = 0`, so send back and expiry reset the count as a storage fact (AC-49; SC decision on expiry).

---

## 4. Services and Managers

### 4.1 Services
| Service | Shape | Used by |
|---|---|---|
| `PersistenceService` | BT TSD 4.1: opens the store lazily on first call, caches on success, throws `PersistenceError.loadFailed`, retries on the next call, never deletes a store | SwiftData Managers |
| `ClockService` | BT TSD: `now()`, `calendar`, `sleep(for:)` | `DefaultDayManager` |
| `TimeChangeService` | `func timeChanges() -> AsyncStream<TimeChange>`; `enum TimeChange { case calendarDayChanged, clockChanged, timeZoneChanged }`. `SystemTimeChangeService` wraps `.NSCalendarDayChanged`, `.NSSystemClockDidChange`, `.NSSystemTimeZoneDidChange`. No logic. | `DefaultDayManager` |

No network service and no permission API (AC-26, AC-27).

### 4.2 `DayManager`
```swift
protocol DayManager: Sendable {                                // DefaultDayManager (actor; now/today nonisolated)
    func now() -> Date
    func today() -> CalendarDay
    func dayUpdates() -> AsyncStream<CalendarDay>              // current day, then each time it differs from the last value
    func appDidBecomeActive() async                            // re-reads the clock; emits if the day changed
    func setEvaluationIssue(_ issue: DayEvaluationIssue?) async             // EX TSD 4; in memory only
    func evaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?>       // current value, then on change
}
```
Triggers that re-read the clock: a sleep to the next local midnight plus one second, re-armed each time (AC-55); any `TimeChangeService` event (AC-42); `appDidBecomeActive()` (AC-54). One continuation per stream call, removed on termination. Calls no Manager.

### 4.3 `SprintManager` (`SwiftDataSprintManager`, `@ModelActor` built lazily from `PersistenceService`)
```swift
protocol SprintManager: Sendable {
    func schedule() async throws -> SprintSchedule?
    func scheduleUpdates() -> AsyncStream<SprintSchedule?>
    func startFirstSprint(_ schedule: SprintSchedule) async throws -> SprintSchedule   // inserts only if none exists; else returns the stored one
    func setNextLength(_ length: SprintLength) async throws                            // latest wins (AC-9)
    func replaceSchedule(expected: SprintSchedule, with updated: SprintSchedule) async throws -> Bool   // CAS for the evaluation
    // Card memory (SC TSD 5):
    func wrapUpCardMemory() async throws -> WrapUpCardMemory?
    func wrapUpCardMemoryUpdates() -> AsyncStream<WrapUpCardMemory?>
    func setWrapUpCardMemory(_ memory: WrapUpCardMemory) async throws                  // user actions; latest wins
    func replaceWrapUpCardMemory(expected: WrapUpCardMemory?, with updated: WrapUpCardMemory) async throws -> Bool  // recorder CAS
}
```
A failed save rolls back and throws `PersistenceError.saveFailed`; each write saves once.

### 4.4 `TaskManager` (BT TSD 4.2, as applied there)
Used here: `tasks()`, `taskUpdates()`, `task(_:)`, `insert(_:)`, `update(_:)`, `update(_ tasks:)` (one save, all or none), `replaceIfUnchanged(_:) -> Set<TaskID>` with `TaskReplacement(expected:updated:)`. The evaluation uses `replaceIfUnchanged` so it never overwrites a user edit (9.3); user actions use `update`, so the latest user action wins.

---

## 5. CoreInteractor

`CoreInteractor.swift` is unchanged: `taskManager`, `bucketManager`, `sprintManager`, `transientBarManager`, `dayManager`, `init`. Today is always `dayManager.today()`, passed into Policies.

### 5.1 Extensions
| File | Conforms to | Responsibilities |
|---|---|---|
| `+AppLaunch.swift` (BT, SC, EX extend it) | `AppLaunchInteractor` | `prepareForLaunch` (BT seed, then `evaluateDay()`); route from `scheduleUpdates()`; foreground; `observeDayChanges()`; SC `observeWrapUpCard()`; EX issue stream, retry, dismiss. |
| `+Onboarding.swift` | `OnboardingInteractor` | Options from `SprintWindowPolicy.lengthOptions`, re-emitted on day change; start sprint 1. |
| `+MySprint.swift` | `MySprintInteractor` | `mySprintUpdates()`; `dismissWrapUpCard(for:)` (SC 6.6). |
| `+MySprintSnapshot.swift` (private) | — | Assembles `MySprintSnapshot` from task, bucket, schedule, card memory and day streams with `SprintPlacementPolicy`, `SprintBoardPolicy`, `SprintEffortPolicy`, `PullCandidatePolicy`, `PlanningEntryPolicy` and SC `wrapUpCardEvaluation(...)`. |
| `+AddTasksPicker.swift` | `AddTasksPickerInteractor` | `PullCandidatesSnapshot`; add several in one write. |
| `+SprintSettings.swift` | `SprintSettingsInteractor` | Snapshot; write the next length. |
| `+SprintCommands.swift` (shared) | — | `addToSprint(_:slot:)`, `sendBackToBucket(_:)`, `markNotDone(_:)`: one method satisfies the same requirement in `BucketDetailInteractor`, `TaskEditorInteractor`, `MySprintInteractor`. `placeInActiveSprint(_:)` for BT create step 5. |
| `+DayEvaluation.swift` (private) | — | `runDayEvaluation()`, `evaluateDay()`, `ensureDayEvaluated()`, `currentSchedule()` (5.4). |
| `+StreamMerge.swift` (private) | — | Hand-written merge of several `AsyncStream`s with a `TaskGroup`, equal consecutive values dropped, plus snapshot gating (5.4). Used by every snapshot stream of every TSD. |

`markDone` and `deleteTask` in `MySprintInteractor` are the BT `+TaskCommands` methods. Each file stays under about 200 lines.

### 5.2 Data-change rule (BT TSD 5.2)
Every method that changes task, bucket or sprint data calls `recordDataChange()` after its write succeeds: `addToSprint`, `sendBackToBucket`, `markNotDone`, `startFirstSprint`, `setNextSprintLength` (APP-FLOW O-1 "changing the sprint length"). Not data changes, so they never call it: reads and subscriptions, the day evaluation and `retryDayEvaluation()`, `dismissDayEvaluationIssue()`, card memory writes (`dismissWrapUpCard`, the recorder, closing S-03; SC 6.2), and a failed write. So midnight, "Not now", focus moves and tab switches never end a held toast (AC-53, AC-61).

No toast for marking done in the active sprint, marking not done, sending back (AC-25, AC-64) or adding from the picker. The way back is the opposite action.

### 5.3 Launch, foreground, midnight (AC-41, AC-42, AC-54, AC-55, AC-66)
- Launch: `RootViewModel.start()` calls `prepareForLaunch()`. It throws `PersistenceError.loadFailed` when the store cannot be opened (BT 5.6): nothing is written, no Inbox is seeded, and the route becomes `.loadFailed`. Otherwise it follows `appRouteUpdates()` and runs `observeDayChanges()`, `observeWrapUpCard()` and `dayEvaluationIssueUpdates()` in one task group, cancelled with the scene. The card is therefore recorded whichever tab is shown, even if My Sprint is never opened (decided).
- Foreground: `scenePhase == .active` -> `RootViewModel.sceneBecameActive()` -> `appDidBecomeActive()` -> `dayManager.appDidBecomeActive()`.
- `observeDayChanges()`: `for await _ in dayManager.dayUpdates() { await evaluateDay() }`, so stream-driven evaluations run one after another.
- Every snapshot stream also merges `dayUpdates()`, so headers, the menu label and the card update at midnight with no write.

### 5.4 Day evaluation (`+DayEvaluation.swift`)
`runDayEvaluation() async throws`:
1. `today = dayManager.today()`; `schedule = sprintManager.schedule()`. Nil (before onboarding): stop.
2. `advanced = SprintWindowPolicy.advance(schedule, today:)`. If it differs, `replaceSchedule(expected: schedule, with: advanced)`; on `false`, re-read and repeat, at most 3 times.
3. For each task: `ExpiryPolicy.expire(_, today:)` first (an expired task leaves its sprint and is never carried), then `SprintRolloverPolicy.normalize(_, schedule: advanced)`. Collect a `TaskReplacement` for each changed task.
4. `taskManager.replaceIfUnchanged(replacements)`. Skipped IDs are recomputed and retried, at most 3 times; the rest wait for the next evaluation.
5. Success: `dayManager.setEvaluationIssue(nil)`.
6. A thrown write error carries whether the failed work included an expiry (an `expiredOn` going from nil to non-nil in the batch, or pending in step 3 when step 2 failed).

`evaluateDay() async` (never throws; used by launch, the day loop, `retryDayEvaluation()`, and after every undo restore, BT 5.4.1): runs `runDayEvaluation()`. On failure it logs, and if the failure included an expiry it calls `dayManager.setEvaluationIssue(.tasksNotUpdated)`, so the root shows the EX alert (EX 3.11; decided: worded about saving). A failure with only rollover changes stays logged and silent (no screen talks about dates, AC-41). This reverses the earlier "day-evaluation failures are never shown" for failed writes that include an expiry only.

`ensureDayEvaluated() async throws`: if `schedule.evaluatedThrough < today`, runs `runDayEvaluation()` and lets its error propagate as `PersistenceError`. The user's action then shows O-5 "Nothing was changed. Try again." and its retry re-runs the evaluation; the evaluation issue is not also set, so the user never sees two alerts for one failure. Callers: `addToSprint`, `sendBackToBucket`, `markNotDone`, `markDone`, create (all origins), `updateTask`, offer accept, `extend` (EX), `applyChoice` and `dismissWrapUpCard` (SC, via `currentSchedule()`), `acceptSuggestion` and `skipSuggestion` (PL). So an action in the second after midnight goes into the new sprint.

`currentSchedule()`: `ensureDayEvaluated()`, then the schedule, or `TaskActionError.noActiveSprint`.

Snapshot gating: sprint snapshots are built only from a schedule with `evaluatedThrough >= today`; other combinations are skipped and the following write emits the right one.

Properties: the schedule is written before tasks and `previousSprintStart` stays stored, so an interrupted evaluation is finished correctly by the next one (6.2 is idempotent). `expire` never clears `expiredOn`, so a clock change never brings a task back (AC-42).

### 5.5 Orchestrations
- **Start first sprint** (AC-2, AC-3, AC-46): `SprintWindowPolicy.firstSchedule(today:, length:)` -> `startFirstSprint` -> `recordDataChange()`. The route emits `.main`. Nothing else is created.
- **Set next length** (AC-6 to AC-9): equal to `nextLength` -> return, no write. Otherwise `setNextLength` -> `recordDataChange()`. The current sprint is untouched.
- **Add one** (AC-14, AC-16, AC-17, AC-34, AC-37, AC-43, AC-44): `currentSchedule()` -> load (missing: `.taskNotFound`) -> placement -> `SprintMembershipPolicy.pull` -> `.unchanged`: return; `.updated(t)`: `update(t)` -> `recordDataChange()`. No bar, no message.
- **Add several** (picker, AC-12): `currentSchedule()` -> `tasks()` -> `pull` each selected ID, quietly skipping IDs no longer eligible -> one `update(changed)` -> `recordDataChange()`. All or none.
- **Send back** (AC-25, AC-49, AC-64, AC-65): `currentSchedule()` -> load -> placement -> `SprintMembershipPolicy.sendBack` -> `update` -> `recordDataChange()`. No toast.
- **Mark not done** (AC-31): same shape with `SprintMembershipPolicy.markNotDone`.
- **Mark done** (AC-24): BT `markDone`; `.thisSprint` keeps the membership, so the task moves to Done at once (DS-3), no toast.
- **Create from My Sprint** (AC-19 to AC-22, AC-29, AC-56): BT create flow (trimmed title, default bucket = bucket of the most recently created task, else first in creation order); at step 5 `placeInActiveSprint(task)`: `currentSchedule()` -> `SprintMembership(sprintStart: current.start, carriedCount: 0)`, same insert. No offer.
- **Undo after a rollover** (APP-FLOW O-1 "Day change"): BT 5.4.1 runs `evaluateDay()` after every restore; a restored membership pointing to an ended sprint is normalized by 6.2 (unfinished in the ended sprint: carried; in a passed Next sprint section: moved, count kept). The restored task is otherwise exactly its snapshot (BT 5.4.2).

---

## 6. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them; time arrives as `today: CalendarDay`; day arithmetic is pure Gregorian (`CalendarDay`), so daylight saving never moves a sprint date.

### 6.1 `SprintWindowPolicy`
- `sprint(start:, length:) -> Sprint`: `lastDay = start + days - 1`, `nextSprintStart = start + days`.
- `firstSchedule(today:, length:) -> SprintSchedule`: sprint 1 starts today; `nextLength = length`; `previousSprintStart = nil`; `evaluatedThrough = today`.
- `lengthOptions(today:) -> [SprintLengthOption]`: for `SprintLength.allowedWeeks`, the last day of a sprint starting today.
- `nextSprint(of:) -> Sprint`: `sprint(start: current.nextSprintStart, length: nextLength)`.
- `advance(_:, today:) -> SprintSchedule`:
  - `today <= current.lastDay`: same sprint, `evaluatedThrough = max(…, today)`. Includes a clock set back before the start: sprints never move back (AC-42, AC-67).
  - `today > current.lastDay`: `first = nextSprint(of:)`; `index = first.start.days(to: today) / nextLength.days`; new current = `sprint(start: first.start + index * nextLength.days, length: nextLength)`, the sprint containing today (AC-41); `previousSprintStart = old current.start`. Arithmetic, no loop.
  - Invariant (AC-10, AC-11): no gap, no overlap, exactly one sprint per day from `firstSprintStart`.
- `position(of:, today:) -> SprintPosition`: `dayNumber = clamp(start.days(to: today) + 1, 1, length.days)`. Before the start it reads "Day 1" (AC-67).

### 6.2 `SprintRolloverPolicy.normalize(_ task:, schedule:) -> Task`
Applies only to an open task with `expiredOn == nil` and `membership.sprintStart < current.start`; `previous = schedule.previousSprintStart`:
- `sprintStart <= previous` (unfinished, no decision): `sprintStart = current.start`, `carriedCount += 1`, once however many sprints passed (AC-41).
- `sprintStart > previous` (it sat in a passed Next sprint section): `sprintStart = current.start`, count unchanged, so no new mark; an earlier count is kept (AC-57; decided).
- Unchanged: done tasks (placement `.completed` drops them from Done, AC-32), tasks with no membership (AC-15), tasks at or after `current.start` (normal-rollover Next sprint tasks and tasks carried in the check, AC-52, SC AC-7). Idempotent.

### 6.3 `SprintMembershipPolicy`
- `pull(task:, placement:, slot:, schedule:) -> Result<PullOutcome, TaskActionError>`, `PullOutcome = .updated(Task) | .unchanged`: done -> `.doneCannotBePulled` (AC-17); expired -> `.expiredCannotBePulled` (AC-37); same slot -> `.unchanged` (AC-16); other slot -> `.alreadyInSprint` (AC-44); `.none` -> membership at `current.start` or `current.nextSprintStart`, count 0, nothing else changed (AC-14, AC-49).
- `sendBack(task:, placement:) -> Result<Task, TaskActionError>`: `.thisSprint`, `.nextSprint` -> membership nil (count 0); anything else, including `.doneInThisSprint`, -> `.notInSprint` (AC-25, AC-65).
- `markNotDone(task:, placement:) -> Result<Task, TaskActionError>`: `.doneInThisSprint` -> `.open`, membership kept (AC-31); otherwise `.markNotDoneNotAllowed` (AC-48).

### 6.4 `PullCandidatePolicy.candidates(tasks:, buckets:, schedule:) -> PullCandidatesSnapshot`
Eligible: open, no membership, not expired, bucket exists; skipped planning suggestions are included (PL AC-20). Grouped by bucket in creation order, empty groups left out, each ordered by `TaskOrderingPolicy.bucketOrder`. Deadline is not a filter (AC-34). Empty reason: no in-sprint and no expired -> `.noOpenTasks`; only in sprint -> `.allInSprint`; only expired -> `.onlyExpired`; both -> `.inSprintOrExpired`.

### 6.5 `SprintBoardPolicy.split(_ placed:) -> (thisSprint, nextSprint, done)`
By placement, each ordered with `TaskOrderingPolicy.bucketOrder`: deadline soonest first, none last, then `createdAt`, then `id` (AC-39; Next sprint too, AC-63). Not-done before done holds because This sprint is above Done. Done is always expanded (DS-2): no collapse state anywhere.

### 6.6 `SprintEffortPolicy`
- `total(of: [Task]) -> EffortTotal`: sum of `EffortPolicy.hours(for:)`; `includesOpenEnded` if any task is `Effort.openEndedPoints`.
- `summary(thisSprint:, done:) -> SprintEffortSummary`: `done = total(of: done)`, `total = total(of: thisSprint + done)`. Next sprint uses `total(of:)`. No limit, no warning (AC-38).

### 6.7 `PlanningEntryPolicy.entry(schedule:, today:) -> PlanningEntry`
`.planThisSprint` when `!isFirstSprint` and `position.dayNumber` is 1 or 2; else `.planNextSprint` (AC-60). Reused by PL `PlanningWindowPolicy`. Never produces a card.

### 6.8 Reused
BT: `SprintPlacementPolicy`, `TaskOrderingPolicy`, `TaskCompletionPolicy`, `EffortPolicy`, `DefaultBucketPolicy`, `TaskDraftPolicy`, `SprintOfferPolicy`, `TransientBarTimingPolicy`. EX: `ExpiryPolicy.expire(_:today:) -> Task` meets this TSD's contract (EX TSD 6.1): sets `expiredOn` to the deadline day and clears membership; never clears `expiredOn`; idempotent. SC: `WrapUpCardPolicy` through `wrapUpCardEvaluation`.

---

## 7. Feature interactor protocols (exact signatures)

All `@MainActor`, in `Features/<Feature>/`, domain types only. Streams emit the current value, then on every relevant change, equal consecutive values dropped.

```swift
// Features/App/AppLaunchInteractor.swift  (BT, SP, SC, EX members)
@MainActor
protocol AppLaunchInteractor {
    func prepareForLaunch() async throws                                   // seed Inbox, then evaluateDay(); throws PersistenceError.loadFailed
    func appRouteUpdates() -> AsyncStream<AppRoute>                        // .onboarding while no schedule exists (AC-1, AC-4)
    func appDidBecomeActive() async                                        // AC-54
    func observeDayChanges() async                                         // runs until cancelled (AC-55)
    func observeWrapUpCard() async                                         // SC card recorder; runs until cancelled
    func dayEvaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?>   // EX 3.11
    func retryDayEvaluation() async                                        // never throws; runs evaluateDay()
    func dismissDayEvaluationIssue() async                                 // sets nil; the next trigger retries
}

// Features/Sprint/OnboardingInteractor.swift  (S-01)
@MainActor
protocol OnboardingInteractor {
    func onboardingUpdates() -> AsyncStream<OnboardingSnapshot>
    func startFirstSprint(length: SprintLength) async throws -> Sprint     // throws PersistenceError
}

// Features/Sprint/MySprintInteractor.swift  (S-02)
@MainActor
protocol MySprintInteractor {
    func mySprintUpdates() -> AsyncStream<MySprintSnapshot>
    func markDone(_ taskID: TaskID) async throws                           // BT +TaskCommands
    func markNotDone(_ taskID: TaskID) async throws
    func sendBackToBucket(_ taskID: TaskID) async throws
    func deleteTask(_ taskID: TaskID) async throws                         // BT +TaskCommands
    func dismissWrapUpCard(for sprintStart: CalendarDay) async throws      // SC "Not now"; throws PersistenceError; not a data change
}

// Features/Sprint/AddTasksPickerInteractor.swift  (S-04)
@MainActor
protocol AddTasksPickerInteractor {
    func pullCandidateUpdates() -> AsyncStream<PullCandidatesSnapshot>
    func addToSprint(_ taskIDs: [TaskID], slot: SprintSlot) async throws   // one save; throws PersistenceError
}

// Features/Sprint/SprintSettingsInteractor.swift  (S-06)
@MainActor
protocol SprintSettingsInteractor {
    func sprintSettingsUpdates() -> AsyncStream<SprintSettingsSnapshot>
    func setNextSprintLength(_ length: SprintLength) async throws          // throws PersistenceError
}
```

Behaviour defined here for BT signatures: `BucketDetailInteractor.addToSprint(_:slot:)`, `TaskEditorInteractor.addToSprint(_:slot:)`, `.sendBackToBucket(_:)`, `.markNotDone(_:)`, `createTask(…, origin: .mySprint)`.

Builders (PATTERNS 7); App passes the one `CoreInteractor`:
- `RootBuilder(interactor: AppLaunchInteractor)`, `OnboardingBuilder(interactor: OnboardingInteractor)`, `SprintSettingsBuilder(interactor: SprintSettingsInteractor)`.
- `MySprintBuilder(interactor: MySprintInteractor, taskEditorBuilder:, pickerBuilder:, settingsBuilder:, wrapUpBuilder: @MainActor (WrapUpLaunch) -> AnyView)`. Sheets come in as closures, so `MySprintViewModel` sees only its protocol.
- `AddTasksPickerBuilder(interactor: AddTasksPickerInteractor, fixedSlot: SprintSlot?, onAdded: ((Int) -> Void)?, closeFlow: (() -> Void)?)`. From My Sprint: `fixedSlot`, `onAdded`, `closeFlow` all nil. From planning: the planned slot, `PlanningViewModel.pickerDidAdd(count:)`, and the container's close (PL TSD 13).

---

## 8. ViewModels, state and display models

All `@MainActor @Observable final class`, each holding only its feature protocol; strings produced in the ViewModel. `DayFormatter` (Features/Shared, pure): `CalendarDay` -> "Sat 12 Jan" and the VoiceOver long form "Saturday 12 January". Rows: BT `TaskRowDisplayMapper` (`.mySprint`, `.picker`). Titles are shown as saved, trimmed (BT AC-49).

Shared effort formatting (`EffortTextFormatter`, pure, DS-4): `EffortTotal` -> "18h" / "12h+"; done part "9" / "10+"; VoiceOver "12 plus hours". So: "9 of 18h done", "2 of 12h+ done", "10+ of 12h+ done", "Next sprint · starts Sun 13 Jan · 11h+".

### 8.1 `RootViewModel` (Features/App)
- `route` = `.launching` | `.onboarding` | `.main` | `.loadFailed`.
- `launchAlert: LaunchAlertDisplay?`, non-nil exactly in `.loadFailed`: title "Can't open your tasks", no message, nothing about lost data, one button "Try Again" (no Cancel or OK) -> `retryLaunch()`, which calls `start()` again (AC-66). The screen behind it is the plain launch background.
- `issueAlert: SaveErrorAlert?` from `dayEvaluationIssueUpdates()`: "Couldn't save" / "Some tasks couldn't be updated for today. Try again.", "Try Again" -> `retryDayEvaluation()`, "OK" -> `dismissDayEvaluationIssue()`; presented from the overlay layer above sheets (EX 8.7).
- `start()` (View `.task`): 5.3. `sceneBecameActive()` -> `appDidBecomeActive()`. Onboarding to main goes straight to My Sprint (AC-46).

### 8.2 `OnboardingViewModel` (S-01)
- `rows: [LengthRowDisplay]` { `length`, `title` "2 weeks · last day Sat 12 Jan", `accessibilityLabel` "2 weeks, last day Saturday 12 January", `isSelected` }; recomputed when `today` changes.
- `selected` starts at `SprintLength.default`, never read from storage (AC-1, AC-4). No skip or close intent.
- `isStarting`; `alert` "Couldn't start your sprint" / "Your choice is still selected. Try again." ("Try Again", "OK"); selection kept.
- Intents: `select(_:)`, `start()`.

### 8.3 `MySprintViewModel` (S-02)
- `state` = `.loading` | `.loaded(MySprintDisplay)`.
- `MySprintDisplay`:
  - `header: HeaderDisplay` (DS-1: the first list section, scrolls away; there is no navigation subtitle property) { `positionText` "Day 5 of 14, last day Sat 12 Jan" (AC-5, AC-45, AC-67); `effortText: String?`, nil when This sprint and Done are empty (AC-38); `accessibilityLabel` "Day 5 of 14, last day Saturday 12 January. 9 of 18 hours done." }.
  - `card: WrapUpCardDisplay?` via SC `WrapUpCardDisplayMapper`, the first row below the header (AC-51, AC-58, AC-59).
  - `content`: `.fullEmpty(EmptyStateDisplay)` (all three sections empty; title "Nothing in this sprint yet"; `showsAddExisting = hasPullCandidates`, AC-18) or `.sections(thisSprint: ThisSprintDisplay, nextSprint: NextSprintSectionDisplay?, done: [MySprintRowDisplay])`.
  - `ThisSprintDisplay` = `.rows([MySprintRowDisplay])` | `.inlineEmpty(showsAddExisting:)` "Nothing in this sprint yet." | `.allDone(text:, showsAddExisting:)` "Everything in this sprint is done. The next sprint starts Sun 13 Jan."
  - `NextSprintSectionDisplay` { `headerText` "Next sprint · starts Sun 13 Jan · 6h"; `footerText` "You can mark these done once the next sprint starts."; `rows` }, nil when empty (AC-33).
  - `MySprintRowDisplay` { `row: TaskRowDisplay`; `actions: [MySprintRowAction]` } with `MySprintRowAction = .sendBackToBucket | .delete`: This sprint and Next sprint rows `[.sendBackToBucket, .delete]`; Done rows `[.delete]` only (AC-65). `canMarkDone` false on Next sprint rows (AC-52); `canMarkNotDone` on Done rows; `carriedText` "Carried once" / "Carried 2 times" (AC-40); no badge.
  - `planMenuTitle`: "Plan next sprint" | "Plan this sprint" (AC-60). No check entry in the menu.
- `presented: MySprintSheet?` = `.newTask` | `.editTask(TaskID)` | `.addTasks` | `.settings` | `.wrapUp(WrapUpLaunch)`.
- `inFlight: Set<TaskID>`: a row's done button is disabled until its call returns; the row moves when the stream emits, at once (DS-3).
- `alert: SaveErrorAlert?`: O-5 action variant "Nothing was changed. Try again." with retry.
- Intents: `toggleDone(_:)` (This sprint -> `markDone`; Done -> `markNotDone`, AC-31), `openTask(_:)` (changes nothing), `sendBack(_:)`, `delete(_:)`, `newTask()`, `addExisting()`, `openSettings()`, `openPlanning()` -> `.wrapUp(WrapUpLaunch(sprintStart: snapshot.sprint.start, rootStep: .planning(snapshot.planningEntry)))`, `openWrapUp()` -> `.wrapUp(WrapUpLaunch(sprintStart: card.sprintStart, rootStep: card.startStep))`, `dismissCard()` -> `dismissWrapUpCard(for:)` (failure: O-5, card stays full).

### 8.4 `AddTasksPickerViewModel` (S-04)
- `fixedSlot: SprintSlot?`; `slot` starts `.thisSprint` (D-7 A); `showsSegment = fixedSlot == nil`, labels "This sprint" / "Next sprint" (AC-43).
- `caption: String?`: fixed slot only, "Adds to the next sprint" / "Adds to this sprint".
- `sections: [PickerSectionDisplay]` { `title` (bucket name), `rows` }; `selection: Set<TaskID>`, pruned on each snapshot.
- `emptyMessage: String?` from `PullEmptyReason`; `buttonTitle` "Add tasks" (disabled) / "Add 1 task" / "Add 3 tasks"; `isAddEnabled`.
- `alert` (action variant); selection and segment kept on failure. `didFinish`.
- Intents: `toggle(_:)`, `setSlot(_:)`, `add()` (on success calls `onAdded(count)` if set, then finishes), `cancel()` (also Back in the planning variant), `close()` (calls `closeFlow`; shown only when set).

### 8.5 `SprintSettingsViewModel` (S-06)
- `rows: [LengthRowDisplay]` from `SprintLength.allowedWeeks`; checked = `nextLength`.
- `footerText`: unchanged "Sprints are 2 weeks. This sprint's last day is Sat 12 Jan."; pending "From the next sprint, starting Sun 13 Jan, sprints are 3 weeks. This sprint keeps its last day, Sat 12 Jan." (AC-8); singular for 1 week.
- `announcement: String?` after a successful change; `alert` keeps the previous row checked.
- Intents: `select(_:)` (checked row: nothing), `done()`.

### 8.6 Task editor from My Sprint
BT `TaskEditorViewModel` with `.new(.mySprint)`: caption "Adds to this sprint"; keeps the draft on error (AC-29); a title of only spaces shows "Add a title to save." (AC-20); switches in place to the expired variant (AC-62). No new type.

---

## 9. Error handling

### 9.1 Types
BT `TaskActionError` (with this TSD's cases `noActiveSprint`, `doneCannotBePulled`, `expiredCannotBePulled`, `alreadyInSprint`, `notInSprint`, `markNotDoneNotAllowed`), `PersistenceError` (`loadFailed`, `saveFailed`), EX `DayEvaluationIssue`. No new type.

### 9.2 Surfacing
| Failure | Shown as |
|---|---|
| Store cannot be opened at launch (`loadFailed` from `prepareForLaunch`) | "Can't open your tasks", "Try Again" only (8.1, AC-66) |
| Any user action, including its `ensureDayEvaluated()` | O-5 action variant; "Try Again" repeats the call. Onboarding: its own alert. Editor: keeps the draft |
| Day evaluation (launch, loop, retry, after undo) with an expiry in the failed work | Root alert "Some tasks couldn't be updated for today." (EX 3.11); tasks unchanged |
| Day evaluation with only rollover changes | Logged; next trigger retries |
| `TaskActionError` guard cases, `taskNotFound` | Silent; the stream already shows the truth |
| `dismissWrapUpCard` | O-5 in My Sprint; card stays full |
| Stream read failure | Last good value kept; logged |

### 9.3 Concurrency and conflicts
- The evaluation writes with compare-and-set (`replaceSchedule`, `replaceIfUnchanged`) and re-reads on conflict, so a user's edit, send back or length change during an evaluation is never lost. Two evaluations at once are safe (idempotent, CAS).
- User actions write with plain `update` after a fresh read; the latest user action wins.
- Accepted risk: if the app stops between the schedule and task writes and then stays closed through another whole sprint, Next sprint tasks of the first passed sprint get one "carried" mark too many. No data is lost. A cross-Manager transaction would need an ADR and is not proposed.

---

## 10. Testing approach (PATTERNS 10)

- Policies (table-driven): `SprintWindowPolicyTests`, `SprintRolloverPolicyTests` (plus SC rows `carriedInCheck_keepsCountAtRollover`, `undecided_carriedPlusOne_neverDone`, `missedSprints_undecidedCarriedOnce`), `SprintMembershipPolicyTests`, `PullCandidatePolicyTests` (plus `skippedSuggestion_included`), `SprintBoardPolicyTests`, `SprintEffortPolicyTests`, `PlanningEntryPolicyTests`, `CalendarDayTests`.
- CoreInteractor (fakes: `FakeTaskManager`, `FakeBucketManager`, `FakeSprintManager` with controllable CAS for schedule and card memory, `FakeTransientBarManager`, `FakeDayManager` with manual `today`, controllable `dayUpdates` and a recorded issue): `CoreInteractorAppLaunchTests`, `…OnboardingTests`, `…MySprintTests` (plus `test_noPlanningEver_rolloverNormal_pullStillWorks`), `…AddTasksPickerTests`, `…SprintSettingsTests`, `…SprintCommandsTests` (plus `test_sendBackCarriedTask_leavesNextSprint_staysInBucket`), `…DayEvaluationTests` (CAS losses; failure with and without expiry; plus `test_rollover_ignoresPlanningMemory` and the SC rows).
- ViewModels: `RootViewModelTests`, `OnboardingViewModelTests`, `MySprintViewModelTests`, `AddTasksPickerViewModelTests`, `SprintSettingsViewModelTests`, `EffortTextFormatterTests`, with `Fake<Feature>Interactor`. Locale pinned to en_GB.
- Managers: `SwiftDataSprintManagerTests` (in memory; relaunch on an on-disk temporary store; card memory), `SwiftDataTaskManagerTests` additions, `DefaultDayManagerTests` (`FakeClockService`, `FakeTimeChangeService`, issue stream).
- XCUITest (fixed clock, in-memory store via launch arguments): `OnboardingUITests`, `MySprintUITests`, `SprintSettingsUITests`, `LaunchUITests.test_storeUnreadable_showsCantOpenAlert_tryAgain` (launch argument injects a failing `PersistenceService`).

---

## 11. Acceptance criteria coverage

| AC | Type(s) | Test(s) |
|---|---|---|
| AC-1 | `AppRoute.onboarding` from nil schedule; `OnboardingViewModel` (four rows, default, no skip) | `RootViewModelTests.test_noSchedule_routesToOnboarding`; `OnboardingViewModelTests.test_initial_fourOptions_twoWeeksSelected`; UI `OnboardingUITests.test_firstLaunch_showsOnboarding_noSkipOrClose` |
| AC-2 | `SprintWindowPolicy.firstSchedule`, `+Onboarding` | `SprintWindowPolicyTests.firstSchedule_startsToday_14Days`; `CoreInteractorOnboardingTests.test_startDefault_twoWeeksFromToday`; UI `OnboardingUITests.test_acceptDefault_showsDay1of14` |
| AC-3 | Same, other length | `OnboardingViewModelTests.test_selectThreeWeeks_start_passesThreeWeeks`; `CoreInteractorOnboardingTests.test_startOneWeek_lastDayIsDay7` |
| AC-4 | Nothing written before `startFirstSprint`; `selected` not stored | `CoreInteractorAppLaunchTests.test_relaunchBeforeOnboarding_routesOnboarding`; `SwiftDataSprintManagerTests.test_noScheduleUntilStarted_afterContainerRecreation` |
| AC-5 | `SprintWindowPolicy.position`, `HeaderDisplay`, `DayFormatter` | `SprintWindowPolicyTests.position_day5of14`; `MySprintViewModelTests.test_header_day5of14_lastDaySat12Jan` |
| AC-6 | `setNextSprintLength` writes `nextLength` only | `CoreInteractorSprintSettingsTests.test_setLength_currentSprintUnchanged` |
| AC-7 | `advance` uses `nextLength` | `SprintWindowPolicyTests.advance_newSprintHasNextLength`; `CoreInteractorDayEvaluationTests.test_rolloverAfterLengthChange_newLength` |
| AC-8 | `SprintSettingsViewModel.footerText`, `announcement` | `SprintSettingsViewModelTests.test_afterChange_footerSaysFromNextSprintWithDate` |
| AC-9 | `setNextLength` latest wins | `SwiftDataSprintManagerTests.test_setNextLengthTwice_lastWins`; `CoreInteractorSprintSettingsTests.test_twoChanges_rolloverUsesLatest` |
| AC-10 | `sprint` / `advance` | `SprintWindowPolicyTests.advance_nextStartsDayAfterLastDay_noGap` |
| AC-11 | One `currentSprint`; single record | `SprintWindowPolicyTests.exactlyOneSprintContainsEachDay`; `SwiftDataSprintManagerTests.test_duplicateRecords_earliestWins` |
| AC-12 | `PullCandidatePolicy`, picker multi-select, one save | `PullCandidatePolicyTests.allBucketsListed_excludesInSprintAndExpired`; `AddTasksPickerViewModelTests.test_selectSeveral_addPassesAll`; `CoreInteractorAddTasksPickerTests.test_addSeveral_oneSave` |
| AC-13 | `TaskRowDisplayMapper` `.mySprint` | `MySprintViewModelTests.test_row_titleEffortTypeDateBucket`; `TaskRowDisplayMapperTests.test_mySprintContext_noBadge` |
| AC-14 | `pull` keeps attributes; BT badge | `SprintMembershipPolicyTests.pull_keepsBucketEffortDeadline`; `CoreInteractorSprintCommandsTests.test_addToNextSprint_bucketDetailShowsNextSprintBadge` |
| AC-15 | Rollover ignores no-membership tasks | `SprintRolloverPolicyTests.noMembership_untouched`; `CoreInteractorDayEvaluationTests.test_rollover_neverAddsTasks` |
| AC-16 | `pull` `.unchanged`; picker excludes | `SprintMembershipPolicyTests.alreadyInSameSlot_unchanged`; `PullCandidatePolicyTests.excludesTasksInAnySprint` |
| AC-17 | `pull` `.doneCannotBePulled`; picker excludes | `SprintMembershipPolicyTests.done_rejected`; `PullCandidatePolicyTests.excludesDone` |
| AC-18 | `.fullEmpty`, `hasPullCandidates` | `MySprintViewModelTests.test_emptyWithCandidates_offersNewAndExisting`; `.test_emptyWithoutCandidates_offersNewOnly` |
| AC-19 | BT create + `placeInActiveSprint`; `DefaultBucketPolicy` | `CoreInteractorTaskEditorTests.test_createFromMySprint_titleOnly_defaults_inActiveSprint`; UI `MySprintUITests.test_createTask_appearsInThisSprint` |
| AC-20 | BT `TaskDraftPolicy` trim (`.titleEmpty`) | `TaskDraftPolicyTests` rows "", "   "; `TaskEditorViewModelTests.test_mySprintOrigin_emptyOrSpacesTitle_showsMessage_noCall` |
| AC-21 | `.mySprint` create stores chosen bucket | `CoreInteractorTaskEditorTests.test_createFromMySprint_listedInChosenBucketDetail` |
| AC-22 | Same, chip changed | `CoreInteractorTaskEditorTests.test_createFromMySprint_changedBucket_savedThereAndInSprint` |
| AC-23 | BT `updateTask` keeps membership | `CoreInteractorTaskEditorTests.test_updateTaskInSprint_keepsMembership`; `CoreInteractorMySprintTests.test_editedTask_snapshotShowsChange` |
| AC-24 | BT `markDone` keeps membership; `SprintBoardPolicy` (DS-3) | `CoreInteractorMySprintTests.test_markDone_movesToDone_absentFromBucketDetail`; `MySprintViewModelTests.test_markDone_rowInDoneOnNextSnapshot_noToast` |
| AC-25 | `sendBack` | `SprintMembershipPolicyTests.sendBack_thisAndNext_clearsMembershipOnly`; `CoreInteractorSprintCommandsTests.test_sendBack_leavesSnapshot_staysInBucket_noTransientBar` |
| AC-26 | No network import or entitlement | Review checklist; suites run with no network client |
| AC-27 | No permission API, no usage keys | Review checklist; UI suites assert no system alert |
| AC-28 | `SwiftDataSprintManager`, `SwiftDataTaskManager` | `SwiftDataSprintManagerTests.test_schedule_survivesContainerRecreation`; `SwiftDataTaskManagerTests.test_membership_survivesContainerRecreation` |
| AC-29 | BT editor keeps draft; rollback | `TaskEditorViewModelTests.test_mySprintOrigin_saveFails_keepsDraft_retrySucceeds` |
| AC-30 | `MySprintViewModel.newTask()`; BT "+" | `MySprintViewModelTests.test_newTask_presentsEditorFromMySprint`; UI `MySprintUITests.test_plusInBothTabs_opensEditor` |
| AC-31 | `markNotDone`; `toggleDone` / `openTask` | `SprintMembershipPolicyTests.markNotDone_doneInThisSprint_reopensKeepsMembership`; `MySprintViewModelTests.test_doneCheckmark_callsMarkNotDone_rowTap_opensEditorOnly` |
| AC-32 | `SprintPlacementPolicy` `.completed` | `CoreInteractorDayEvaluationTests.test_rollover_doneSectionEmpty`; `SprintPlacementPolicyTests.doneInPastSprint_isCompleted` |
| AC-33 | `pull(.nextSprint)`, `SprintBoardPolicy` | `SprintBoardPolicyTests.nextSprintMembership_inNextSectionOnly`; `MySprintViewModelTests.test_nextSprintSection_shownOnlyWithTasks` |
| AC-34 | `addToSprint` shows nothing | `CoreInteractorSprintCommandsTests.test_addDeadlineAfterSprintEnd_noTransientBar` |
| AC-35 | BT `deleteTask` / `deleteBucket` | `CoreInteractorTaskCommandsTests.test_deleteTask_removesFromSprint_showsUndo` (BT); `CoreInteractorMySprintTests.test_deletedTask_leavesSnapshot` |
| AC-36 | `ExpiryPolicy.expire` in `runDayEvaluation` | `CoreInteractorDayEvaluationTests.test_deadlinePassed_inSprint_expiredAndMembershipCleared` |
| AC-37 | `pull` `.expiredCannotBePulled`; picker; BT `canAddToSprint` | `SprintMembershipPolicyTests.expired_rejected`; `PullCandidatePolicyTests.onlyExpired_reason`; `TaskRowDisplayMapperTests.test_expired_cannotAddToSprint` |
| AC-38 | `SprintEffortPolicy`, `EffortTextFormatter` (DS-4) | `SprintEffortPolicyTests` (10 counts as 10, open-ended flags); `EffortTextFormatterTests` ("9 of 18h done", "2 of 12h+ done", "10+ of 12h+ done"); `MySprintViewModelTests.test_effortLine_noWarning` |
| AC-39 | `SprintBoardPolicy` + `bucketOrder` | `SprintBoardPolicyTests.order_deadlineThenCreated_noneLast_doneAfterOpen` |
| AC-40 | Rollover `carriedCount`; `carriedText` | `SprintRolloverPolicyTests.unfinished_carriedPlusOne`; `TaskRowDisplayMapperTests.test_carriedText_onceAndTwoTimes` |
| AC-41 | `advance` arithmetic; rollover +1 once; no screen | `SprintWindowPolicyTests.advance_severalMissed_sprintContainsToday`; `CoreInteractorDayEvaluationTests.test_missedSprints_carriedOnce_noTransientBar` |
| AC-42 | `advance` never back; `expire` never clears; `TimeChangeService` | `CoreInteractorDayEvaluationTests.test_clockSetBack_expiredTasksStay`; `DefaultDayManagerTests.test_timeZoneChange_emitsNewDay` |
| AC-43 | `SprintSlot`; segment; BT O-3 | `AddTasksPickerViewModelTests.test_segment_twoChoices_startsThisSprint_forwardsSlot`; `BucketDetailViewModelTests.test_pullInChoice_offersExactlyTwo_forwardsSlot` (BT) |
| AC-44 | `pull` `.alreadyInSprint`; no move action | `SprintMembershipPolicyTests.thisSprintToNext_rejected`; `CoreInteractorSprintCommandsTests.test_sendBackThenAddNext_inNextSection` |
| AC-45 | `position` / `advance` | `SprintWindowPolicyTests.lastDay_isDay14of14_stillActive`; `.nextMidnight_nextSprintActive` |
| AC-46 | Route `.onboarding` -> `.main`; start creates nothing else | `RootViewModelTests.test_afterStart_routesMain_noIntermediate`; `CoreInteractorOnboardingTests.test_start_noCardNoBars` |
| AC-47 | BT bucket deletion and undo (task records) | `CoreInteractorBucketDeletionTests.test_deleteBucket_removesDoneSectionTasks_undoRestoresThem` (BT); `CoreInteractorMySprintTests.test_undoBucketDeletion_doneBack` |
| AC-48 | BT `TaskCompletionPolicy` `.none`; `markNotDone` rejects `.completed` | `CoreInteractorTaskCommandsTests.test_markDone_noSprint_showsUndo_noDoneEntry` (BT); `SprintMembershipPolicyTests.markNotDone_completed_rejected` |
| AC-49 | nil membership = count 0; `pull` starts at 0 | `SprintMembershipPolicyTests.sendBackCarried_thenPull_countZero`; `SwiftDataTaskManagerTests.test_nilMembership_writesCarriedZero` |
| AC-50 | BT `SprintOfferPolicy`; accept -> `addToSprint(.thisSprint)` | `SprintOfferPolicyTests` (BT); `CoreInteractorTransientBarsTests.test_acceptOffer_addsToThisSprint` (BT) |
| AC-51 | SC `WrapUpCardPolicy` compact memory; `dismissWrapUpCard`; `card` | `CoreInteractorWrapUpCardTests.test_notNow_compactUntilSprintEnds_goneAfterRollover` (SC); `MySprintViewModelTests.test_dismissCard_callsInteractor_compactRowReopens` |
| AC-52 | Mapper `canMarkDone`; rollover | `TaskRowDisplayMapperTests.test_nextSprint_cannotMarkDone` (BT); `CoreInteractorDayEvaluationTests.test_rollover_nextSprintTask_becomesThisSprint_canMarkDone` |
| AC-53 | BT `TransientBarTimingPolicy` | `TransientBarTimingPolicyTests` (BT); `DefaultTransientBarManagerTests.test_withAT_barOutlives6s` (BT) |
| AC-54 | `sceneBecameActive` -> `DayManager` -> `evaluateDay` | `RootViewModelTests.test_sceneActive_callsAppDidBecomeActive`; `DefaultDayManagerTests.test_becameActiveAfterMidnight_emits`; `CoreInteractorAppLaunchTests.test_dayEmission_runsEvaluation` |
| AC-55 | Midnight sleep; streams merge `dayUpdates` | `DefaultDayManagerTests.test_emitsAtLocalMidnight_withFakeClock`; `CoreInteractorMySprintTests.test_dayChange_newSnapshot_positionRolloverExpiry` |
| AC-56 | BT `DefaultBucketPolicy` | `CoreInteractorTaskEditorTests.test_newTaskContext_mySprint_afterLastUsedDeleted` |
| AC-57 | Rollover `sprintStart > previous`, count kept | `SprintRolloverPolicyTests.passedNextSprintTask_movedWithoutCarry_keepsEarlierCount`; `CoreInteractorDayEvaluationTests.test_missedSprints_nextSectionTask_notCarried` |
| AC-58 | SC recorder + policy; snapshot merges card memory | `WrapUpCardPolicyTests.noMemory_somethingArrives_full_recordsShown` (SC); `CoreInteractorWrapUpCardTests.test_unfinishedAddedAfterCheckDayBegan_cardAppearsFull` (SC); `CoreInteractorMySprintTests.test_cardMemoryChange_reemitsSnapshot` |
| AC-59 | SC policy compact row; `SprintCheckViewModel.nothingLeft` | `WrapUpCardPolicyTests.fullMemory_nothingLeft_compact_recordsCompact` (SC); `MySprintViewModelTests.test_compactCard_rendered` |
| AC-60 | `PlanningEntryPolicy`, `planMenuTitle`; no card | `PlanningEntryPolicyTests` (sprint 1 days 1-2 next; sprint 2 days 1-2 this; day 3 next); `MySprintViewModelTests.test_planMenuTitle_followsEntry_opensWrapUpOnPlanning` |
| AC-61 | Data-change rule (5.2) | `CoreInteractorDataChangeTests.test_withAT_readsAndSubscriptions_doNotEndToasts` (BT); `CoreInteractorDayEvaluationTests.test_evaluation_doesNotEndToasts` |
| AC-62 | `expire` clears membership; BT editor switch | `CoreInteractorDayEvaluationTests.test_midnight_expiresSprintTask_editorSnapshotIsExpired`; `TaskEditorViewModelTests.test_taskExpiresWhileEditing_switchesInPlace_keepsTitleAndEffort` (BT) |
| AC-63 | `SprintBoardPolicy` Next sprint order | `SprintBoardPolicyTests.nextSprint_deadlineSoonestFirst_noneLast_thenCreated` |
| AC-64 | `sendBack` shows no bar | `CoreInteractorSprintCommandsTests.test_sendBack_noTransientBar`; `MySprintViewModelTests.test_sendBack_noToast` |
| AC-65 | `MySprintRowDisplay.actions` (Done: delete only); `sendBack` rejects `.doneInThisSprint`; BT editor actions | `MySprintViewModelTests.test_doneRow_noSendBackAction`; `SprintMembershipPolicyTests.sendBack_doneInThisSprint_rejected`; `TaskEditorViewModelTests.test_doneSectionTask_markNotDoneAndDeleteOnly_noSendBack` (BT) |
| AC-66 | BT 5.6 lazy open, `PersistenceError.loadFailed`; `RootViewModel.launchAlert`, `retryLaunch` | `RootViewModelTests.test_loadFailed_showsCantOpenAlert_tryAgainOnly_noMessage`; `.test_tryAgain_callsPrepareForLaunchAgain_thenRoutes`; `CoreInteractorAppLaunchTests.test_loadFailed_noSeed_retryThenSeedsOnce` (BT); UI `LaunchUITests.test_storeUnreadable_showsCantOpenAlert_tryAgain` |
| AC-67 | `advance` never moves back; `position` clamp | `SprintWindowPolicyTests.todayBeforeStart_noChange_positionDay1`; `MySprintViewModelTests.test_clockSetBack_headerDay1SameLastDay` |

---

## 12. Changes traced

### 12.1 Applied here from other TSDs
| Source | Item | Where |
|---|---|---|
| SC 13 SP 1 | `SprintManager` card memory methods; `WrapUpCardRecord` owned by `SwiftDataSprintManager` | 3, 4.3 |
| SC 13 SP 2 | `MySprintSnapshot.wrapUpCard` from `wrapUpCardEvaluation`; stream merges card memory | 2, 5.1 |
| SC 13 SP 3 | `MySprintInteractor.dismissWrapUpCard(for:)`; 5.2 reworded to "changes task, bucket or sprint data" | 5.2, 7 |
| SC 13 SP 4 | `MySprintSheet.wrapUp(WrapUpLaunch)` replaces `.planning`; `card`, `openWrapUp()`, `dismissCard()`; `openPlanning()` builds the launch | 8.3 |
| SC 13 SP 5 | `observeWrapUpCard()`, run with `observeDayChanges()` | 5.3, 7 |
| SC 13 SP 6 | Rollover, day evaluation and send-back test rows | 10 |
| SC 13 SP 7 | Carry, `WrapUpCard`, card memory: met; "Expected of TSDs not written yet" removed | 1 |
| PL 13 SP 1 | `AddTasksPickerBuilder(onAdded:closeFlow:)`, fixed-slot `caption`, Back as Cancel, Close | 7, 8.4 |
| PL 13 SP 2 | `PullCandidatePolicy` skipped-included test row | 6.4, 10 |
| PL 13 SP 3 | Planning from the More menu opens the S-03 container on S-03b | 8.3 |
| PL 13 SP 4 | `test_rollover_ignoresPlanningMemory`, `test_noPlanningEver_rolloverNormal_pullStillWorks` | 10 |
| EX 13 SP 1 | `ExpiryPolicy.expire` contract met | 6.8 |
| EX 13 SP 2 | "Never shown" reversed for failed work that includes an expiry | 5.4, 9.2 |
| EX 13 SP 3 | `DayManager.setEvaluationIssue`, `evaluationIssueUpdates` | 4.2 |
| EX 13 SP 4 | `dayEvaluationIssueUpdates`, `retryDayEvaluation`, `dismissDayEvaluationIssue`; `RootViewModel.issueAlert` | 7, 8.1 |
| EX 13 SP 5 | `ensureDayEvaluated()` callers add `extend`, `updateTask` | 5.4 |
| BT 12 follow-up | Launch alert copy "Can't open your tasks"; open point 1 answered | 8.1, 14 |

Also applied from the decisions: AC-63 to AC-67; DS-1 (header is list content), DS-2 (no Done collapse state), DS-3 (done moves at once), DS-4 (`EffortTotal`, "+" formatting); trimmed titles and entity limits (BT); bucket deletion ending its tasks' pending undo toasts (BT 5.5); card recorded even if My Sprint is never opened; carried count kept from a passed Next sprint section and reset on expiry.

### 12.2 Applied by the BT TSD
SP 12.1 to 12.10 of the previous draft (`Sprint.length`, `CalendarDay` arithmetic, `SprintManager`, `TaskManager`, `DayManager`, `AppLaunchInteractor`, `TaskActionError`, row mapper fields and contexts, no "Marked done" toast in the active sprint, `evaluateDay` / `ensureDayEvaluated` names): all applied (BT TSD 12).

### 12.3 New, for the owners of other TSDs (not edited here)
1. BT TSD 6.3: the DS-4 reference `SprintEffortSummary.includesOpenEnded` becomes `EffortTotal.includesOpenEnded` (`SprintEffortSummary.done` / `.total`). Text only.
2. EX TSD 5.3: the issue is set only by `evaluateDay()` (non-user triggers). When the evaluation runs inside a user action's `ensureDayEvaluated()`, the action's O-5 tells the user instead, so one failure never shows two alerts. A failed schedule write with a pending expiry also sets the issue.
3. PL TSD: `MySprintSheet.planning` no longer exists (SP 3 met by `.wrapUp(...rootStep: .planning(entry))`). Optionally `PlanningTotal` can reuse `EffortTotal`. (Removing `leavePlanning` per the decision is already listed by the BT TSD.)

---

## 13. Fit with PATTERNS.md

- Layers View -> ViewModel -> feature protocol -> CoreInteractor -> Manager -> Service; every ViewModel knows only its protocol; sheets and the picker's hooks arrive as closures from App (PATTERNS 1, 7).
- `CoreInteractor.swift` unchanged; behaviour in per-feature extensions and private helpers, each under about 200 lines (snapshot assembly split out) (PATTERNS 3).
- Three model kinds kept apart; `SprintScheduleRecord` CloudKit-compatible; no `@Query` (PATTERNS 4).
- Policies pure, `today` passed in, called only by CoreInteractor; ViewModels read limits from `SprintLength.allowedWeeks` (PATTERNS 5).
- No Manager calls another; the evaluation issue is in-memory `DayManager` state; schedule-then-tasks ordering is in CoreInteractor (PATTERNS 2).
- No third-party dependency (hand-written stream merge), no sync, no notifications (PATTERNS 11, V2).

Therefore no ADR.

---

## 14. Resolved and open points

Answered by the 2026-12-28 decisions:
1. **Store cannot be opened at launch**: plain alert "Can't open your tasks", "Try Again" only, nothing about lost data; retry calls `prepareForLaunch()` (AC-66; 8.1, BT 5.6).
2. **Next sprint order**: deadline, then creation date (AC-63; 6.5).
3. **Effort 10 in totals**: counted as 10 and shown with "+" ("12h+", "10+ of 12h+ done") (DS-4; 6.6, 8).
4. **Clock set back before the sprint start**: the sprint does not move back; header "Day 1" (AC-67; 6.1).
5. **"Carried once" after missed sprints**: +1 once (SP 3.3; 6.2). A task from a passed Next sprint section keeps an earlier count; expiry resets the count (SC decision; 3, 6.2).
6. **Done-section tasks**: no "Send back to bucket" (AC-65; 6.3, 8.3).
7. **No undo toast after "Send back to bucket"** (AC-25, AC-64; 5.2).
8. **Failed move to Expired**: retry alert worded about saving (EX 3.11; 5.4).
9. **Card recorded even if My Sprint is never opened** (5.3).
10. **Header and Done section layout**: DS-1, DS-2, DS-3 (8.3).

Open: none.
