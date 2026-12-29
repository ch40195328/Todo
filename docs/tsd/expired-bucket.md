Status: Draft

# TSD: Expired Bucket

Sources: `docs/fsd/expired-bucket.md` (Approved, "EX", AC-1 to AC-52), `docs/arch/PATTERNS.md` (law), `docs/DECISIONS.md` (2026-12-28, in particular "UX specs: choices DP, DS, PL-D, SC-D, DX", "FSD changes from the UX specs and TSDs", "Technical points accepted"), `docs/tsd/buckets-and-tasks.md` ("BT TSD"), `docs/tsd/sprints.md` ("SP TSD"), `docs/tsd/sprint-planning.md` ("PL TSD"), `docs/tsd/sprint-check.md` ("SC TSD"), all Draft and already updated with this TSD's earlier requests (BT TSD 12, SP TSD 12.1). `docs/design/ux/APP-FLOW.md` (Approved; S-07, S-10, S-11, S-12, O-1, O-2, O-5, O-6, O-7). For copy and layout: `docs/design/ux/expired-bucket.md` (Draft, "EX UX doc").

How V1 feature 5 is built: `ExpiryPolicy`, the move into Expired at the day evaluation, S-10 Expired and the S-07 count, S-11 Extend (sheet and pushed), mark done and delete from Expired, the S-12 expired variant of the Task editor, and the bars after extending (O-2 Extend form, O-6). AC IDs without a prefix are EX ACs. Mechanisms owned by other TSDs are referenced by section, not restated. No ADR was needed (section 14).

---

## 1. Scope

In scope: `ExpiryPolicy`; the expiry step of the day evaluation and the user-visible effect of its failure (AC-52); what "in Expired" means for every snapshot; S-10, S-11, S-12 additions; O-6; Expired rows of S-07.

Owned elsewhere and only called here:
- BT TSD: `Task.expiredOn` storage (3), `TaskEditorInteractor` / `TaskEditorViewModel` (7, 8.4), `markDone`, `deleteTask`, `deleteBucket` (5.3), undo and restores (5.4), ending toasts on bucket deletion (5.5, `UndoInvalidationPolicy` 6.11, `UndoGuardPolicy` 6.12), the lazy store open and launch failure (4.1, 5.6), `TaskDraftPolicy.validateTitle` (6.2), `SprintOfferPolicy` (6.6), `TransientBarTimingPolicy` (6.10), `TaskOrderingPolicy.deadlineOrderFirmFirst` (6.5), `TaskRowDisplayMapper` `.expired` context (8.0), S-07 `ExpiredRowDisplay` (8.1).
- SP TSD: `evaluateDay()`, `runDayEvaluation()`, `ensureDayEvaluated()` (5.4), launch and foreground (5.3), `DayManager` incl. the evaluation issue (4.2), `RootViewModel.launchAlert` / `issueAlert` (8.1), `DayFormatter`, `EffortTotal` / `EffortTextFormatter` (8), `SprintMembershipPolicy` (rejects expired tasks), the stream-merge helper.
- SC TSD: carried count rules (7.5), `SprintCheckPolicy` (excludes expired tasks).
- PL TSD: `PlanningSuggestionPolicy` (excludes expired tasks).

---

## 2. Domain entities (Domain/Entities, Foundation only)

All `Sendable`, `Hashable`. Reused unchanged from the BT and SP TSDs: `TaskID`, `BucketID`, `CalendarDay` (`adding(days:)`, `days(to:)`), `Effort`, `Deadline`, `TaskStatus`, `SprintMembership`, `Task`, `Bucket`, `SprintSchedule`, `TransientBar` (incl. `.extendConfirmation(bucketName:deadline:)`), `SprintOfferContext.extend(bucketName:)`.

**Meaning of `Task.expiredOn`.** `status == .open && expiredOn != nil` is "in Expired", the only definition (`ExpiryPolicy.isInExpired`, 6.3). Its value is the deadline day that passed (EX 3.2), so it does not depend on when the evaluation ran. Set only by `ExpiryPolicy.expire`, cleared only by `ExpiryPolicy.extend`. Mark done keeps it, so the undo snapshot restores the task into Expired (AC-41).

```swift
/// How long ago an expired task was due (EX 3.4).
enum OverdueAge: Hashable, Sendable {
    case days(Int)          // whole days since the deadline day, >= 1
    case notCounted         // day count <= 0: only after a clock or time zone set back (AC-33, AC-51)
}

struct ExpiredTaskItem: Hashable, Sendable {
    let task: Task
    let bucketName: String  // the original bucket (EX 3.2)
    let overdue: OverdueAge
}

struct ExpiredListSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let items: [ExpiredTaskItem]   // ordered (6.4); empty: S-10 pops (AC-34)
}

struct ExtendQuickDays: Hashable, Sendable {
    let plusOneDay: CalendarDay    // today + 1 (AC-37)
    let plusOneWeek: CalendarDay   // today + 7
}

enum DatedDeadlineKind: Hashable, Sendable { case firm, soft }
enum ExtendDate: Hashable, Sendable { case plusOneDay, plusOneWeek, chosen(CalendarDay) }

/// What the user asked for in S-11. Someday with a date cannot be expressed.
enum ExtendRequest: Hashable, Sendable {
    case dated(DatedDeadlineKind, ExtendDate)
    case someday                   // "Save as Someday" (AC-26)
}

/// What S-11 shows. Deliberately no suggested date (AC-25).
struct ExtendSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let taskID: TaskID
    let title: String                    // DX-2 task line
    let currentKind: DatedDeadlineKind   // starting segment (AC-27)
    let expiredDeadlineDay: CalendarDay  // "was due Mon 7 Jan" (DX-2)
    let bucketName: String
    let quickDays: ExtendQuickDays
    let earliestDay: CalendarDay         // today; no maximum (EX 3.6)
}

/// In memory only, held by DayManager (SP TSD 4.2).
enum DayEvaluationIssue: Hashable, Sendable { case tasksNotUpdated }
```

---

## 3. Persistence models

No new record or field. `TaskRecord.expiredDayKey` stores `expiredOn` (BT TSD 3), including its defensive rule (a Someday task with a key maps to `expiredOn = nil`, logged; AC-2). A task that expires out of a sprint has its carried count reset to 0, because a nil membership writes `carriedCount = 0` (SP TSD 3); this is the decided rule of SC TSD 7.5, row "Expires while in a sprint" (SC AC-50). CloudKit compatibility unchanged (PATTERNS 4).

---

## 4. Services and Managers

No new Service or Manager. Used: `TaskManager` (`tasks`, `taskUpdates`, `task`, `update`, `replaceIfUnchanged`), `BucketManager` (`buckets`, `bucketUpdates`), `SprintManager` (`schedule`), `DayManager` (`today`, `dayUpdates`, `setEvaluationIssue`, `evaluationIssueUpdates`; SP TSD 4.2), `TransientBarManager` through the BT TSD helpers. `PersistenceService` opens the store lazily (BT TSD 4.1); no Expired code touches it. No notification, network or permission API (AC-8, AC-17, AC-18).

---

## 5. CoreInteractor

`CoreInteractor.swift` is unchanged.

### 5.1 Extensions

| File | Conforms to | Responsibilities |
|---|---|---|
| `CoreInteractor+ExpiredList.swift` | `ExpiredListInteractor` | `expiredListUpdates()` (5.5). `markDone` / `deleteTask` are the BT `+TaskCommands` methods. |
| `CoreInteractor+Extend.swift` | `ExtendInteractor` | `extendUpdates(for:)`, `extend(_:with:)` (5.4). |
| `CoreInteractor+ExpirySupport.swift` (private) | — | `expiredItems(tasks:buckets:today:) -> [ExpiredTaskItem]` (used by `+ExpiredList`, BT `+BucketList` count, BT `+BucketDetail` filter, BT `+TaskEditor` `overdue`); `showExtendConfirmation(bucketName:deadline:)` (window via BT `+DataChange`). |
| `+DayEvaluation.swift`, `+AppLaunch.swift` (SP) | — / `AppLaunchInteractor` | Expiry step, issue set/clear, `dayEvaluationIssueUpdates`, `retryDayEvaluation`, `dismissDayEvaluationIssue`: built as SP TSD 5.4 and 7 say. Nothing added here. |

Each file stays under about 200 lines.

### 5.2 Data-change rule (BT TSD 5.2)
`extend` is a data change: `recordDataChange()` after its write, then its bar. `markDone`, `deleteTask`, `deleteBucket` and undo follow BT 5.2. Not data changes: the day evaluation, `retryDayEvaluation`, `dismissDayEvaluationIssue` (SP TSD 5.2), reads, subscriptions, presenting S-11 or S-12, the S-10 pop and the switch in place (AC-47).

### 5.3 Moving tasks to Expired (EX 3.2, 3.3, 3.11; AC-1, AC-7, AC-23, AC-44, AC-45, AC-52)
- The move is SP TSD 5.4 step 3: `ExpiryPolicy.expire` runs before `SprintRolloverPolicy.normalize`, so an expired task leaves its sprint, is never carried, and its count becomes 0 (section 3). Triggers are SP TSD 5.3 (launch, foreground, midnight, clock and time zone changes). `expire` tests `deadline.day < today`, so any number of passed midnights is handled in one run (AC-45).
- **Failure (AC-52), as decided in SP TSD 5.4 and its 12.3 item 2:**
  - A failure inside `evaluateDay()` (launch, foreground, midnight, retry, after an undo restore) whose failed work included an expiry sets `.tasksNotUpdated`; the root shows the alert of 8.6. Rollover-only failures stay silent. A later success clears it.
  - A failure inside a user action's `ensureDayEvaluated()` (extend, update, mark done, ...) is thrown as `PersistenceError` and shown only as that action's O-5 (9.2). The issue is not set, so one failure never shows two alerts.
  - The Manager rolls back, so every task stays as it was and an open edit sheet does not switch (AC-52 "not lost").
- **Store not opened at launch:** `prepareForLaunch()` throws `loadFailed` before any evaluation (BT TSD 5.6, SP TSD 5.3); the route is `.loadFailed` and only "Can't open your tasks" with "Try Again" shows. No task moves and no Expired screen exists until the store opens; the first successful evaluation then moves every passed task at once (AC-7).
- **Edit sheet open at the move (AC-48, AC-49):** the write emits on `taskUpdates()`, `taskEditorUpdates(for:)` emits `isExpired == true`, and BT `TaskEditorViewModel` switches in place (BT TSD 8.4). Nothing extra here.
- Known window: the schedule is written before tasks (SP TSD 5.4), so for one evaluation a screen can show the new day before the task moves. Accepted (15, point 4).

### 5.4 Extend (EX 3.6; AC-9, AC-10, AC-25 to AC-27, AC-37, AC-46)
`extend(_ taskID:, with request:)`:
1. `ensureDayEvaluated()` (SP TSD 5.4); a throw surfaces as `PersistenceError` (5.3).
2. `today = dayManager.today()`; load the task (missing: `TaskActionError.taskNotFound`); read the bucket name.
3. `ExpiryPolicy.extend(task, request:, today:)`; `.notExpired` or `.dateInPast` are thrown before any write (AC-10).
4. `SprintOfferPolicy.decide(previousDeadline: task.deadline, newDeadline: updated.deadline, placement: .none, origin: nil, currentSprint: schedule?.currentSprint, today:, ignoredDays: task.ignoredSprintOfferDays)` (BT TSD 6.6). On `.offer(day)`, insert `day` into `updated.ignoredSprintOfferDays` in the same write (AC-46).
5. `taskManager.update(updated)`: one task, one save (AC-14). Then `recordDataChange()`.
6. Exactly one bar: offer -> `showSprintOffer(.sprintOffer(taskID:, deadlineDay:, context: .extend(bucketName:)))` (O-2); otherwise `showExtendConfirmation(bucketName:, deadline: updated.deadline)` (O-6). No undo (EX 3.6).

Accepting O-2 is BT `acceptSprintOffer`, unchanged. `extendUpdates(for:)` merges task, bucket and day streams; emits `nil` when the task is gone or not in Expired (also right after success), otherwise `ExtendSnapshot` with `quickDays = ExpiryPolicy.quickDays(today:)` and `earliestDay = today`, re-emitted at midnight.

### 5.5 Expired list and counts (EX 3.1, 3.4, 3.5; AC-4 to AC-6, AC-16, AC-24, AC-29, AC-31, AC-34, AC-44)
`expiredListUpdates()`: merge `taskUpdates()`, `bucketUpdates()`, `dayUpdates()` (SP helper), then `expiredItems(...)`:
- keep `ExpiryPolicy.isInExpired`; drop tasks whose bucket is missing (BT TSD 3);
- order with `TaskOrderingPolicy.deadlineOrderFirmFirst` (6.4); no limit (AC-29);
- `overdue = ExpiryPolicy.overdueAge(task, today:)`.
An empty snapshot is emitted, so S-10 pops (AC-34). The same helper gives `BucketListSnapshot.expiredTaskCount` (0 hides the S-07 row) and the S-08 "not expired" filter (AC-31).

**Totals (DS-4).** No Expired screen shows an effort total. Where totals are shown (S-02 header, Next sprint header, planning total), an expiring task drops out because it leaves its sprint; SP `EffortTotal.includesOpenEnded` is recomputed from the remaining tasks, so "+" stays only while another 10h+ task is counted (SP TSD 6.6, 8; PL TSD 6.4). Nothing is built here.

### 5.6 Mark done, delete, undo (EX 3.7; AC-11, AC-12, AC-28, AC-41, AC-43)
BT `+TaskCommands`, unchanged: `markDone` with placement `.none` gives `.completedOutsideSprint(before:)` ("Marked done"), no Done entry; `deleteTask` with no question gives `.deletedTask`. Undo restores the snapshot with `expiredOn` (BT TSD 5.4), then `evaluateDay()` runs (BT 5.4.1).

### 5.7 Bucket deletion and pending toasts (EX 3.8; AC-32, AC-42, AC-50)
BT `deleteBucket` (BT TSD 5.3) deletes the bucket's expired tasks with it (counted by `BucketDeletionPolicy`) and ends the pending `.deletedTask` / `.completedOutsideSprint` toasts of its tasks through `UndoInvalidationPolicy.barsEndedByBucketDeletion` (BT 5.5, 6.11), keyed on `t.bucketID`, so a toast for an expired task deleted or marked done before the bucket ends too. Only the bucket's own toast remains; its undo restores the bucket and its expired tasks into Expired (AC-42). `UndoGuardPolicy` (BT 6.12) refuses a bucket-less restore tapped in the same moment. Nothing Expired-specific is built.

### 5.8 S-12 additions (EX 3.2, 3.6; AC-39, AC-40, AC-48, AC-49)
S-12 is `TaskEditorInteractor` (BT TSD 7). `taskEditorUpdates(for:)` fills `overdue` via `expiredItems` / `ExpiryPolicy.overdueAge`. `updateTask` on an expired task runs `ensureDayEvaluated()`, then applies only the trimmed title (`TaskDraftPolicy.validateTitle`: trimmed, empty or spaces-only rejected, at most 120) and the effort (1 to 10); deadline and bucket in the draft are ignored (BT TSD 5.3 "Update task").

---

## 6. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them; time arrives as `today: CalendarDay`.

### 6.1 `ExpiryPolicy.expire(_ task: Task, today: CalendarDay) -> Task` (contract of SP TSD 6.8)
- Applies when `status == .open`, `expiredOn == nil`, `deadline.day` exists (Firm or Soft) and `deadline.day < today`. Then `expiredOn = deadline.day`, `sprintMembership = nil` (AC-23, SP AC-36). Status stays `.open`.
- Nothing else changes: title, effort, deadline, bucket, offer and planning memory, `createdAt` (AC-6).
- Otherwise returned unchanged: Someday (AC-2), done (AC-3), deadline today or later (AC-4, AC-36).
- Never clears `expiredOn`, so a clock set back returns nothing (AC-33). Idempotent.

### 6.2 `ExpiryPolicy.extend(_ task: Task, request: ExtendRequest, today: CalendarDay) -> Result<Task, ExtendError>`
- `!isInExpired(task)` -> `.notExpired`.
- `.plusOneDay` -> `today + 1`; `.plusOneWeek` -> `today + 7` (from today, AC-37); `.chosen(d)` -> `d`, `d < today` -> `.dateInPast` (AC-10), today allowed, no maximum; `.someday` -> no date.
- Result: `.firm(day)` / `.soft(day)` by kind (AC-27) or `.someday` (AC-26); `expiredOn = nil`; membership stays nil. Title, effort, bucket, status, `planningMemory` unchanged (AC-9). It is a normal task again; a new passed deadline expires it again (AC-15).

### 6.3 `ExpiryPolicy` queries
- `isInExpired(_ task: Task) -> Bool`: `status == .open && expiredOn != nil`.
- `overdueAge(_ task: Task, today: CalendarDay) -> OverdueAge?`: nil when not in Expired; `n = deadline.day.days(to: today)`; `n >= 1` -> `.days(n)`; `n <= 0` -> `.notCounted` (AC-51).
- `quickDays(today: CalendarDay) -> ExtendQuickDays`.

### 6.4 Order (decided, AC-29)
`TaskOrderingPolicy.deadlineOrderFirmFirst` (BT TSD 6.5): deadline day ascending (most overdue first), Firm before Soft on the same day, then oldest `createdAt`, then `id`.

### 6.5 Reused, unchanged
BT: `SprintOfferPolicy`, `TaskCompletionPolicy`, `SprintPlacementPolicy`, `TaskDraftPolicy`, `BucketDeletionPolicy`, `BucketNamePolicy` (reserved "Expired", AC-21), `TransientBarTimingPolicy`, `UndoInvalidationPolicy`, `UndoGuardPolicy`, `TaskOrderingPolicy`. SP: `SprintRolloverPolicy`, `SprintMembershipPolicy`, `SprintEffortPolicy`. SC: `SprintCheckPolicy`. PL: `PlanningSuggestionPolicy`.

---

## 7. Feature interactor protocols (exact signatures)

All `@MainActor`, domain types only. Streams emit the current value, then on change, equal consecutive values dropped.

```swift
// Features/Buckets/ExpiredListInteractor.swift  (S-10)
@MainActor
protocol ExpiredListInteractor {
    func expiredListUpdates() -> AsyncStream<ExpiredListSnapshot>
    func markDone(_ taskID: TaskID) async throws     // BT +TaskCommands; throws PersistenceError, TaskActionError
    func deleteTask(_ taskID: TaskID) async throws   // BT +TaskCommands; throws PersistenceError, TaskActionError
}

// Features/Tasks/ExtendInteractor.swift  (S-11, sheet from S-10 or pushed inside S-12)
@MainActor
protocol ExtendInteractor {
    func extendUpdates(for taskID: TaskID) -> AsyncStream<ExtendSnapshot?>   // nil: gone or no longer in Expired
    func extend(_ taskID: TaskID, with request: ExtendRequest) async throws
        // throws ExtendError, TaskActionError, PersistenceError
}

// Features/App/AppLaunchInteractor.swift: SP TSD 7 already declares
//   func dayEvaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?>
//   func retryDayEvaluation() async
//   func dismissDayEvaluationIssue() async
```

No `addToSprint` (AC-30), bucket change, deadline change other than Extend (AC-40), bulk method (AC-14), suggested date (AC-25) or extend undo. S-12 uses `TaskEditorInteractor` unchanged.

### 7.1 Builders (PATTERNS 7)

```swift
// Features/Buckets/ExpiredListBuilder.swift
ExpiredListBuilder(
    interactor: ExpiredListInteractor,
    extendBuilder: @MainActor (TaskID, ExtendHost) -> AnyView,   // S-11 as a sheet
    detailsBuilder: @MainActor (TaskID) -> AnyView               // S-12: TaskEditorBuilder, mode .expired(id)
)

// Features/Tasks/ExtendBuilder.swift
struct ExtendHost {
    enum Presentation: Hashable { case sheet, pushed }
    let presentation: Presentation
    let beforeApply: (@MainActor () async throws -> Void)?   // pushed: TaskEditorViewModel.saveBeforeAction
    let finish: @MainActor () -> Void                        // sheet: close S-11; pushed: close the S-12 sheet
}

ExtendBuilder(interactor: ExtendInteractor, taskID: TaskID, host: ExtendHost)
```

App passes the one `CoreInteractor`. `BucketListBuilder.expiredListBuilder` and `TaskEditorBuilder.extendBuilder` exist (BT TSD 7). `ExtendViewModel` holds `beforeApply` as an opaque closure and never sees `TaskEditorInteractor` (same technique as SC `onFlowClosed`).

---

## 8. ViewModels, state and display models

All `@MainActor @Observable final class`, each holding only its feature protocol. Dates via `DayFormatter`; copy from APP-FLOW and the EX UX doc; formatting tests pin en_GB.

### 8.1 `ExpiredTaskRowDisplayMapper` (Features/Buckets, pure)
`ExpiredTaskItem` + `today` -> `ExpiredTaskRowDisplay`. Effort, type and date come from BT `TaskRowDisplayMapper` with `.expired` (no badge, no carried text). Named apart from BT's S-07 `ExpiredRowDisplay`.

```swift
struct ExpiredTaskRowDisplay: Identifiable, Hashable {
    let id: TaskID
    let title: String               // saved (trimmed) title, never truncated
    let overdueText: String         // "Due yesterday" | "Due 3 days ago" | .notCounted: "Due Mon 7 Jan" (AC-51)
    let metaText: String            // "2h · Firm · Mon 7 Jan · from Work"
    let accessibilityLabel: String  // "Submit expenses. Due 2 days ago. 2 hours, Firm, deadline Monday 7 January, from Work."
    let markDoneLabel: String       // "Mark done, Submit expenses"
    let extendLabel: String         // "Extend deadline, Submit expenses"
    let deleteLabel: String         // "Delete, Submit expenses"
}
```
- No colour, tint or emphasis field; the View uses the secondary label colour and a neutral Delete tint (AC-5, AC-22).
- Overdue rules: `.days(1)` "Due yesterday"; `.days(n)` "Due n days ago" (whole days only); `.notCounted` "Due " + short date, VoiceOver "Due Monday 7 January". Never "Due today" or a negative number. "10h+" reads "10 hours or more".

### 8.2 `ExpiredListViewModel` (S-10, Features/Buckets)
- `init(interactor: ExpiredListInteractor)`; `title` "Expired", `caption` "Tasks whose deadline has passed."
- `state` = `.loading` | `.rows([ExpiredTaskRowDisplay])` | `.emptied` (the View pops to S-07, also when S-10 is not in front; the pop calls nothing, AC-34, AC-47).
- `presented: ExpiredSheet?` = `.extend(TaskID)` | `.details(TaskID)`; `inFlight: Set<TaskID>`; `alert: SaveErrorAlert?` (O-5 "Nothing was changed. Try again.", retry repeats the call, AC-20); `announcement: String?` ("Submit expenses, marked done").
- Intents: `markDone(_:)`, `delete(_:)` (no prompt, AC-11), `extend(_:)`, `openDetails(_:)`. No sprint, move or deadline intent; no selection mode (AC-14, AC-30, AC-40).
- `PersistenceError` -> `alert`; `TaskActionError.taskNotFound` -> silent.

### 8.3 S-12 (`TaskEditorViewModel`, BT TSD 8.4)
BT owns mode `.expired`, the switch in place, actions `[.extend, .markDone, .delete]` with a neutral Delete, `isDeadlineEditable` / `isBucketEditable` false, title-and-effort-only `hasUnsavedChanges`, close on `isExpired == false`, and `saveBeforeAction()`. This TSD defines the display model (DX-1, decided: plain labelled rows, static text, no button trait):

```swift
struct ExpiredDetailsDisplay: Hashable {
    let deadlineRowTitle: String              // "Deadline"
    let deadlineText: String                  // "Firm · Mon 7 Jan"
    let overdueText: String                   // rules of 8.1
    let bucketRowTitle: String                // "Bucket"
    let bucketText: String                    // "Work"
    let deadlineAccessibilityLabel: String    // "Deadline, Firm, Monday 7 January, due 2 days ago"
    let bucketAccessibilityLabel: String      // "Bucket, Work"
}
```
Validation copy is BT's: "Add a title to save." for empty or spaces-only, "Titles can be up to 120 characters." after trimming (AC-39). The switch posts no announcement.

### 8.4 `ExtendViewModel` (S-11, Features/Tasks)
- `init(interactor: ExtendInteractor, taskID: TaskID, host: ExtendHost)`.
- `state` = `.loading` | `.ready(ExtendDisplay)` | `.finished` (nil snapshot; the View calls `host.finish()`).
- Selection kept across snapshots and errors: `kind: ExtendKindSelection` (`.firm` | `.soft` | `.someday`, starts at `currentKind`), `isCalendarExpanded`, `chosenDay: CalendarDay?` (starts nil, D-15 A). `pendingRequest: ExtendRequest?`, `inlineMessage: String?` ("Pick today or a later date."), `alert: SaveErrorAlert?`, `returnToEditor: Bool`.

```swift
struct ExtendDisplay: Hashable {
    let title: String                       // "Extend deadline"
    let taskLine: String?                   // DX-2: "Submit expenses · was due Mon 7 Jan"; nil when .pushed
    let taskLineAccessibilityLabel: String? // "Extending Submit expenses, was due Monday 7 January."
    let kindSegments: [String]              // "Firm", "Soft", "Someday"
    let plusOneDay: QuickOptionDisplay      // "+1 day" / "Thu 10 Jan" / "Extend by 1 day, to Thursday 10 January"
    let plusOneWeek: QuickOptionDisplay     // "+1 week" / "Wed 16 Jan"
    let chooseDateTitle: String             // "Choose a date"
    let calendarLowerBound: CalendarDay     // earliestDay; no upper bound
    let saveTitle: String                   // "Save" | "Save, Fri 18 Jan"
    let isSaveEnabled: Bool                 // chosenDay != nil
    let footerText: String                  // "New dates count from today. Pick today or a later date."
    let somedayButtonTitle: String          // "Save as Someday" (VoiceOver "Save with no deadline")
    let somedayFooterText: String           // "The task goes back to Work with no deadline."
    let showsCancel: Bool                   // .sheet only
}

struct QuickOptionDisplay: Hashable { let title: String; let dateText: String; let accessibilityLabel: String }
```
Intents: `selectKind(_:)` (saves nothing), `extendByOneDay()`, `extendByOneWeek()`, `toggleCalendar()`, `chooseDay(_:)`, `saveChosenDay()` (a day before `earliestDay` sets `inlineMessage` and calls nothing), `saveAsSomeday()`, `retry()` (`apply(pendingRequest)`), `cancel()` (sheet; no question).

`apply(_ request:)`: set `pendingRequest`; if `host.beforeApply` is set, await it, and on any thrown error set `returnToEditor = true` (the View pops to S-12, which already shows its inline message or O-5, BT 8.4) and stop, keeping the selection; then `interactor.extend`; success waits for the nil snapshot.

Errors: `.dateInPast` -> `inlineMessage`, announced (AC-10); `PersistenceError` (the write, or `ensureDayEvaluated` inside it) -> O-5 "Your date is still selected. Try again." for `.chosen`, else "Nothing was changed. Try again." (AC-20); `.notExpired`, `.taskNotFound` -> silent. Every snapshot recomputes quick dates and the lower bound.

### 8.5 S-07 and bars
- S-07 Expired row: BT TSD 8.1 (`ExpiredRowDisplay`, laid out first, no actions, AC-21, AC-24, AC-38). The Expired bucket is not a `Bucket` and has no `BucketID`.
- O-2 Extend form copy and O-6 `ExtendConfirmationDisplay` ("Back in Work, due Wed 16 Jan." / "Back in Work, no deadline.", announced once, no button, above live toasts): BT TSD 8.5.

### 8.6 Evaluation issue alert (AC-52)
`RootViewModel.issueAlert` (SP TSD 8.1): "Couldn't save" / "Some tasks couldn't be updated for today. Try again.", "Try Again" and "OK", above any sheet. Worded about saving, never about expiry. One alert per failed evaluation. The launch alert "Can't open your tasks" is `RootViewModel.launchAlert` (SP 8.1); the two never coexist because no evaluation runs before the store opens.

---

## 9. Error handling

### 9.1 Types
```swift
enum ExtendError: Error, Equatable {
    case notExpired   // no longer in Expired
    case dateInPast   // chosen day before today (AC-10)
}
```
Reused: `PersistenceError`, `TaskActionError`, `TaskValidationError`, `UndoError` (BT TSD 9.1).

### 9.2 Surfacing (EX 3.11; AC-20, AC-52)

| What failed | Where | Message (O-5 "Couldn't save") | After |
|---|---|---|---|
| Move into Expired in `evaluateDay()` | Root, above sheets | "Some tasks couldn't be updated for today. Try again." | Tasks unchanged; "Try Again" re-runs; "OK" waits for the next trigger |
| Evaluation inside a user action | That action's screen only | The action's own message below | No root alert |
| Mark done, delete, undo | S-10, S-12, overlay | "Nothing was changed. Try again." | Task unchanged, in Expired |
| Quick option, "Save as Someday" | S-11 | "Nothing was changed. Try again." | Sheet open, type kept |
| Chosen date | S-11 | "Your date is still selected. Try again." | Day and type kept; retry reuses `pendingRequest` |
| Title or effort save, save before an action | S-12 | "Your changes are still here. Try again." | Text and effort kept |
| Store cannot open at launch | Root | "Can't open your tasks", "Try Again" only | Nothing moved (BT 5.6) |

Every Manager write rolls back on failure (BT TSD 4.2).

### 9.3 Races
- Extend vs evaluation: `extend` evaluates first and writes with `update`; the evaluation uses `replaceIfUnchanged` and `expire` leaves a deadline of today or later, so it never undoes an extension.
- Edit save at midnight: `updateTask` evaluates first; only title and effort are saved; the sheet switches from the same write.
- Extend while the task was completed or deleted elsewhere: `.notExpired` or not found; no write; the nil snapshot closes S-11.
- Undo tapped as its bucket is deleted: BT `UndoGuardPolicy` refuses it (5.7).

---

## 10. Flows not built here
No notification, app icon or tab badge (AC-8). No permission request or network use (AC-17, AC-18). No automatic extension, completion, deletion or date suggestion (AC-13, AC-25). No effort totals on Expired screens (DS-4).

---

## 11. Testing approach (PATTERNS 10)
- Policies: `ExpiryPolicyTests` (`expire` over Firm/Soft/Someday x open/done x yesterday/today/tomorrow/400 days ago x this/next/no sprint; idempotence; clock back; every `ExtendRequest`; `overdueAge` 1, 2, 45, 0, -3; `quickDays` across month, year, leap day); additions to `TaskOrderingPolicyTests` (expired rows) and `UndoInvalidationPolicyTests` (expired task toasts).
- CoreInteractor (fakes for every Manager; `FakeDayManager` with manual `today` and recorded issue): `CoreInteractorExpiredListTests`, `CoreInteractorExtendTests`; additions to `…DayEvaluationTests`, `…BucketListTests`, `…BucketDetailTests`, `…BucketDeletionTests`, `…TaskEditorTests`, `…TransientBarsTests`, `…AppLaunchTests`.
- ViewModels: `ExpiredListViewModelTests`, `ExtendViewModelTests` (recording `beforeApply`), `ExpiredTaskRowDisplayMapperTests`, `ExpiredDetailsDisplayTests`; additions to `TaskEditorViewModelTests`, `RootViewModelTests`.
- Managers: `SwiftDataTaskManagerTests` additions (expired key, Someday rule, relaunch on disk).
- XCUITest `ExpiredUITests` (fixed clock, seeded in-memory store): row first with badge, order and labels, extend +1 week with O-6, extend into sprint with O-2, delete and undo, mark done and undo, last task pops, relaunch.

---

## 12. Acceptance criteria coverage

| AC | Type(s) | Test(s) |
|---|---|---|
| AC-1 | `ExpiryPolicy.expire`; SP `runDayEvaluation` step 3 | `ExpiryPolicyTests.expire_firmAndSoft_dayBeforeToday_setsExpiredOn`; `CoreInteractorDayEvaluationTests.test_deadlineDayEnded_openTask_inExpired`; `CoreInteractorExpiredListTests.test_snapshot_listsExpiredTask` |
| AC-2 | `expire` (Someday never); BT Someday mapping rule | `ExpiryPolicyTests.someday_neverExpires`; `SwiftDataTaskManagerTests.test_somedayWithExpiredKey_mapsNotExpired` |
| AC-3 | `expire` (open only) | `ExpiryPolicyTests.done_neverExpires`; `CoreInteractorDayEvaluationTests.test_doneTask_deadlinePassed_notInExpired` |
| AC-4 | `expire` (`day < today`) | `ExpiryPolicyTests.deadlineTodayOrLater_notExpired`; `CoreInteractorExpiredListTests.test_taskDueToday_notListed` |
| AC-5 | `ExpiredTaskRowDisplayMapper.overdueText`; no colour field | `ExpiredTaskRowDisplayMapperTests.test_overdueText_yesterday_3DaysAgo_45DaysAgo`; review checklist (no tint in Expired display models) |
| AC-6 | `expire` keeps fields; mapper meta; `ExpiredDetailsDisplay` | `ExpiryPolicyTests.expire_keepsTitleEffortKindDateBucket`; `ExpiredTaskRowDisplayMapperTests.test_meta_effortTypeDateFromBucket`; `ExpiredDetailsDisplayTests.test_savedDeadlineAndBucketRows` |
| AC-7 | SP launch / foreground -> `evaluateDay` | `CoreInteractorAppLaunchTests.test_launchAfterDeadline_taskInExpired`; `.test_becameActiveNextDay_taskInExpired` |
| AC-8 | No notification API; expiry shows no bar | Review checklist (no `UserNotifications`); `CoreInteractorDayEvaluationTests.test_expiry_showsNoTransientBar` |
| AC-9 | `ExpiryPolicy.extend`; `+Extend.extend` | `ExpiryPolicyTests.extend_clearsExpired_setsDeadline_keepsTitleEffortBucket_noMembership`; `CoreInteractorExtendTests.test_extend_inBucketDetail_notInSprint`; UI `ExpiredUITests.test_extendOneWeek_backInBucket` |
| AC-10 | `extend` `.dateInPast`; `ExtendViewModel` bound and message | `ExpiryPolicyTests.extend_chosenYesterday_dateInPast`; `CoreInteractorExtendTests.test_extendPastDate_throws_noWrite`; `ExtendViewModelTests.test_dayBecamePast_save_showsPickTodayOrLater_noCall` |
| AC-11 | BT `deleteTask`; `ExpiredListViewModel.delete` | `ExpiredListViewModelTests.test_delete_noPrompt_callsInteractor`; `CoreInteractorExpiredListTests.test_deleteExpiredTask_removed_showsUndo` |
| AC-12 | BT undo `.deletedTask` keeps `expiredOn` | `CoreInteractorTransientBarsTests.test_undoDeletedExpiredTask_backInExpiredUnchanged` |
| AC-13 | Only the evaluation writes unprompted; `expire` changes two fields | `CoreInteractorDayEvaluationTests.test_daysPass_expiredTasksNeverExtendedDeletedOrCompleted`; `ExpiryPolicyTests.expire_idempotent` |
| AC-14 | One task per Expired action | `CoreInteractorExtendTests.test_extend_writesOnlyThatTask`; `CoreInteractorExpiredListTests.test_markDoneAndDelete_writeOnlyThatTask` |
| AC-15 | `expire` after `extend` | `ExpiryPolicyTests.extendedThenPassed_expiresAgain`; `CoreInteractorDayEvaluationTests.test_extendedTask_passesAgain_backInExpired_noBar` |
| AC-16 | `expiredTaskCount`; BT S-07 row nil at 0 | `CoreInteractorBucketListTests.test_noExpired_countZero`; `BucketListViewModelTests.test_countZero_noExpiredRow` (BT) |
| AC-17 | No network dependency | Review checklist; UI `ExpiredUITests` with no network client |
| AC-18 | No permission API | Review checklist; UI `ExpiredUITests` assert no system alert |
| AC-19 | `SwiftDataTaskManager` persistence | `SwiftDataTaskManagerTests.test_expiredExtendedDeleted_surviveContainerRecreation`; UI `ExpiredUITests.test_relaunch_keepsExpiredState` |
| AC-20 | `pendingRequest`, O-5 variants; Manager rollback | `ExtendViewModelTests.test_chosenDateFails_dateVariant_retrySameRequest`; `.test_quickOptionFails_nothingChanged`; `ExpiredListViewModelTests.test_deleteFails_alert_rowStays_retry` |
| AC-21 | Expired is not a `Bucket`; reserved name | `BucketListViewModelTests.test_expiredRow_hasNoRenameOrDeleteIntent` (BT); `BucketNamePolicyTests` "Expired" rows (BT) |
| AC-22 | As AC-5; label in accessibility text | `ExpiredTaskRowDisplayMapperTests.test_accessibilityLabel_includesOverdueText`; review checklist (secondary colour, neutral Delete) |
| AC-23 | `expire` clears membership, stays open; count 0 (SC 7.5) | `ExpiryPolicyTests.expire_inSprint_clearsMembership_statusOpen`; `CoreInteractorDayEvaluationTests.test_carriedTwiceExpires_countZero_extendedAndAdded_noCarriedMark` (SC); `SprintCheckPolicyTests.expiredTask_notListed` (SC) |
| AC-24 | `expiredTaskCount`; BT `ExpiredRowDisplay.countBadge` | `CoreInteractorBucketListTests.test_expiredCount_openExpiredWithExistingBucket`; UI `ExpiredUITests.test_expiredRowFirst_withBadge` |
| AC-25 | `ExtendDisplay` options; `chosenDay` nil; no suggested date | `ExtendViewModelTests.test_initial_threeOptions_noDaySelected_saveDisabled` |
| AC-26 | `ExtendRequest.someday`; O-6 "no deadline" | `ExpiryPolicyTests.extend_someday_noDate`; `CoreInteractorExtendTests.test_extendSomeday_backInBucket_confirmationNoDeadline` |
| AC-27 | `ExtendRequest.dated(kind, _)` | `ExpiryPolicyTests.extend_firmToSoft_andSoftToFirm`; `ExtendViewModelTests.test_kindStartsAtCurrent_appliedWithDate` |
| AC-28 | BT `markDone` `.none` -> `.completedOutsideSprint` | `CoreInteractorExpiredListTests.test_markDone_leavesList_undoToast_noDoneEntry`; `CoreInteractorTransientBarsTests.test_undoAfterWindow_throwsNoLongerAvailable` (BT) |
| AC-29 | `deadlineOrderFirmFirst` in `expiredItems`; no limit | `TaskOrderingPolicyTests.deadlineOrderFirmFirst_sameDay_firmFirst_thenOldestCreated`; `CoreInteractorExpiredListTests.test_order_mostOverdueFirst_firmFirst_200Tasks_allListed` |
| AC-30 | No `addToSprint`; `.expired` row context; SP `pull` rejects | `ExpiredListViewModelTests.test_rowIntents_noAddToSprint`; `TaskEditorViewModelTests.test_expiredActions_extendMarkDoneDeleteOnly` (BT); `SprintMembershipPolicyTests.expired_rejected` (SP) |
| AC-31 | S-08 filter `isInExpired` | `CoreInteractorBucketDetailTests.test_expiredTask_notListedInOriginalBucket` |
| AC-32 | BT `BucketDeletionPolicy`, `deleteBucket` | `BucketDeletionPolicyTests` expired rows (BT); `CoreInteractorBucketDeletionTests.test_deleteBucket_removesExpiredTasks_countedInSummary` |
| AC-33 | `expire` never clears | `ExpiryPolicyTests.clockBack_expiredStays`; `CoreInteractorDayEvaluationTests.test_clockSetBack_expiredTasksStay` (SP) |
| AC-34 | `.emptied`; count 0 hides the row | `ExpiredListViewModelTests.test_lastTaskHandled_emptied`; `CoreInteractorBucketListTests.test_lastExpiredHandled_countZero`; UI `ExpiredUITests.test_lastTask_popsToMyBuckets_rowGone` |
| AC-35 | BT `TaskDraftPolicy` `.deadlineDateInPast`; calendar bound | `TaskDraftPolicyTests` yesterday rejected (BT); `TaskEditorViewModelTests.test_calendarLowerBound_isToday` (BT) |
| AC-36 | `expire` at the day boundary; `.days(1)` | `ExpiryPolicyTests.dueToday_notExpiredToday_expiredNextDay_overdueOne`; `ExpiredTaskRowDisplayMapperTests.test_oneDay_dueYesterday` |
| AC-37 | `quickDays`, `extend` resolution | `ExpiryPolicyTests.quickDays_wed9Jan_thu10Jan_wed16Jan`; `.extend_plusOneWeek_dueMon7Jan_isWed16Jan` |
| AC-38 | BT `BucketListDisplay.expiredRow` first | `BucketListViewModelTests.test_expiredRowSeparate_bucketsInCreationOrder` (BT); UI `ExpiredUITests.test_expiredRowFirst_withBadge` |
| AC-39 | BT `updateTask` expired branch, `validateTitle` (trim); effort options | `CoreInteractorTaskEditorTests.test_updateExpiredTask_titleSavedTrimmed_staysExpired` (BT); `.test_updateExpiredTask_spacesOnlyTitle_rejected_noWrite`; `TaskEditorViewModelTests.test_expiredMode_emptyOrSpacesTitleMessage_effortOptions1to10` |
| AC-40 | No move/deadline intent; read-only details; draft fields ignored | `ExpiredListViewModelTests.test_rowIntents_noMoveOrDeadline`; `TaskEditorViewModelTests.test_expiredMode_deadlineAndBucketNotEditable` (BT); `CoreInteractorTaskEditorTests.test_updateExpiredTask_ignoresDraftDeadlineAndBucket` |
| AC-41 | BT undo `.completedOutsideSprint` keeps `expiredOn` | `CoreInteractorTransientBarsTests.test_undoMarkDoneExpired_backInExpiredNotDone` |
| AC-42 | BT undo `.deletedBucket` | `CoreInteractorTransientBarsTests.test_undoDeletedBucket_expiredTasksBackInExpired` |
| AC-43 | BT `TransientBarTimingPolicy` | `TransientBarTimingPolicyTests` (BT); `CoreInteractorExpiredListTests.test_withAT_deleteAndDoneToasts_noTimeout` |
| AC-44 | SP midnight; streams merge `dayUpdates` | `CoreInteractorExpiredListTests.test_midnight_newExpiredAppears_labelsAdvance`; `CoreInteractorBucketListTests.test_midnight_expiredCountUpdates`; `CoreInteractorMySprintTests.test_dayChange_positionRolloverExpiry` (SP) |
| AC-45 | Foreground; `expire` over many days | `CoreInteractorDayEvaluationTests.test_backgroundAcrossThreeMidnights_allPassedTasksExpired`; `DefaultDayManagerTests.test_becameActiveAfterMidnight_emits` (SP) |
| AC-46 | `+Extend` step 4, offer memory, `.extend` copy | `CoreInteractorExtendTests.test_extendIntoSprint_offerExtendForm_recordsDay`; `.test_extendToIgnoredDay_noOffer_confirmation`; `.test_extendAfterSprintEnd_confirmation` |
| AC-47 | BT data-change rule; pop calls nothing | `ExpiredListViewModelTests.test_emptied_callsNothing`; `CoreInteractorExtendTests.test_withAT_extend_endsToasts`; `CoreInteractorDataChangeTests.test_withAT_readsDoNotEndToasts` (BT) |
| AC-48 | `expire` write -> `taskEditorUpdates`; BT switch | `CoreInteractorTaskEditorTests.test_editorSnapshot_becomesExpiredAtMidnight`; `TaskEditorViewModelTests.test_taskExpiresWhileEditing_switchesInPlace_keepsTitleAndEffort` (BT) |
| AC-49 | Expired actions; pushed Extend with `beforeApply` | `TaskEditorViewModelTests.test_afterSwitch_extendIsOnlyDeadlineAction` (BT); `ExtendViewModelTests.test_pushed_beforeApplyThenExtend`; `.test_pushed_beforeApplyThrows_returnsToEditor_noExtend`; `.test_pushed_noTaskLine` |
| AC-50 | BT `UndoInvalidationPolicy.barsEndedByBucketDeletion`, `UndoGuardPolicy` | `UndoInvalidationPolicyTests.expiredTaskDeletedOrDone_bucketDeleted_ended`; `CoreInteractorBucketDeletionTests.test_deleteBucket_endsExpiredTaskToasts_bucketToastShown`; `CoreInteractorTransientBarsTests.test_undoTask_bucketGone_throwsNoLongerAvailable_noWrite` (BT) |
| AC-51 | `overdueAge` `.notCounted`; mapper date text | `ExpiryPolicyTests.overdueAge_zeroAndNegative_notCounted`; `ExpiredTaskRowDisplayMapperTests.test_notCounted_showsDueMon7Jan_voiceOverLongDate`; `ExpiredDetailsDisplayTests.test_notCounted_showsDate` |
| AC-52 | SP `evaluateDay` issue; `RootViewModel.issueAlert`; rollback | `CoreInteractorDayEvaluationTests.test_expiryWriteFails_setsIssue_tasksUnchanged`; `.test_rolloverOnlyFails_noIssue`; `CoreInteractorExtendTests.test_evaluationFailsInsideExtend_throws_issueNotSet`; `RootViewModelTests.test_issue_couldntSaveAlert_retryAndOK` (SP) |

---

## 13. Changes to other TSDs

All earlier requests (EX 13 BT 1 to 12, SP 1 to 5) are applied by their owners (BT TSD 12, SP TSD 12.1). SC TSD 13 "Expired Bucket TSD" item 1 is applied here (section 3 cites SC TSD 7.5). SP TSD 12.3 item 2 is applied here (5.3). Item numbers below are new.

### Buckets and Tasks TSD
1. Text only, 8.4 `saveBeforeAction()`: state that a `PersistenceError` is rethrown after the editor shows its O-5, so `ExtendHost.beforeApply` stops the extension (8.4 here).

No request to the SP, SC or PL TSDs.

---

## 14. Fit with PATTERNS.md
- Layers: `ExpiredListViewModel` knows only `ExpiredListInteractor`, `ExtendViewModel` only `ExtendInteractor`; S-12 stays BT `TaskEditorViewModel`. Other screens come in as builder closures; `beforeApply` is an opaque closure (PATTERNS 1, 7).
- `CoreInteractor.swift` unchanged; conformances in `+ExpiredList`, `+Extend`; shared logic in private `+ExpirySupport` (PATTERNS 3).
- Model kinds kept apart; no persistence change; no `@Query` (PATTERNS 4).
- `ExpiryPolicy` pure, `today` passed in, called only by CoreInteractor; the count and the extend offer come from Policies through CoreInteractor, reusable by V2 notifications (PATTERNS 5).
- No Manager calls another; the issue is in-memory `DayManager` state (PATTERNS 2). No dependency, sync or notification added (PATTERNS 11).

Therefore no ADR.

---

## 15. Resolved and open points

Answered by the decisions of 2026-12-28:
1. Same-date order: Firm first, then oldest created (PF-1, AC-29; 6.4).
2. Bucket deletion ends its tasks' pending undo toasts (PF-2, AC-50; 5.7). The former proposal and guard-only fallback are removed.
3. Clock set back: day count 0 or less shows "Due Mon 7 Jan" (PF-3, AC-51; 6.3, 8.1).
4. Failed move into Expired: retry alert about saving; only the action's O-5 when it fails inside a user action (AC-52; 5.3, 8.6).
5. Titles trimmed, spaces-only empty (AC-39; 5.8).
6. DX-1 plain labelled rows (8.3); DX-2 task line in the sheet, not when pushed (8.4).
7. Carried count resets on expiry (SC AC-50; section 3).
8. DS-4: no totals on Expired screens; totals elsewhere follow SP `EffortTotal` (5.5).
9. Launch: "Can't open your tasks"; lazy store open; nothing moves before it opens (5.3).

Interpretations, no FSD text changed:
1. `expiredOn` is the deadline day, not the day the evaluation ran (EX 3.2).
2. Unsaved S-12 edits are saved when the pushed extension is applied, not when "Extend…" is pushed; if that save fails, nothing is extended (8.4).
3. Planning skip memory survives expiry and extension (PL 3.3); the task can still be added via the picker or O-2.
4. For the length of one evaluation a screen may show the new day before the task moves (5.3). Accepted.
