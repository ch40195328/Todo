Status: Draft

# TSD: Expired Bucket

Sources: `docs/fsd/expired-bucket.md` (Approved, "EX"), `docs/arch/PATTERNS.md` (law), `docs/tsd/buckets-and-tasks.md` ("BT TSD"), `docs/tsd/sprints.md` ("SP TSD"), `docs/tsd/sprint-planning.md` ("PL TSD"), `docs/tsd/sprint-check.md` ("SC TSD"), all Draft. The changes each of them proposes to the others (SP TSD 12, PL TSD 13, SC TSD 13) are assumed applied. `docs/design/ux/APP-FLOW.md` (Approved; S-07 item 2, S-10, S-11, S-12, O-1, O-2, O-5, O-6, O-7, Global states, 4.4), `docs/DECISIONS.md`. For consistency only: `docs/design/ux/expired-bucket.md` (Draft, "EX UX doc").

This document says how V1 feature 5 is built: `ExpiryPolicy`, moving tasks to Expired at the date check, the Expired list (S-10) and its count badge, Extend (S-11, sheet and pushed), marking done and deleting from Expired, the expired variant of the Task editor (S-12) including the switch in place, and the bars after extending (O-2 Extend form, O-6).

AC IDs without a prefix are EX ACs. No ADR was needed (section 14). Changes to other TSDs are in section 13.

---

## 1. Scope

In scope:
- `ExpiryPolicy` (named in PATTERNS 5), honouring the contract in SP TSD 6.9.
- The expiry step of the day evaluation (launch, foreground, local midnight) and how a failed move is told to the user (EX 3.11).
- What "in Expired" means everywhere: the S-07 count badge, the S-08 filter, the bucket deletion count.
- S-10 Expired: list, order, overdue label, row actions, the "last task handled" pop.
- S-11 Extend: +1 day, +1 week, a chosen date (today or later), deadline type change including to none; return to the original bucket; the O-2 Extend form or the O-6 bar.
- Mark done and delete from Expired, and their undo (through BT TSD mechanisms).
- S-12: the expired variant of the Task editor (one ViewModel and one interactor, as the BT TSD decided), Extend pushed inside it, and the switch in place when the edited task expires.

Owned by other TSDs and only called here:
- BT TSD: `Task.expiredOn` field and its storage, `TaskEditorInteractor` / `TaskEditorViewModel`, `markDone`, `deleteTask`, undo toasts and their timing, `recordDataChange()`, `showUndo(_:)`, `showSprintOffer(_:)`, `SprintOfferPolicy`, `TransientBarTimingPolicy`, `TaskRowDisplayMapper`, bucket deletion, `BucketListSnapshot.expiredTaskCount`.
- SP TSD: `evaluateDay()`, `ensureDayEvaluated()`, `DayManager`, `TimeChangeService`, `SprintRolloverPolicy`, `SprintMembershipPolicy` (rejects expired tasks), the stream-merge helper, `DayFormatter`.
- SC TSD: `TaskOrderingPolicy.deadlineOrderFirmFirst` (reused for S-10 order), `SprintCheckPolicy` (excludes expired tasks).
- PL TSD: `PlanningSuggestionPolicy` rule 2 (excludes expired tasks).

---

## 2. Domain entities (Domain/Entities, Foundation only)

All `struct` / `enum`, `Sendable`, `Hashable`. Reused unchanged: `TaskID`, `BucketID`, `CalendarDay` (with SP TSD `adding(days:)` and `days(to:)`), `Effort`, `Deadline`, `DeadlineKind`, `TaskStatus`, `SprintMembership`, `Task` (with `expiredOn`, `ignoredSprintOfferDays`, `planningMemory`), `Bucket`, `Sprint`, `SprintSchedule`, `PlacedTask`, `TransientBar`, `SprintOfferContext` (its `.extend(bucketName:)` case is used here).

### 2.1 Meaning of `Task.expiredOn`
- `expiredOn != nil` and `status == .open` means "the task is in the Expired bucket". This is the only definition, used by every snapshot (`ExpiryPolicy.isInExpired`, 6.3).
- Its value is the task's deadline day at the moment it expired, which is the date shown as "the deadline date that passed" (EX 3.2 "The date it expired is the deadline date shown"). It is therefore deterministic and the same whichever evaluation set it.
- It is set only by `ExpiryPolicy.expire` and cleared only by `ExpiryPolicy.extend`. Mark done keeps it (so the undo snapshot and the stored record agree; a done task is never listed, BT AC-36). Delete removes the record.

### 2.2 New types

```swift
/// How long ago an expired task was due (EX 3.4).
enum OverdueAge: Hashable, Sendable {
    case days(Int)                   // whole days since the deadline day, >= 1
    case notCounted                  // today is on or before the deadline day: only after a clock or time zone change (AC-33)
}

/// A task as S-10 lists it.
struct ExpiredTaskItem: Hashable, Sendable {
    let task: Task
    let bucketName: String           // the original bucket (EX 3.2)
    let overdue: OverdueAge
}

struct ExpiredListSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let items: [ExpiredTaskItem]     // ordered (6.4); empty means Expired is empty and S-10 pops (AC-34)
}

/// The two quick options, counted from today (EX 3.6, AC-37).
struct ExtendQuickDays: Hashable, Sendable {
    let plusOneDay: CalendarDay      // today + 1
    let plusOneWeek: CalendarDay     // today + 7
}

/// Firm or Soft, the two kinds that carry a date. Someday is a separate request case.
enum DatedDeadlineKind: Hashable, Sendable { case firm, soft }

enum ExtendDate: Hashable, Sendable {
    case plusOneDay
    case plusOneWeek
    case chosen(CalendarDay)         // from the date picker
}

/// What the user asked for in S-11. Invalid combinations (Someday with a date) cannot be expressed.
enum ExtendRequest: Hashable, Sendable {
    case dated(DatedDeadlineKind, ExtendDate)
    case someday                     // "Save as Someday" (AC-26)
}

/// What S-11 shows. There is deliberately no "suggested date" field (AC-25).
struct ExtendSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let taskID: TaskID
    let title: String
    let currentKind: DatedDeadlineKind       // starting segment (AC-27)
    let expiredDeadlineDay: CalendarDay      // the date that passed
    let bucketName: String
    let quickDays: ExtendQuickDays
    let earliestDay: CalendarDay             // today; the calendar's lower bound, no maximum (EX 3.6)
}

/// Outcome of a date evaluation write, told to the user (EX 3.11). In memory only.
enum DayEvaluationIssue: Hashable, Sendable {
    case tasksNotUpdated
}
```

`TransientBar.Kind` gains `.extendConfirmation(bucketName: String, deadline: Deadline)` for O-6 (section 13, BT 6).

---

## 3. Persistence models

No new record and no new field. `TaskRecord.expiredDayKey: Int?` (BT TSD 3) stores `expiredOn` with the BT day-key rule.

Mapping additions in `SwiftDataTaskManager`:
- `expiredDayKey` with a Someday deadline (`deadlineKindRaw == "someday"`), which no code path writes, maps to `expiredOn = nil` and is logged. A Someday task is never in Expired (AC-2).
- Writing `sprintMembership = nil` also writes `carriedCount = 0` (SP TSD 3). So a task that expires out of a sprint loses its count, as SC TSD 15 point 2 states.

CloudKit compatibility is unchanged (PATTERNS 4).

---

## 4. Services and Managers

No new Service. No new Manager.

Used:
- `TaskManager`: `tasks()`, `taskUpdates()`, `task(_:)`, `update(_:)`, `delete(_:)`, `restore(_:)`, `replaceIfUnchanged(_:)` (SP TSD 4.4).
- `BucketManager`: `buckets()`, `bucketUpdates()`.
- `SprintManager`: `schedule()`, `scheduleUpdates()` (for the offer's current sprint).
- `DayManager`: `today()`, `dayUpdates()`, `appDidBecomeActive()`.
- `TransientBarManager` through the BT TSD helpers.

`DayManager` gains in-memory state for the evaluation issue (section 13, SP 3):

```swift
func setEvaluationIssue(_ issue: DayEvaluationIssue?) async
func evaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?>   // current value, then on change
```

The day area is the natural home: it is state of the date evaluation, needs no persistence, and keeps CoreInteractor free of stored state (PATTERNS 3). `DayManager` still calls no other Manager.

No notification Service exists or is added (AC-8, PATTERNS "Deferred to V2"). No network or permission API is used (AC-17, AC-18).

---

## 5. CoreInteractor

`CoreInteractor.swift` is unchanged (stored managers and `init` only).

### 5.1 Extensions

| File | Conforms to | Responsibilities |
|---|---|---|
| `CoreInteractor+ExpiredList.swift` | `ExpiredListInteractor` | `expiredListUpdates()`: merge task, bucket and day streams; build `ExpiredListSnapshot` through `expiredItems(...)`. `markDone` and `deleteTask` are the BT TSD `+TaskCommands` methods. |
| `CoreInteractor+Extend.swift` | `ExtendInteractor` | `extendUpdates(for:)`, `extend(_:with:)` (5.4). |
| `CoreInteractor+ExpirySupport.swift` (private helpers) | — | `expiredItems(tasks:buckets:today:) -> [ExpiredTaskItem]` (filter with `isInExpired`, drop orphans, order, compute `overdue`). Used by `+ExpiredList`, `+BucketList` (count), `+TaskEditor` (S-12 details). `showExtendConfirmation(bucketName:deadline:)`. |
| `CoreInteractor+DayEvaluation.swift` (SP TSD, extended) | — | Step 4 calls `ExpiryPolicy.expire` exactly as SP TSD 5.4 says; failure reporting added (5.3). |
| `CoreInteractor+AppLaunch.swift` (BT / SP / SC TSD, extended) | `AppLaunchInteractor` | `dayEvaluationIssueUpdates()`, `retryDayEvaluation()`, `dismissDayEvaluationIssue()` (5.3). |

Each file stays under about 200 lines.

### 5.2 Data-change rule (BT TSD 5.2, APP-FLOW O-1)
- `extend` changes data: after a successful write it calls `recordDataChange()`, then shows its bar (APP-FLOW O-1 lists "extending"). With VoiceOver or Switch Control running, this ends held toasts.
- `markDone` and `deleteTask` follow the BT TSD rule unchanged.
- The expiry step of the day evaluation is not a user action and never calls `recordDataChange()` (SP TSD 5.2), so a task expiring at midnight never ends a held toast.
- `dismissDayEvaluationIssue()` is not a data change. `retryDayEvaluation()` runs the evaluation, which is not a user data change either.
- Reading, subscribing, presenting S-11 or S-12, the S-10 pop and switching in place never reach a mutating method, so they never end a toast (AC-47).

### 5.3 Moving tasks to Expired (EX 3.2, 3.3, 3.11; AC-1, AC-7, AC-23, AC-44, AC-45)

The move is step 4 of the SP TSD `evaluateDay()`. For each task, `ExpiryPolicy.expire(task, today:)` runs before `SprintRolloverPolicy.normalize`, so an expired task leaves its sprint and is never carried (SC 3.5). Triggers are the SP TSD ones: launch (`prepareForLaunch`), return to the foreground (`appDidBecomeActive` -> `DayManager`), local midnight and clock or time zone changes (`DayManager` via `TimeChangeService`). Because `expire` tests `deadline.day < today`, any number of passed midnights is handled in one evaluation (AC-45).

Failure handling (EX 3.11 "If a move … cannot be saved, the user is told, the task stays as it was, and the user can retry"):
1. If `taskManager.replaceIfUnchanged` throws and the failed batch contained at least one replacement whose `expiredOn` went from nil to non-nil, call `dayManager.setEvaluationIssue(.tasksNotUpdated)`. The Manager rolled back, so every task stays as it was, and an open edit sheet does not switch (its task did not move).
2. A failure of a batch with only rollover changes stays logged and silent, as SP TSD 5.4 says.
3. A later successful evaluation calls `setEvaluationIssue(nil)`.
4. `retryDayEvaluation()` runs `evaluateDay()`. `dismissDayEvaluationIssue()` sets nil; the next trigger retries on its own.

Edit sheet open at the move (AC-48, AC-49): nothing extra is needed in CoreInteractor. The write emits on `taskUpdates()`, `taskEditorUpdates(for:)` emits a snapshot with `isExpired == true`, and the BT TSD `TaskEditorViewModel` switches in place (8.3).

Known window: the schedule is written before tasks (SP TSD 5.4), so for the duration of one evaluation a screen can show the new day with a just-passed task not yet in Expired. The task write follows within the same orchestration and the streams re-emit. No data is wrong at rest.

### 5.4 Extend (EX 3.6; AC-9, AC-10, AC-25 to AC-27, AC-37, AC-46)

`extend(_ taskID:, with request:)`:
1. `ensureDayEvaluated()` (SP TSD 5.4). Extending decides the sprint offer, so it must see the sprint of the moment of saving. A throw here surfaces as `PersistenceError`.
2. `today = dayManager.today()`. Load the task; missing -> `TaskActionError.taskNotFound`.
3. `ExpiryPolicy.extend(task, request:, today:)`. Errors: `.notExpired` (extended or completed elsewhere, or undone) and `.dateInPast` (AC-10). Both are thrown before any write, so the task is unchanged.
4. Offer: `schedule = sprintManager.schedule()`. `SprintOfferPolicy.decide(previousDeadline: task.deadline, newDeadline: updated.deadline, placement: .none, origin: nil, currentSprint: schedule?.currentSprint, today:, ignoredDays: task.ignoredSprintOfferDays)`. The extended task is in no sprint (expiry cleared it), so placement is `.none`. The old day is before today and the new day is today or later, so the date has always changed. If it offers, insert the day into `updated.ignoredSprintOfferDays` in the same write (BT TSD 6.6), so an ignored offer is never repeated for that task and date (AC-46).
5. `taskManager.update(updated)`: one task, one save (AC-14).
6. `recordDataChange()`.
7. Bar, exactly one:
   - offer -> `showSprintOffer(.sprintOffer(taskID:, deadlineDay:, context: .extend(bucketName:)))` (O-2 Extend form);
   - otherwise -> `showExtendConfirmation(bucketName:, deadline: updated.deadline)` (O-6).
   The bucket name is read from `bucketManager.buckets()` before the write.

Accepting the O-2 Extend form is the BT TSD `acceptSprintOffer`, unchanged: `addToSprint(.thisSprint)` and the day is removed from `ignoredSprintOfferDays`. The task is no longer expired, so `SprintMembershipPolicy.pull` accepts it.

No undo bar is shown for extending (EX 3.6).

`extendUpdates(for taskID:)`: merges task, bucket and day streams. Emits `nil` when the task is gone or not in Expired (which also happens right after a successful extension), otherwise an `ExtendSnapshot` with `quickDays = ExpiryPolicy.quickDays(today:)` and `earliestDay = today`. It re-emits at midnight, so the quick option dates and the calendar limit follow the new today (APP-FLOW S-11).

### 5.5 Expired list (EX 3.1, 3.4, 3.5; AC-1, AC-4 to AC-6, AC-29, AC-31, AC-34, AC-44)

`expiredListUpdates()`:
1. Merge `taskUpdates()`, `bucketUpdates()`, `dayUpdates()` with the SP TSD helper; drop equal consecutive values.
2. `expiredItems(tasks:buckets:today:)`:
   - keep tasks with `ExpiryPolicy.isInExpired`;
   - drop tasks whose bucket does not exist (BT TSD 3 defensive rule);
   - order with `TaskOrderingPolicy.deadlineOrderFirmFirst` (SC TSD 13, BT 1): deadline day ascending, which is most overdue first; Firm before Soft on the same day; then `createdAt`; then `id`. No limit (AC-29);
   - `overdue = ExpiryPolicy.overdueAge(task, today:)`.
3. Emit `ExpiredListSnapshot`. An empty list is emitted too, so S-10 can pop (AC-34).

The same helper gives:
- `BucketListSnapshot.expiredTaskCount = expiredItems(...).count` (AC-16, AC-24, AC-34). A count of 0 hides the S-07 row.
- The S-08 filter: `BucketDetailSnapshot` excludes tasks with `isInExpired` (AC-31).
- `TaskEditorSnapshot.overdue` (section 13, BT 1).

### 5.6 Mark done and delete from Expired (EX 3.7; AC-11, AC-12, AC-28, AC-41, AC-43)

Both are the BT TSD `+TaskCommands` methods, unchanged in behaviour:
- `markDone`: placement `.none` (an expired task has no membership) -> `TaskCompletionPolicy` sets `.done(today)` -> `showUndo(.completedOutsideSprint(before:))` ("Marked done"). No Done entry exists for it (BT AC-36). Undo writes `before` back, which still has `expiredOn`, so the task is back in Expired, not done, unchanged (AC-41).
- `deleteTask`: no confirmation -> `showUndo(.deletedTask(snapshot))`. Undo restores the snapshot with `expiredOn`, back in Expired with its label (AC-12).
- After any undo restore, `evaluateDay()` runs (section 13, BT 4), so a task restored after its deadline passed lands in Expired (APP-FLOW O-1 "Day change").

### 5.7 Expired task details and the switch in place (EX 3.2, 3.6; AC-39, AC-40, AC-48, AC-49)

S-12 is `TaskEditorInteractor` in its expired variant (BT TSD 7, 8.4). This design adds only:
- `taskEditorUpdates(for:)` fills `TaskEditorSnapshot.overdue` from `ExpiryPolicy.overdueAge`.
- `updateTask` calls `ensureDayEvaluated()` first (section 13, BT 5). A save made in the second after midnight then sees the task as expired and applies only title and effort, which is what the switched sheet shows.
- The expired variant of `updateTask` already applies only title and effort (BT TSD 5.3). A deadline or bucket in the draft is ignored (AC-40, AC-49).

---

## 6. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them. Time arrives as `today: CalendarDay`.

### 6.1 `ExpiryPolicy.expire` (contract of SP TSD 6.9)
- `expire(_ task: Task, today: CalendarDay) -> Task`.
- Applies when all hold: `status == .open`; `expiredOn == nil`; `deadline.day` exists (Firm or Soft); `deadline.day < today`.
- Then: `expiredOn = deadline.day`; `sprintMembership = nil` (leaves the active sprint or the Next sprint section, AC-23, SP AC-36). Status stays `.open`: never marked done (AC-23).
- Nothing else changes: title, effort, deadline type and date, bucket, `ignoredSprintOfferDays`, `planningMemory`, `createdAt` (AC-6).
- Otherwise the task is returned unchanged:
  - a Someday task never expires (AC-2);
  - a done task never expires (AC-3);
  - a deadline today or later is not expired (AC-4, AC-36). The deadline passes at the end of its day, because days are whole local `CalendarDay`s.
- It never clears `expiredOn`. A clock or time zone change can make `today <= deadline.day` again, and the task stays (AC-33, SP AC-42).
- Idempotent: an already expired task is returned unchanged (SP TSD 5.4 depends on this).

### 6.2 `ExpiryPolicy.extend`
- `extend(_ task: Task, request: ExtendRequest, today: CalendarDay) -> Result<Task, ExtendError>`.
- `!isInExpired(task)` -> `.notExpired`.
- Resolve the request:
  - `.dated(kind, .plusOneDay)` -> `today.adding(days: 1)`;
  - `.dated(kind, .plusOneWeek)` -> `today.adding(days: 7)`;
  - `.dated(kind, .chosen(d))` -> `d`; `d < today` -> `.dateInPast` (AC-10). Today itself is allowed. There is no maximum;
  - `.someday` -> no date.
  Both quick options count from today, never from the old deadline (AC-37).
- New deadline: `.firm(day)` / `.soft(day)` by `kind` (AC-27), or `.someday` (AC-26).
- Result: `deadline` set; `expiredOn = nil`; `sprintMembership` stays nil, so it does not return to a sprint (EX 3.6). Title, effort, bucket, status, `planningMemory` unchanged (AC-9). `ignoredSprintOfferDays` is changed only by CoreInteractor for the offer (5.4 step 4).
- The extended task is a normal task: if its new deadline passes again undone, `expire` moves it back, with no limit and no extra state (AC-15).

### 6.3 `ExpiryPolicy` queries
- `isInExpired(_ task: Task) -> Bool`: `status == .open && expiredOn != nil`.
- `overdueAge(_ task: Task, today: CalendarDay) -> OverdueAge?`: nil when not in Expired. Otherwise `n = deadline.day.days(to: today)`: `n >= 1` -> `.days(n)`; `n <= 0` -> `.notCounted`. Whole days, never weeks or months (APP-FLOW S-10).
- `quickDays(today: CalendarDay) -> ExtendQuickDays`: `today + 1`, `today + 7`.

### 6.4 Order of the Expired list
CoreInteractor applies `TaskOrderingPolicy.deadlineOrderFirmFirst` (SC TSD 13, BT 1). For expired tasks, deadline day ascending is "most overdue first" (AC-29). The Firm-before-Soft tie-break follows EX UX doc PF-1, which is not yet decided (section 15, point 1). If it is declined, CoreInteractor uses `TaskOrderingPolicy.bucketOrder` instead (same day: creation order). No other change.

### 6.5 Reused, unchanged
`SprintOfferPolicy`, `TaskCompletionPolicy`, `SprintPlacementPolicy`, `TaskDraftPolicy`, `EffortPolicy`, `BucketDeletionPolicy`, `BucketNamePolicy` (reserved "Expired", AC-21), `TransientBarTimingPolicy` (with the new tag, section 13, BT 6) (BT TSD); `SprintRolloverPolicy`, `SprintMembershipPolicy` (SP TSD); `SprintCheckPolicy` (SC TSD); `PlanningSuggestionPolicy` (PL TSD).

---

## 7. Feature interactor protocols (exact signatures)

All `@MainActor`, domain types only. Streams emit the current value on subscription, then on every relevant change, with equal consecutive values dropped.

```swift
// Features/Buckets/ExpiredListInteractor.swift  (S-10)
@MainActor
protocol ExpiredListInteractor {
    func expiredListUpdates() -> AsyncStream<ExpiredListSnapshot>
    func markDone(_ taskID: TaskID) async throws          // BT TSD +TaskCommands; throws PersistenceError, TaskActionError
    func deleteTask(_ taskID: TaskID) async throws        // BT TSD +TaskCommands; throws PersistenceError, TaskActionError
}

// Features/Tasks/ExtendInteractor.swift  (S-11, as a sheet from S-10 and pushed inside S-12)
@MainActor
protocol ExtendInteractor {
    func extendUpdates(for taskID: TaskID) -> AsyncStream<ExtendSnapshot?>
        // nil: the task is gone or no longer in Expired
    func extend(_ taskID: TaskID, with request: ExtendRequest) async throws
        // throws ExtendError, TaskActionError, PersistenceError
}

// Features/App/AppLaunchInteractor.swift  (BT / SP / SC TSD protocol; additions)
@MainActor
protocol AppLaunchInteractor {
    // ... BT, SP and SC TSD members unchanged ...
    func dayEvaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?>
    func retryDayEvaluation() async                       // never throws; a new failure sets the issue again
    func dismissDayEvaluationIssue() async
}
```

`ExpiredListInteractor` has no `addToSprint` (AC-30), no bucket change and no deadline change other than through Extend (AC-40), and no bulk method (AC-14, EX 3.7). `ExtendInteractor` has no "suggest a date" method (AC-25) and no undo (EX 3.6).

S-12 uses `TaskEditorInteractor` (BT TSD), unchanged in shape.

### 7.1 Builders (PATTERNS 7)

```swift
// Features/Buckets/ExpiredListBuilder.swift
ExpiredListBuilder(
    interactor: ExpiredListInteractor,
    extendBuilder: @MainActor (TaskID, ExtendHost) -> AnyView,      // S-11 as a sheet
    detailsBuilder: @MainActor (TaskID) -> AnyView                  // S-12: TaskEditorBuilder with mode .expired(id)
)

// Features/Tasks/ExtendBuilder.swift
struct ExtendHost {
    enum Presentation: Hashable { case sheet, pushed }
    let presentation: Presentation
    let beforeApply: (@MainActor () async throws -> Void)?          // pushed: saves S-12's unsaved title and effort first
    let finish: @MainActor () -> Void                               // sheet: close S-11; pushed: close the whole S-12 sheet
}

ExtendBuilder(interactor: ExtendInteractor, taskID: TaskID, host: ExtendHost)
```

App passes the one `CoreInteractor`. `BucketListView` receives `ExpiredListBuilder` as a closure for the push to S-10 (section 13, BT 9). `TaskEditorView` receives `extendBuilder` as the BT TSD already foresees and passes `beforeApply: { try await viewModel.saveBeforeAction() }` and `finish: { dismiss() }`.

`ExtendViewModel` holds `beforeApply` as an opaque closure. It never sees `TaskEditorInteractor` or `TaskEditorViewModel`. This is the technique the SC TSD uses for `onFlowClosed` (SC TSD 9.2, 14).

---

## 8. ViewModels, state and display models

All `@MainActor @Observable final class`, each holding only its feature protocol. Strings are produced in the ViewModel or a pure mapper. Dates use `DayFormatter` (SP TSD 8). Copy is from APP-FLOW; where APP-FLOW is silent, from the EX UX doc (Draft). Formatting tests pin the locale to en_GB.

### 8.1 Shared mapper `ExpiredRowDisplayMapper` (Features/Buckets, pure)

`ExpiredTaskItem` + `today` -> `ExpiredRowDisplay`. Effort, Firm label and date come from the BT TSD `TaskRowDisplayMapper` with the new `.expired` context (section 13, BT 8), so "Firm" and "2h" read the same as in every other list (BT AC-26).

```swift
struct ExpiredRowDisplay: Identifiable, Hashable {
    let id: TaskID
    let title: String                    // never truncated
    let overdueText: String              // "Due yesterday" | "Due 3 days ago" | "Due 45 days ago"; .notCounted: "Due Mon 7 Jan"
    let metaText: String                 // "2h · Firm · Mon 7 Jan · from Work"
    let accessibilityLabel: String       // "Submit expenses. Due 2 days ago. 2 hours, Firm, deadline Monday 7 January, from Work."
    let markDoneLabel: String            // "Mark done, Submit expenses"
    let extendLabel: String              // "Extend deadline, Submit expenses"
    let deleteLabel: String              // "Delete, Submit expenses"
}
```

- The display model has no colour, tint, style or emphasis field. The View draws `overdueText` and `metaText` with the system secondary label colour, exactly like the meta line of other rows (AC-5, AC-22). The Delete swipe and menu item use a neutral system tint and no destructive role (APP-FLOW S-10, 6.2 item 1).
- Overdue text rules: `.days(1)` -> "Due yesterday"; `.days(n)` -> "Due n days ago"; `.notCounted` -> "Due " + the date (EX UX doc PF-3, pending; section 15, point 2).
- "10h+" reads "10 hours or more" for VoiceOver.

### 8.2 `ExpiredListViewModel` (S-10, Features/Buckets)

- `init(interactor: ExpiredListInteractor)`.
- `title = "Expired"`, `caption = "Tasks whose deadline has passed."`.
- `state: State` = `.loading` | `.rows([ExpiredRowDisplay])` | `.emptied`. `.emptied` is set when a snapshot has no items. The View then pops to S-07 (AC-34, EX 3.9). This works when S-10 is not in front too (EX UX doc 4.3): the ViewModel follows the stream while the screen is in the stack. Popping calls nothing on the interactor, so a toast held by VoiceOver or Switch Control stays (AC-47).
- `presented: ExpiredSheet?` = `.extend(TaskID)` | `.details(TaskID)`.
- `inFlight: Set<TaskID>`: a row's done button and actions are disabled while its call runs, so a double tap acts once.
- `alert: SaveErrorAlert?`: O-5 action variant, "Nothing was changed. Try again.", with a retry closure that repeats the same call (AC-20).
- `announcement: String?`: "Submit expenses, marked done" when the row leaves after done; the toast then announces itself (BT TSD 8.5).
- Intents: `markDone(_:)`, `delete(_:)` (no prompt, AC-11), `extend(_:)` (swipe, context "Extend…", custom action), `openDetails(_:)` (row tap, context "Edit").
- No intent adds to a sprint, moves a bucket or changes a deadline other than `extend` (AC-30, AC-40). There is no selection or edit mode (AC-14).
- Error mapping: `PersistenceError` -> `alert`. `TaskActionError.taskNotFound` -> silent; the stream already removed the row.

### 8.3 S-12 and the switch in place (`TaskEditorViewModel`, BT TSD 8.4)

The BT TSD already defines `mode: .expired(TaskID)` and the switch from `.edit` to `.expired` when `taskEditorUpdates` emits `isExpired == true`, keeping the typed title and effort and resetting deadline and bucket to their saved values (AC-48). This TSD adds (section 13, BT 2 and 3):
- `expiredDetails: ExpiredDetailsDisplay?`, non-nil in `.expired`:

  ```swift
  struct ExpiredDetailsDisplay: Hashable {
      let deadlineText: String           // "Firm · Mon 7 Jan"
      let overdueText: String            // "Due 2 days ago" (rules of 8.1)
      let bucketText: String             // "Work"
      let deadlineAccessibilityLabel: String   // "Deadline, Firm, Monday 7 January, due 2 days ago"
      let bucketAccessibilityLabel: String     // "Bucket, Work"
  }
  ```
  These are static text, with no button trait. The layout choice is EX UX doc DX-1 (pending); both options use this same display model.
- `actions` in `.expired`: exactly `[.extend, .markDone, .delete]`, with `isDeleteDestructive == false` (neutral tint). No "Add to sprint", no "Send back to bucket", no deadline chip, no bucket menu (AC-30, AC-40, AC-49). `isDeadlineEditable` and `isBucketEditable` are false (BT TSD).
- `saveBeforeAction() async throws`: if title or effort differ from the saved values, validate and call `updateTask`; otherwise do nothing. A `TaskValidationError` sets the inline message (BT TSD 8.4) and is rethrown; a `PersistenceError` is rethrown without opening the editor's own alert, so the caller shows it. It is used by "Mark done" and "Delete" (APP-FLOW S-05 item 5) and by the pushed Extend (`ExtendHost.beforeApply`).
- In `.expired`, a snapshot with `isExpired == false` (the task was extended) or `nil` (deleted) closes the sheet (`didClose`), with no O-7.
- `hasUnsavedChanges` in `.expired` compares only title and effort with the saved values, so dropped deadline or bucket edits do not trigger O-7 (EX UX doc 6.3).
- The switch posts no announcement. The View posts a layout change and keeps focus (APP-FLOW S-12).
- If an O-5 alert or O-7 dialog is showing at the switch, it stays. "Try Again" then calls `updateTask`, which applies only title and effort because the stored task is expired (BT TSD 5.3).

### 8.4 `ExtendViewModel` (S-11, Features/Tasks)

- `init(interactor: ExtendInteractor, taskID: TaskID, host: ExtendHost)`.
- `state: State` = `.loading` | `.ready(ExtendDisplay)` | `.finished`. A `nil` snapshot sets `.finished`, and the View calls `host.finish()`. That covers success (the task left Expired) and the task being deleted or completed elsewhere.
- Selection, kept across snapshots and errors:
  - `kind: ExtendKindSelection` = `.firm` | `.soft` | `.someday`, starting at the snapshot's `currentKind` (AC-27);
  - `isCalendarExpanded: Bool`;
  - `chosenDay: CalendarDay?`, starting nil: no day is preselected and the old deadline is not marked (AC-25, D-15 A). Switching to Someday and back keeps both.
- `pendingRequest: ExtendRequest?`: the request of the last attempt, reused by "Try Again" so nothing is re-entered (AC-20).
- `inlineMessage: String?`: "Pick today or a later date." (AC-10).
- `alert: SaveErrorAlert?`.

```swift
struct ExtendDisplay: Hashable {
    let title: String                         // "Extend deadline"
    let kindSegments: [String]                // "Firm", "Soft", "Someday"
    let plusOneDay: QuickOptionDisplay        // "+1 day" / "Thu 10 Jan"; label "Extend by 1 day, to Thursday 10 January"
    let plusOneWeek: QuickOptionDisplay       // "+1 week" / "Wed 16 Jan"
    let chooseDateTitle: String               // "Choose a date"
    let calendarLowerBound: CalendarDay       // snapshot.earliestDay; no upper bound
    let saveTitle: String                     // "Save" | "Save, Fri 18 Jan"
    let isSaveEnabled: Bool                   // chosenDay != nil
    let footerText: String                    // "New dates count from today. Pick today or a later date."
    let somedayButtonTitle: String            // "Save as Someday"; shown instead of the date options when kind == .someday
    let somedayFooterText: String             // "The task goes back to Work with no deadline."
    let showsCancel: Bool                     // true for .sheet; .pushed uses the system Back
}

struct QuickOptionDisplay: Hashable {
    let title: String
    let dateText: String
    let accessibilityLabel: String
}
```

Intents:
- `selectKind(_:)`: changes the selection only. Nothing is saved (EX UX doc 5.2).
- `extendByOneDay()`, `extendByOneWeek()`: `apply(.dated(kind, .plusOneDay / .plusOneWeek))`.
- `toggleCalendar()`, `chooseDay(_:)`.
- `saveChosenDay()`: if `chosenDay < snapshot.earliestDay` (the day changed while the sheet was open), set `inlineMessage` and call nothing (UI-level validation; the interactor enforces the same rule). Otherwise `apply(.dated(kind, .chosen(day)))`.
- `saveAsSomeday()`: `apply(.someday)`.
- `apply(_ request:)`:
  1. `pendingRequest = request`;
  2. if `host.beforeApply` is set, await it. On `TaskValidationError` set `returnToEditor = true` (the View pops back to S-12, where the inline message is showing) and stop. On `PersistenceError` show O-5 text variant "Your changes are still here. Try again." and stop. In both cases the extension is not applied;
  3. `interactor.extend(taskID, with: request)`;
  4. on success, wait for the `nil` snapshot (state `.finished`).
- `retry()`: `apply(pendingRequest)`.
- `cancel()` (sheet only): closes with nothing changed and no question (APP-FLOW 1.3: O-7 is for typed text only).

Error mapping:
- `ExtendError.dateInPast` -> `inlineMessage`, announced; the selection stays (AC-10).
- `PersistenceError` -> O-5 "Couldn't save": "Your date is still selected. Try again." for `.chosen`; "Nothing was changed. Try again." for quick options and Someday (APP-FLOW O-5).
- `ExtendError.notExpired`, `TaskActionError.taskNotFound` -> silent; the `nil` snapshot closes the screen.

On every snapshot the quick option texts and `calendarLowerBound` are recomputed from the new `today` (APP-FLOW S-11 "If the day changes while the sheet is open").

### 8.5 S-07 Expired row (`BucketListViewModel`, BT TSD 8.1)

`ExpiredRowDisplay` (S-07) gains `accessibilityLabel` "Expired, 4 tasks" / "Expired, 1 task" (section 13, BT 10). It stays nil when the count is 0 (AC-16). `BucketListDisplay` keeps the Expired row as its own field, which the View lays out first, before the bucket rows in creation order (AC-38). The row has no swipe, context menu, rename or delete intent (AC-21). The Expired bucket is not a `Bucket` value at all and has no `BucketID`, so no bucket command can target it. Tap pushes S-10 through the `ExpiredListBuilder` closure.

### 8.6 Bars after extending (`TransientBarsViewModel`, BT TSD 8.5)

- `SprintOfferDisplay` for context `.extend(bucketName:)`: message "Back in Work, due Thu 10 Jan, inside this sprint.", button "Add to this sprint" (APP-FLOW O-2).
- New `confirmation: ExtendConfirmationDisplay?` { `id`; `message`: "Back in Work, due Wed 16 Jan." or "Back in Work, no deadline."; `accessibilityAnnouncement`: the same text, normal priority }. No button; a swipe down dismisses it (BT TSD `dismiss`). It is placed above live undo toasts and never replaces one (APP-FLOW O-6).

### 8.7 Evaluation issue (`RootViewModel`, SP TSD 8.1)

`RootViewModel` follows `dayEvaluationIssueUpdates()`. On `.tasksNotUpdated` it sets `alert`: title "Couldn't save", message "Some tasks couldn't be updated for today. Try again." (EX UX doc 8), buttons "Try Again" (`retryDayEvaluation()`) and "OK" (`dismissDayEvaluationIssue()`). The copy is about saving, never about a task having expired (DESIGN rule 5). The alert is presented from the app-level overlay layer that hosts the transient bars, so it shows above any open sheet.

---

## 9. Error handling

### 9.1 Types (Domain/Entities)

```swift
enum ExtendError: Error, Equatable {
    case notExpired             // the task is no longer in Expired
    case dateInPast             // the chosen day is before today (AC-10)
}
```

Reused: `PersistenceError`, `TaskActionError`, `TaskValidationError`, `UndoError` (BT and SP TSDs).

### 9.2 Surfacing (EX 3.11, AC-20)

| What failed | Where | Message (O-5 "Couldn't save") | After |
|---|---|---|---|
| Move to Expired at an evaluation | Root (above sheets) | "Some tasks couldn't be updated for today. Try again." | Tasks unchanged; "Try Again" re-runs the evaluation; later triggers retry too |
| Mark done, delete, undo | S-10, S-12 | "Nothing was changed. Try again." | Task unchanged, still in Expired |
| Quick option, "Save as Someday" | S-11 | "Nothing was changed. Try again." | Sheet open, type kept |
| Chosen date | S-11 | "Your date is still selected. Try again." | Day and type kept; retry reuses `pendingRequest` |
| Title or effort save, or the save before an action | S-12, pushed S-11 | "Your changes are still here. Try again." | Typed text and effort kept |

Every Manager write rolls back on failure (BT TSD 4.2), so "the task stays as it was" holds for each row.

### 9.3 Races
- **Extend and the day evaluation.** `extend` runs `ensureDayEvaluated()` first, then writes with a plain `update` after a fresh read. The evaluation uses `replaceIfUnchanged`, so it can never undo an extension. If the evaluation re-reads an extended task, `expire` finds a deadline of today or later and leaves it.
- **Edit save at midnight.** `updateTask` runs `ensureDayEvaluated()` first, so the task is already expired and only title and effort are saved. The sheet switches in place from the same write.
- **Extend from S-11 while the same task is completed or deleted elsewhere.** `ExpiryPolicy.extend` returns `.notExpired` or the load misses; nothing is written and the `nil` snapshot closes S-11.
- **Undo of a completion or deletion after the task's bucket was deleted.** See section 15, point 3.

---

## 10. Flows not built here
- No notification of any kind, no app icon badge, no tab badge (AC-8; APP-FLOW 1.1). The only signal is the S-07 row badge.
- No permission request and no network use (AC-17, AC-18). The feature uses only SwiftData through Managers and the SP TSD's Foundation time-change wrapper.
- No automatic extension, completion, deletion or date suggestion (AC-13, AC-25).

---

## 11. Testing approach (PATTERNS 10)

- **Policies**, table-driven, `Tests/Domain/Policies/`:
  - `ExpiryPolicyTests`: `expire` over Firm / Soft / Someday × open / done × deadline yesterday / today / tomorrow / 400 days ago × in this sprint / next sprint / no sprint; idempotence; a clock moved back; `extend` over every `ExtendRequest` case, chosen yesterday / today / far future, a task not in Expired; `overdueAge` 1, 2, 45, 0, -3 days; `quickDays` across month, year and leap-day boundaries.
  - Additions to `TaskOrderingPolicyTests` (`deadlineOrderFirmFirst` on expired tasks) and `TransientBarTimingPolicyTests` (the `.extendConfirmation` rows).
- **CoreInteractor**, with `FakeTaskManager`, `FakeBucketManager`, `FakeSprintManager`, `FakeTransientBarManager`, `FakeDayManager` (manual `today`, controllable `dayUpdates`, recorded evaluation issue):
  - `CoreInteractorExpiredListTests`, `CoreInteractorExtendTests`;
  - additions to `CoreInteractorDayEvaluationTests`, `CoreInteractorBucketListTests`, `CoreInteractorBucketDetailTests`, `CoreInteractorTaskEditorTests`, `CoreInteractorTransientBarsTests`, `CoreInteractorTaskCommandsTests`, `CoreInteractorAppLaunchTests`. Failure tests make the fake throw on `replaceIfUnchanged` or `update`.
- **ViewModels**: `ExpiredListViewModelTests` (`FakeExpiredListInteractor`), `ExtendViewModelTests` (`FakeExtendInteractor`, and a recording `beforeApply` closure), `ExpiredRowDisplayMapperTests`, and additions to `TaskEditorViewModelTests`, `BucketListViewModelTests`, `TransientBarsViewModelTests`, `RootViewModelTests`.
- **Managers**: additions to `SwiftDataTaskManagerTests` (expired key mapping, the Someday defensive rule, relaunch on an on-disk temporary store) and `DefaultDayManagerTests` (evaluation issue stream).
- **XCUITest** `ExpiredUITests`, with a fixed clock and an in-memory store seeded with expired tasks via launch arguments (BT TSD 10): the Expired row first with its badge; S-10 order and labels; extend by +1 week and back in the bucket with O-6; extend into the sprint with O-2 and accept; delete and undo; mark done and undo; the last task pops to S-07; relaunch keeps the state. The switch in place needs a moving clock and is covered at ViewModel and interactor level.

---

## 12. Acceptance criteria coverage

| AC | Type(s) that implement it | Test(s) that cover it |
|---|---|---|
| AC-1 | `ExpiryPolicy.expire`; SP `evaluateDay` step 4 | `ExpiryPolicyTests.expire_firmAndSoft_dayBeforeToday_setsExpiredOn`; `CoreInteractorDayEvaluationTests.test_deadlineDayEnded_openTask_inExpired`; `CoreInteractorExpiredListTests.test_snapshot_listsExpiredTask` |
| AC-2 | `ExpiryPolicy.expire` (Someday never); Manager defensive mapping | `ExpiryPolicyTests.someday_neverExpires` (rows up to 1000 days); `SwiftDataTaskManagerTests.test_somedayWithExpiredKey_mapsNotExpired` |
| AC-3 | `ExpiryPolicy.expire` (open only) | `ExpiryPolicyTests.done_neverExpires` (done in sprint, done outside); `CoreInteractorDayEvaluationTests.test_doneTask_deadlinePassed_notInExpired` |
| AC-4 | `ExpiryPolicy.expire` (`day < today`, strict) | `ExpiryPolicyTests.deadlineTodayOrLater_notExpired`; `CoreInteractorExpiredListTests.test_taskDueToday_notListed` |
| AC-5 | `ExpiredRowDisplayMapper.overdueText`; `ExpiredRowDisplay` has no colour field | `ExpiredRowDisplayMapperTests.test_overdueText_yesterday_3DaysAgo_45DaysAgo`; review checklist (no `Color` / tint in Expired display models or rows) |
| AC-6 | `ExpiryPolicy.expire` keeps fields; mapper meta line; `ExpiredDetailsDisplay` | `ExpiryPolicyTests.expire_keepsTitleEffortKindDateBucket`; `ExpiredRowDisplayMapperTests.test_meta_effortTypeDateFromBucket`; `TaskEditorViewModelTests.test_expiredMode_detailsShowSavedDeadlineAndBucket` |
| AC-7 | SP `prepareForLaunch` / `appDidBecomeActive` -> `evaluateDay` -> `expire` | `CoreInteractorAppLaunchTests.test_launchAfterDeadline_taskInExpired`; `.test_becameActiveNextDay_taskInExpired` |
| AC-8 | No notification API in the target; expiry shows no bar | Review checklist (no `UserNotifications` import, no usage keys); `CoreInteractorDayEvaluationTests.test_expiry_showsNoTransientBar` |
| AC-9 | `ExpiryPolicy.extend`; `+Extend.extend` | `ExpiryPolicyTests.extend_clearsExpired_setsDeadline_keepsTitleEffortBucket_noMembership`; `CoreInteractorExtendTests.test_extend_inBucketDetail_notInExpired_notInSprint`; UI `ExpiredUITests.test_extendOneWeek_backInBucket` |
| AC-10 | `ExpiryPolicy.extend` (`.dateInPast`); `ExtendViewModel` lower bound and `inlineMessage` | `ExpiryPolicyTests.extend_chosenYesterday_dateInPast`; `CoreInteractorExtendTests.test_extendPastDate_throws_noWrite`; `ExtendViewModelTests.test_dayBecamePast_save_showsPickTodayOrLater_noCall` |
| AC-11 | BT `deleteTask`; `ExpiredListViewModel.delete` (no prompt) | `ExpiredListViewModelTests.test_delete_noPrompt_callsInteractor`; `CoreInteractorTaskCommandsTests.test_deleteExpiredTask_removed_showsUndo` |
| AC-12 | BT `undo` of `.deletedTask` (snapshot keeps `expiredOn`); BT timing | `CoreInteractorTransientBarsTests.test_undoDeletedExpiredTask_backInExpiredUnchanged` |
| AC-13 | Only `evaluateDay` writes without a user action; `expire` changes only `expiredOn` and membership | `CoreInteractorDayEvaluationTests.test_daysPass_expiredTasksNeverExtendedDeletedOrCompleted`; `ExpiryPolicyTests.expire_idempotent_alreadyExpiredUnchanged` |
| AC-14 | Each Expired action writes one task | `CoreInteractorExtendTests.test_extend_writesOnlyThatTask`; `CoreInteractorExpiredListTests.test_markDoneAndDelete_writeOnlyThatTask` |
| AC-15 | `ExpiryPolicy.expire` after `extend` (no extra state) | `ExpiryPolicyTests.extendedThenPassed_expiresAgain`; `CoreInteractorDayEvaluationTests.test_extendedTask_passesAgain_backInExpired_noBar` |
| AC-16 | `BucketListSnapshot.expiredTaskCount` from `expiredItems`; row nil at 0 | `CoreInteractorBucketListTests.test_noExpired_countZero`; `BucketListViewModelTests.test_countZero_noExpiredRow` |
| AC-17 | No network dependency anywhere in the feature | Review checklist (no `URLSession` / `Network` import); UI `ExpiredUITests` run with no network client |
| AC-18 | No permission API; no usage-description keys | Review checklist; UI `ExpiredUITests` assert no system alert |
| AC-19 | `SwiftDataTaskManager` (`expiredDayKey`, deadline, deletion) | `SwiftDataTaskManagerTests.test_expiredExtendedDeleted_surviveContainerRecreation`; UI `ExpiredUITests.test_relaunch_keepsExpiredState` |
| AC-20 | `ExtendViewModel.pendingRequest` and alert variants; `ExpiredListViewModel.alert`; Manager rollback | `ExtendViewModelTests.test_chosenDateFails_dateVariant_dayKept_retrySameRequest`; `.test_quickOptionFails_actionVariant_nothingChanged`; `ExpiredListViewModelTests.test_deleteFails_alert_rowStays_retry`; `SwiftDataTaskManagerTests.test_failedSave_rollsBack` (BT) |
| AC-21 | Expired is not a `Bucket`; S-07 row has no actions; `BucketNamePolicy` reserved name | `BucketListViewModelTests.test_expiredRow_hasNoRenameOrDeleteIntent`; `BucketNamePolicyTests` rows "Expired" (BT) |
| AC-22 | As AC-5; accessibility label carries the text | `ExpiredRowDisplayMapperTests.test_accessibilityLabel_includesOverdueText`; review checklist (Expired Views use system secondary label, neutral Delete tint) |
| AC-23 | `ExpiryPolicy.expire` clears membership, keeps `.open`; `SprintCheckPolicy` | `ExpiryPolicyTests.expire_inSprint_clearsMembership_statusOpen`; `CoreInteractorDayEvaluationTests.test_deadlinePassed_inSprint_expiredAndMembershipCleared` (SP); `SprintCheckPolicyTests.expiredTask_notListed` (SC) |
| AC-24 | `expiredTaskCount`; S-07 `ExpiredRowDisplay.countBadge` | `CoreInteractorBucketListTests.test_expiredCount_openExpiredWithExistingBucket`; `BucketListViewModelTests.test_expiredRow_badgeAndLabel`; UI `ExpiredUITests.test_expiredRowFirst_withBadge` |
| AC-25 | `ExtendDisplay` (+1 day, +1 week, calendar); `chosenDay` starts nil; `ExtendSnapshot` has no suggested date | `ExtendViewModelTests.test_initial_threeOptions_noDaySelected_saveDisabled` |
| AC-26 | `ExtendRequest.someday`; O-6 "no deadline" | `ExpiryPolicyTests.extend_someday_noDate_leavesExpired`; `CoreInteractorExtendTests.test_extendSomeday_backInBucket_confirmationNoDeadline` |
| AC-27 | `ExtendRequest.dated(kind, _)` | `ExpiryPolicyTests.extend_firmToSoft_andSoftToFirm_savedWithNewDate`; `ExtendViewModelTests.test_kindStartsAtCurrent_changeAppliedWithDate` |
| AC-28 | BT `TaskCompletionPolicy` (`.none`), `.completedOutsideSprint`; BT `UndoError` | `CoreInteractorExpiredListTests.test_markDone_leavesList_undoToast_noDoneEntry`; `CoreInteractorTransientBarsTests.test_undoAfterExpiry_throwsNoLongerAvailable` (BT) |
| AC-29 | `TaskOrderingPolicy.deadlineOrderFirmFirst` in `expiredItems`; no limit | `CoreInteractorExpiredListTests.test_order_mostOverdueFirst_200Tasks_allListed`; `TaskOrderingPolicyTests.deadlineOrderFirmFirst_expiredTasks` |
| AC-30 | No `addToSprint` in `ExpiredListInteractor`; `.expired` mapper context; S-12 actions; SP `pull` rejects | `ExpiredListViewModelTests.test_rowIntents_noAddToSprint`; `TaskEditorViewModelTests.test_expiredActions_extendMarkDoneDeleteOnly`; `SprintMembershipPolicyTests.expired_rejected` (SP) |
| AC-31 | S-08 filter with `isInExpired` | `CoreInteractorBucketDetailTests.test_expiredTask_notListedInOriginalBucket` |
| AC-32 | BT `BucketDeletionPolicy` (expired count), bucket deletion | `BucketDeletionPolicyTests` (BT, expired rows); `CoreInteractorBucketDeletionTests.test_deleteBucket_removesOpenSprintAndExpiredTasks_showsUndo` (BT) |
| AC-33 | `expire` never clears; `OverdueAge.notCounted` | `ExpiryPolicyTests.clockBack_expiredStays_overdueNotCounted`; `CoreInteractorDayEvaluationTests.test_clockSetBack_expiredTasksStay` (SP); `ExpiredRowDisplayMapperTests.test_notCounted_showsDueDate` |
| AC-34 | `ExpiredListViewModel` `.emptied`; count 0 hides the S-07 row | `ExpiredListViewModelTests.test_lastTaskHandled_emptied`; `CoreInteractorBucketListTests.test_lastExpiredHandled_countZero`; UI `ExpiredUITests.test_lastTask_popsToMyBuckets_rowGone` |
| AC-35 | BT `TaskDraftPolicy` (`.deadlineDateInPast`), editor calendar bound | `TaskDraftPolicyTests` yesterday rejected (BT); `TaskEditorViewModelTests.test_calendarLowerBound_isToday` (BT) |
| AC-36 | `expire` at the day boundary; `.days(1)` -> "Due yesterday" | `ExpiryPolicyTests.dueToday_notExpiredToday_expiredNextDay_overdueOne`; `ExpiredRowDisplayMapperTests.test_oneDay_dueYesterday` |
| AC-37 | `ExpiryPolicy.quickDays`, `extend` resolution | `ExpiryPolicyTests.quickDays_wed9Jan_thu10Jan_wed16Jan`; `.extend_plusOneWeek_dueMon7Jan_isWed16Jan` |
| AC-38 | `BucketListDisplay.expiredRow` laid out first; buckets in creation order | `BucketListViewModelTests.test_expiredRowSeparate_bucketsInCreationOrder`; UI `ExpiredUITests.test_expiredRowFirst_withBadge` |
| AC-39 | BT `updateTask` expired variant; `TaskEditorViewModel` validation and effort options | `CoreInteractorTaskEditorTests.test_updateExpiredTask_appliesOnlyTitleAndEffort` (BT); `TaskEditorViewModelTests.test_expiredMode_emptyTitleRejected_effortOptions1to10_staysExpired` |
| AC-40 | No move or deadline intent in S-10; `isDeadlineEditable` / `isBucketEditable` false; draft deadline and bucket ignored | `ExpiredListViewModelTests.test_rowIntents_noMoveOrDeadline`; `TaskEditorViewModelTests.test_expiredMode_deadlineAndBucketNotEditable`; `CoreInteractorTaskEditorTests.test_updateExpiredTask_ignoresDraftDeadlineAndBucket` |
| AC-41 | BT `undo` of `.completedOutsideSprint` (`before` keeps `expiredOn`) | `CoreInteractorTransientBarsTests.test_undoMarkDoneExpired_backInExpiredNotDone` |
| AC-42 | BT `undo` of `.deletedBucket` (tasks keep `expiredOn`) | `CoreInteractorTransientBarsTests.test_undoDeletedBucket_expiredTasksBackInExpired` |
| AC-43 | BT `TransientBarTimingPolicy`, `DefaultTransientBarManager` | `TransientBarTimingPolicyTests` (BT); `CoreInteractorExpiredListTests.test_withAT_deleteAndMarkDoneToasts_noTimeout`; `DefaultTransientBarManagerTests.test_undoBar_removedAfter6s_withFakeClock` (BT) |
| AC-44 | SP `DefaultDayManager` midnight; Expired, bucket list and My Sprint streams listen to `dayUpdates` | `DefaultDayManagerTests.test_emitsAtLocalMidnight_withFakeClock` (SP); `CoreInteractorExpiredListTests.test_midnight_newExpiredAppears_labelsAdvance`; `CoreInteractorBucketListTests.test_midnight_expiredCountUpdates`; `CoreInteractorMySprintTests.test_dayChange_newSnapshot_positionRolloverExpiry` (SP) |
| AC-45 | `appDidBecomeActive`; `expire` handles any number of passed days | `CoreInteractorDayEvaluationTests.test_backgroundAcrossThreeMidnights_allPassedTasksExpired`; `DefaultDayManagerTests.test_becameActiveAfterMidnight_emits` (SP) |
| AC-46 | `+Extend` step 4 with BT `SprintOfferPolicy` and offer memory; `.extend(bucketName:)` copy | `CoreInteractorExtendTests.test_extendIntoSprint_showsOfferExtendForm_recordsDay`; `.test_extendToIgnoredDay_noOffer_confirmationInstead`; `.test_extendAfterSprintEnd_confirmation`; `TransientBarsViewModelTests.test_extendOffer_backInWorkCopy` |
| AC-47 | BT data-change rule; the S-10 pop and sheet changes call no mutating method | `CoreInteractorDataChangeTests.test_withAT_readsAndSubscriptions_doNotEndToasts` (BT); `ExpiredListViewModelTests.test_emptied_callsNothing`; `CoreInteractorExtendTests.test_withAT_extend_endsToasts` |
| AC-48 | `expire` write -> `taskEditorUpdates` `isExpired`; BT `TaskEditorViewModel` switch | `CoreInteractorTaskEditorTests.test_editorSnapshot_becomesExpiredAtMidnight`; `TaskEditorViewModelTests.test_taskExpiresWhileEditing_switchesInPlace_keepsTitleAndEffort` (BT) |
| AC-49 | `.expired` actions and read-only details; pushed Extend with `beforeApply` | `TaskEditorViewModelTests.test_afterSwitch_deadlineReadOnly_extendIsOnlyDeadlineAction`; `ExtendViewModelTests.test_pushed_beforeApplyThenExtend`; `.test_pushed_validationError_returnsToEditor_noExtend` |

---

## 13. Changes to other TSDs

Not edited here; the owner of each TSD applies or rejects them. All are additive unless marked.

### Buckets and Tasks TSD (`docs/tsd/buckets-and-tasks.md`)
1. **`TaskEditorSnapshot.overdue: OverdueAge?`**, non-nil exactly when `isExpired`.
2. **`TaskEditorViewModel`**: `expiredDetails: ExpiredDetailsDisplay?`; `EditorAction.extend`; in `.expired` the actions are exactly `[.extend, .markDone, .delete]` with a neutral, non-destructive Delete (`isDeleteDestructive`); in `.expired`, `hasUnsavedChanges` compares only title and effort; a snapshot with `isExpired == false` closes the sheet (section 8.3).
3. **`TaskEditorViewModel.saveBeforeAction() async throws`**, used by its own "Mark done" and "Delete" and passed by `TaskEditorView` as `ExtendHost.beforeApply`. `TaskEditorBuilder` gains `extendBuilder: @MainActor (TaskID, ExtendHost) -> AnyView`.
4. **Every undo restore runs `evaluateDay()` afterwards**, not only the bucket deletion undo (BT TSD 5.3). This makes APP-FLOW O-1 "Day change" hold for `.deletedTask` and `.completedOutsideSprint` too.
5. **`updateTask` calls `ensureDayEvaluated()` first** (section 5.7, 9.3).
6. **O-6 bar**: `TransientBar.Kind.extendConfirmation(bucketName: String, deadline: Deadline)`; `TransientBarKindTag.extendConfirmation` with the same rows as `.sprintOffer` in `TransientBarTimingPolicy` (6 s and ends on a data change; with AT, no timeout and ends on a data change). `TransientBarsViewModel.confirmation: ExtendConfirmationDisplay?` (section 8.6).
7. **`SprintOfferDisplay`** copy for context `.extend(bucketName:)`: "Back in Work, due Thu 10 Jan, inside this sprint." (APP-FLOW O-2).
8. **`TaskRowContext.expired`** for `TaskRowDisplayMapper`: no badge, no carried text, `canMarkDone` true, `canAddToSprint` false. Used by `ExpiredRowDisplayMapper`.
9. **`BucketListBuilder`** gains `expiredListBuilder: @MainActor () -> AnyView` for the push to S-10.
10. **S-07 `ExpiredRowDisplay`** gains `accessibilityLabel` ("Expired, 4 tasks"). `BucketListSnapshot.expiredTaskCount` and the S-08 "not expired" filter use `ExpiryPolicy.isInExpired` through `expiredItems(...)` (section 5.5).
11. **`SwiftDataTaskManager` mapping**: `expiredDayKey` with a Someday deadline maps to nil and is logged (section 3).
12. **Pending a product owner decision (section 15, point 3)**: when a bucket is deleted, live undo bars whose payload is a task of that bucket (`.deletedTask`, `.completedOutsideSprint`) are dismissed, and `undo` throws `UndoError.noLongerAvailable` if a restored task's bucket no longer exists.

### Sprints TSD (`docs/tsd/sprints.md`)
1. **SP TSD 6.9 is met** exactly: `ExpiryPolicy.expire(_:today:) -> Task`. It sets `expiredOn` to the deadline day and clears `sprintMembership`, and it never clears `expiredOn`.
2. **5.4 and 9.2 "Day evaluation failures … Never shown"**, amended: when the failed task write contained an expiry, `dayManager.setEvaluationIssue(.tasksNotUpdated)` and the user is told (EX 3.11). A failure with only rollover changes stays silent. A successful evaluation clears the issue.
3. **`DayManager`** gains `setEvaluationIssue(_:)` and `evaluationIssueUpdates()` (section 4).
4. **`AppLaunchInteractor`** gains `dayEvaluationIssueUpdates()`, `retryDayEvaluation()`, `dismissDayEvaluationIssue()`. `RootViewModel` gains the `alert` of section 8.7.
5. **`ensureDayEvaluated()` callers** add `extend` and `updateTask`.

### Sprint Check TSD (`docs/tsd/sprint-check.md`)
No change. `TaskOrderingPolicy.deadlineOrderFirmFirst` (its BT 1) is reused for S-10. Its open point 2 (count lost on expiry) is consistent with this design.

### Sprint Planning TSD (`docs/tsd/sprint-planning.md`)
No change. `expire` and `extend` leave `planningMemory` untouched.

---

## 14. Fit with PATTERNS.md

- **Layers**: View -> ViewModel -> feature protocol -> CoreInteractor -> Managers -> Services. `ExpiredListViewModel` knows only `ExpiredListInteractor`, `ExtendViewModel` only `ExtendInteractor`, and S-12 stays the BT TSD's `TaskEditorViewModel` with `TaskEditorInteractor` (PATTERNS 1). Other screens come in as builder closures from App. `ExtendHost.beforeApply` is an opaque closure, the same technique as the SC TSD's `onFlowClosed`; no ViewModel depends on another protocol (PATTERNS 7, 11).
- **CoreInteractor.swift** is unchanged. Conformances are in `+ExpiredList` and `+Extend`, and shared logic is in the private helper `+ExpirySupport`, each under about 200 lines (PATTERNS 3).
- **Model kinds**: `OverdueAge`, `ExtendRequest`, `ExtendSnapshot`, `ExpiredListSnapshot` and `DayEvaluationIssue` are domain values. Display models live in the ViewModel layer. No persistence change; no `@Query` (PATTERNS 4).
- **Policies**: `ExpiryPolicy` (named in PATTERNS 5) is pure, takes `today` as a parameter, and is called only by CoreInteractor. The Expired count and the "Add to this sprint?" offer after extending are produced by Policies and surfaced through CoreInteractor, so V2 notifications can reuse them (PATTERNS 5).
- **Managers**: no Manager calls another. The evaluation issue is in-memory state of `DayManager`. Every Expired write is one `TaskManager` call (PATTERNS 2).
- **Folders**: S-10 in `Features/Buckets/` (it is part of My Buckets); S-11 in `Features/Tasks/` (PATTERNS 6). No new folder.
- **Dependencies, sync, notifications**: none added (PATTERNS 11, Deferred to V2).

Therefore no ADR.

---

## 15. Open points and interpretations (no FSD text changed)

1. **Same-day order in S-10** (EX UX doc PF-1, pending). Built as Firm before Soft, then creation date, then id. If declined, only the ordering call changes (6.4).
2. **Overdue label after a clock moved back** (EX UX doc PF-3, pending). Built as "Due Mon 7 Jan" for `OverdueAge.notCounted`. If declined, only `ExpiredRowDisplayMapper` changes.
3. **Undo after the task's bucket was deleted** (EX UX doc PF-2, pending; touches the BT FSD). With no assistive technology, a "Marked done" or "Deleted" toast of an expired task can outlive a deletion of its bucket. Restoring it would create a task with no bucket, which no screen lists, against EX 3.6 ("The original bucket always exists"). Proposed in section 13, BT 12: the bucket deletion ends those toasts, and undo refuses a task with no bucket. Until decided, the guard alone prevents an invisible restore.
4. **Telling the user about a failed move** (EX 3.11). This is the only save-failure alert the user did not start. It is shown once per failed evaluation, only when an expiry was in the failed write, with saving-only copy (EX UX doc 8, Draft). It changes the SP TSD's "never shown" rule for that case only (section 13, SP 2).
5. **`expiredOn` value** is the deadline day, not the day the evaluation ran. This keeps the value independent of when the app was opened and matches "The date it expired is the deadline date shown" (EX 3.2).
6. **Unsaved S-12 edits and Extend.** They are saved when the extension is applied, not when "Extend…" is pushed, so Back from S-11 followed by Cancel still discards them (EX UX doc 5.2). If the first save fails, the extension is not applied.
7. **Skip memory survives an expiry and an extension.** A task skipped in planning for a sprint, then expired and extended into that same sprint, stays unsuggested for that sprint. That is "the normal rules" of EX 3.6 (PL 3.3). It can still be added through the picker or O-2.
8. **Brief mismatch during one evaluation** (section 5.3, "Known window"). It is accepted; no extra gating is added.
