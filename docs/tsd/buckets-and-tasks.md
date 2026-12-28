Status: Draft

# TSD: Buckets and Tasks

Sources: `docs/fsd/buckets-and-tasks.md` (Approved, "BT"), `docs/arch/PATTERNS.md` (law), `docs/design/ux/APP-FLOW.md` (Approved; screens S-05, S-07, S-08, S-09, S-12 and overlays O-1 to O-5, O-7), `docs/DECISIONS.md`. Read for consistency only: `docs/fsd/sprints.md` ("SP"), `docs/fsd/expired-bucket.md` ("EX").

This document says how V1 feature 1 is built. It defines the shared entities `Task` and `Bucket` and the minimum of `Sprint` this feature reads. Fields owned by other features are named here so the entity is complete, and marked with the TSD that owns their rules.

No ADR was needed: everything below fits PATTERNS.md (see section 12).

---

## 1. Scope

In scope: creating, renaming and deleting buckets; the Inbox seed; creating, editing, moving, completing and deleting tasks from My Buckets and the Task editor; default bucket; validation; ordering; sprint badges; "Add to sprint" entry points; the "Add to this sprint?" offer; undo toasts and their timing; save errors; the Task editor switching in place when its task expires.

Owned by other TSDs and only called from here:
- Sprints TSD: what "Add to this sprint" / "Add to next sprint" / "Send back to bucket" / "Mark not done" do, rollover and carrying, `SprintWindowPolicy`, `SprintManager` storage, task creation from My Sprint landing in the sprint.
- Expired bucket TSD: setting `Task.expiredOn` (launch, foreground, midnight evaluation), `ExpiryPolicy`, the Expired list, Extend.

---

## 2. Domain entities (Domain/Entities, Foundation only)

All are `struct`, `Sendable`, `Hashable`. No SwiftUI, SwiftData or UIKit import.

```swift
struct TaskID: Hashable, Sendable { let rawValue: UUID }
struct BucketID: Hashable, Sendable { let rawValue: UUID }

/// A local calendar date with no time of day (BT 3.2 "date-only, local time zone").
struct CalendarDay: Hashable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int
    init(year: Int, month: Int, day: Int)
    init(date: Date, calendar: Calendar)          // pure conversion, calendar passed in
    func adding(days: Int, calendar: Calendar) -> CalendarDay
}

struct Effort: Hashable, Sendable {
    let points: Int                                // 1...10, 1 point is about 1 hour
    init?(points: Int)                             // nil outside 1...10
    static let `default`: Effort                   // 1
}

enum DeadlineKind: Hashable, Sendable { case firm, soft, someday }

enum Deadline: Hashable, Sendable {
    case someday
    case firm(CalendarDay)
    case soft(CalendarDay)
    var kind: DeadlineKind { get }
    var day: CalendarDay? { get }                  // nil for .someday
}

enum TaskStatus: Hashable, Sendable {
    case open
    case done(on: CalendarDay)
}

/// Owned by the Sprints TSD. A task belongs to at most one sprint (SP 3.4).
struct SprintMembership: Hashable, Sendable {
    let sprintStart: CalendarDay                   // identifies the sprint (sprints are back to back)
    var carriedCount: Int                          // Sprint check TSD
}

struct Task: Identifiable, Hashable, Sendable {
    let id: TaskID
    var title: String                              // trimmed, 1...120 characters
    var effort: Effort
    var deadline: Deadline
    var bucketID: BucketID
    var status: TaskStatus
    var sprintMembership: SprintMembership?        // Sprints TSD
    var expiredOn: CalendarDay?                     // Expired TSD; non-nil means "in Expired"
    var ignoredSprintOfferDays: Set<CalendarDay>   // "Add to this sprint?" memory (section 6.6)
    let createdAt: Date
}

struct Bucket: Identifiable, Hashable, Sendable {
    let id: BucketID
    var name: String                               // trimmed, 1...40 characters, unique case-insensitively
    let createdAt: Date
}

/// Minimum the feature reads. Full definition in the Sprints TSD.
struct Sprint: Hashable, Sendable {
    let start: CalendarDay
    let lastDay: CalendarDay                       // inclusive (SP 3.3)
    let nextSprintStart: CalendarDay               // lastDay + 1
}
```

Derived read models (also Domain/Entities, built by CoreInteractor, used in feature protocols):

```swift
/// Where a task sits relative to the current sprint. Computed by SprintPlacementPolicy.
enum SprintPlacement: Hashable, Sendable {
    case none                  // open, in no sprint
    case thisSprint            // open, in the active sprint
    case nextSprint            // open, in the Next sprint section
    case doneInThisSprint      // done, shown in the Done section
    case completed             // done outside a sprint, or done in a past sprint: never listed (BT AC-36)
}

enum SprintSlot: Hashable, Sendable { case thisSprint, nextSprint }   // the two pull-in choices (BT AC-38)

struct PlacedTask: Hashable, Sendable {
    let task: Task
    let placement: SprintPlacement
    let bucketName: String
}

struct BucketSummary: Hashable, Sendable {
    let bucket: Bucket
    let openTaskCount: Int     // not done, not expired, including tasks in a sprint (APP-FLOW S-07)
}

struct BucketListSnapshot: Hashable, Sendable {
    let expiredTaskCount: Int  // 0 means the Expired row is hidden
    let buckets: [BucketSummary]                   // creation order
}

struct BucketDetailSnapshot: Hashable, Sendable {
    let bucket: Bucket
    let tasks: [PlacedTask]                        // open, not expired, ordered by TaskOrderingPolicy
}

struct BucketDeletionSummary: Hashable, Sendable {
    let bucketName: String
    let openTaskCount: Int                         // open, not expired
    let expiredTaskCount: Int
    let doneInSprintCount: Int                     // Done-section entries that will leave (BT AC-34)
    var deletedTaskCount: Int { openTaskCount + expiredTaskCount }
}

enum TaskEditorOrigin: Hashable, Sendable {
    case mySprint                                  // Sprints TSD: lands in the active sprint, no offer
    case myBuckets
    case bucketDetail(BucketID)
}

struct TaskDraft: Hashable, Sendable {
    var title: String
    var effort: Effort
    var deadlineKind: DeadlineKind
    var deadlineDay: CalendarDay?                  // may be nil while editing; validated on save
    var bucketID: BucketID?                        // nil only when no bucket exists (inline bucket)
}

struct NewTaskContext: Hashable, Sendable {
    let today: CalendarDay
    let buckets: [Bucket]                          // creation order, for the bucket chip menu
    let defaultBucketID: BucketID?                 // nil means "ask for a bucket inline" (BT AC-30)
}

struct TaskEditorSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let placedTask: PlacedTask
    let isExpired: Bool                            // task.expiredOn != nil
    let buckets: [Bucket]
}
```

Naming note: `Task` is mandated by PATTERNS section 4 and is used as is. It shadows `_Concurrency.Task` inside the app module; code that needs a concurrency task writes `_Concurrency.Task { }`, and ViewModels prefer the SwiftUI `.task` modifier. The compiler catches every misuse, so this is friction, not a defect.

---

## 3. Persistence models (Data/Persistence, visible only to Managers)

CloudKit-compatible per PATTERNS 4: every property defaulted or optional, no `@Attribute(.unique)`, no non-optional relationships. Tasks reference buckets by `bucketID` value, not by a SwiftData relationship, so deleting a `BucketRecord` never cascades into `TaskRecord` and each Manager touches only its own records.

```swift
@Model final class BucketRecord {
    var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date.distantPast
}

/// One row per device store. Owned by BucketManager.
@Model final class BucketCatalogStateRecord {
    var inboxSeeded: Bool = false                  // BT AC-31
    var lastUsedBucketID: UUID? = nil              // BT 3.2 defaults, AC-41
}

@Model final class TaskRecord {
    var id: UUID = UUID()
    var title: String = ""
    var effortPoints: Int = 1
    var deadlineKindRaw: String = "someday"        // "firm" | "soft" | "someday"
    var deadlineDayKey: Int? = nil                 // yyyymmdd, nil for someday
    var bucketID: UUID? = nil
    var doneDayKey: Int? = nil                     // nil means open
    var sprintStartDayKey: Int? = nil              // Sprints TSD
    var carriedCount: Int = 0                      // Sprint check TSD
    var expiredDayKey: Int? = nil                  // Expired TSD
    var ignoredSprintOfferDayKeys: [Int] = []
    var createdAt: Date = Date.distantPast
}
```

Mapping rules (in the Managers):
- `CalendarDay` <-> `Int` as `year * 10000 + month * 100 + day`. No `Date` is stored for deadlines, so time zone changes never move a deadline.
- A record that fails to map (unknown `deadlineKindRaw`, effort outside 1...10, missing `bucketID`) is skipped and logged, never crashes the app.
- A task whose `bucketID` matches no bucket is not listed anywhere (defensive; see 9.3).

---

## 4. Services and Managers

### 4.1 Services (Data/Services)

| Service | Shape | Used by |
|---|---|---|
| `PersistenceService` | Owns the `ModelContainer` (on disk in the app, in memory in tests). `func makeContainer() -> ModelContainer` | All SwiftData Managers |
| `ClockService` | `func now() -> Date`, `var calendar: Calendar { get }` (current, autoupdating time zone), `func sleep(for: Duration) async throws` | TransientBarManager, DayManager (Sprints/Expired TSDs) |
| `AccessibilityService` | `@MainActor func isAssistiveTechnologyRunning() -> Bool` (VoiceOver or Switch Control), `func assistiveTechnologyChanges() -> AsyncStream<Bool>` | TransientBarManager |

No network service exists in this feature (BT AC-16, 3.4).

### 4.2 Managers (Data/Managers)

All protocols are `Sendable`; the SwiftData implementations are `@ModelActor` actors. A failed `save()` calls `modelContext.rollback()` before throwing `PersistenceError.saveFailed`, so a retry never double-inserts. Each write method saves once, so each call is atomic within its Manager. No Manager calls another Manager.

```swift
protocol BucketManager: Sendable {                 // SwiftDataBucketManager
    func buckets() async throws -> [Bucket]        // creation order
    func bucketUpdates() -> AsyncStream<[Bucket]>  // emits current value, then after every write
    func insert(_ bucket: Bucket) async throws
    func rename(_ id: BucketID, to name: String) async throws
    func delete(_ id: BucketID) async throws
    func restore(_ bucket: Bucket) async throws    // re-inserts with the same id and createdAt
    func seedInboxIfNeeded(_ inbox: Bucket) async throws -> Bool   // inserts and sets inboxSeeded in one save
    func lastUsedBucketID() async throws -> BucketID?
    func setLastUsedBucketID(_ id: BucketID) async throws
}

protocol TaskManager: Sendable {                   // SwiftDataTaskManager
    func tasks() async throws -> [Task]
    func taskUpdates() -> AsyncStream<[Task]>
    func task(_ id: TaskID) async throws -> Task?
    func tasks(inBucket id: BucketID) async throws -> [Task]   // every record of the bucket, any status
    func insert(_ task: Task) async throws
    func update(_ task: Task) async throws
    func delete(_ ids: [TaskID]) async throws      // one save
    func restore(_ tasks: [Task]) async throws     // one save, same ids and createdAt
}

protocol SprintManager: Sendable {                 // full definition in the Sprints TSD
    func schedule() async throws -> SprintSchedule?   // nil before onboarding finishes
    func scheduleUpdates() -> AsyncStream<SprintSchedule?>
}

/// In-memory state of the app-level overlay: undo toasts (O-1) and the "Add to this sprint?" bar (O-2).
/// Other features add bar kinds (O-6, "Added to next sprint").
protocol TransientBarManager: Sendable {           // DefaultTransientBarManager (actor)
    func show(_ bar: TransientBar, window: TransientBarWindow) async
    func bar(_ id: TransientBarID) async -> TransientBar?          // peek, nil when gone
    func dismiss(_ id: TransientBarID) async
    func endBarsThatEndOnDataChange() async
    func barUpdates() -> AsyncStream<[TransientBar]>              // oldest first
    func isAssistiveTechnologyRunning() async -> Bool             // via AccessibilityService
}
```

Transient bar types (Domain/Entities):

```swift
struct TransientBarID: Hashable, Sendable { let rawValue: UUID }

struct TransientBar: Identifiable, Hashable, Sendable {
    let id: TransientBarID
    let kind: Kind
    enum Kind: Hashable, Sendable {
        case undo(UndoPayload)
        case sprintOffer(taskID: TaskID, deadlineDay: CalendarDay, context: SprintOfferContext)
    }
}

enum SprintOfferContext: Hashable, Sendable {
    case taskEditor
    case extend(bucketName: String)                // Expired TSD
}

/// Snapshots needed to restore. Other features add cases.
enum UndoPayload: Hashable, Sendable {
    case deletedTask(Task)
    case deletedBucket(Bucket, tasks: [Task], wasLastUsed: Bool)
    case completedOutsideSprint(before: Task)
}

struct TransientBarWindow: Hashable, Sendable {
    let timeout: Duration?                         // nil = no timeout
    let endsOnDataChange: Bool
}
```

`DefaultTransientBarManager` starts one sleep per bar with a timeout (`ClockService.sleep`) and removes the bar when it fires. Bars are not persisted; if the app is terminated, the action stays (BT 3.2 "the action stays").

---

## 5. CoreInteractor

`CoreInteractor.swift` holds `taskManager`, `bucketManager`, `sprintManager`, `transientBarManager` and `dayManager` (a `DayManager` defined in the Sprints/Expired TSDs, injected with `ClockService`; it provides `now()`, `today()` and day-change updates). CoreInteractor never calls a Service directly (PATTERNS 2). It contains stored properties and `init` only (PATTERNS 3).

Today is always obtained from `dayManager.today()` (which computes `CalendarDay(date: clock.now(), calendar: clock.calendar)`) and passed into Policies (PATTERNS 5).

### 5.1 Extensions

| File | Conforms to | Responsibilities |
|---|---|---|
| `CoreInteractor+AppLaunch.swift` | `AppLaunchInteractor` | Seed Inbox once (BT 3.1, AC-17, AC-31). Sprints/Expired TSDs add launch evaluation here. |
| `CoreInteractor+BucketList.swift` | `BucketListInteractor` | Combine bucket, task, sprint and day streams into `BucketListSnapshot`: count open tasks per bucket, count expired tasks. |
| `CoreInteractor+BucketDetail.swift` | `BucketDetailInteractor` | Build `BucketDetailSnapshot`: filter open, not expired; place with `SprintPlacementPolicy`; order with `TaskOrderingPolicy`. Emit `nil` when the bucket no longer exists. |
| `CoreInteractor+BucketName.swift` | `BucketNameInteractor` | Validate with `BucketNamePolicy` against existing names; insert or rename. |
| `CoreInteractor+TaskEditor.swift` | `TaskEditorInteractor` | New-task context with `DefaultBucketPolicy`; validate with `TaskDraftPolicy`; create (including inline bucket), update (expired variant applies title and effort only); decide the offer with `SprintOfferPolicy`; set last used bucket. |
| `CoreInteractor+TransientBars.swift` | `TransientBarsInteractor` | Expose bars; undo by payload; accept the offer. |
| `CoreInteractor+TaskCommands.swift` (private helpers, shared by BucketDetail and TaskEditor conformances) | — | `deleteTask`, `markDone`, `addToSprint`, `deletionSummary`, `deleteBucket` implementations. One method satisfies the identical requirement in both protocols. |
| `CoreInteractor+DataChange.swift` (private helpers) | — | `recordDataChange()`: calls `transientBarManager.endBarsThatEndOnDataChange()`. `showUndo(_:)` and `showSprintOffer(_:)`: pick the window with `TransientBarTimingPolicy` and the AT state. |

Each extension stays under ~200 lines; if TaskEditor grows past that, validation mapping moves to a further private helper extension.

### 5.2 Data-change rule (BT 3.2 "Undo toasts", AC-43, AC-47)

Every interactor method that changes data, after its write succeeds and before it shows its own bar, calls `recordDataChange()`. That ends bars whose window says `endsOnDataChange` (all undo toasts while AT runs; the O-2 offer always). Reading methods, stream subscriptions, navigation and sheet presentation never reach CoreInteractor's mutating methods, so moving focus or changing screens cannot end a toast. A failed write is not a data change and ends nothing. `undo(_:)` reads its own payload first, then calls `recordDataChange()`, so tapping one Undo ends the other held toasts (APP-FLOW O-1).

### 5.3 Orchestrations

Create bucket (BT AC-1, AC-2, AC-21 to AC-23): `BucketNamePolicy.validate` with all bucket names -> `bucketManager.insert(Bucket(id: new, name: normalized, createdAt: dayManager.now()))` -> `recordDataChange()`.

Rename bucket (AC-3): same policy, excluding the bucket itself (so renaming "Work" to "work" is allowed) -> `bucketManager.rename`. Tasks are not touched; names are joined at read time, so the new name shows everywhere.

Delete bucket (AC-4, AC-33, AC-34, EX AC-32):
1. Snapshot `bucket`, `tasks(inBucket:)` (all statuses, so Done-section entries and hidden completed records go too and no orphan stays), and `wasLastUsed`.
2. `bucketManager.delete(id)`.
3. `taskManager.delete(allIDs)`. If it throws: `bucketManager.restore(bucket)` (compensation), rethrow. The user sees O-5 "Nothing was changed."
4. `recordDataChange()`; `showUndo(.deletedBucket(bucket, tasks, wasLastUsed))`.

Undo bucket deletion (AC-27, AC-33, AC-34): `bucketManager.restore(bucket)` -> `taskManager.restore(tasks)` (compensate by deleting the bucket again on failure) -> restore last used if `wasLastUsed` -> dismiss the bar. Sprint membership and Done entries come back because they are fields of the restored `Task`s. Afterwards the day evaluation helper of the Sprints/Expired TSDs runs, so a task whose deadline passed while the toast was up lands in Expired (APP-FLOW O-1 "Day change").

Create task (AC-6, AC-7, AC-9 to AC-12, AC-23, AC-24, AC-30):
1. `TaskDraftPolicy.validate(draft, today:)`. If `bucketID == nil` and `newBucketName` is given, also `BucketNamePolicy.validate`. All validation happens before any write.
2. Inline bucket: insert the bucket first; if the task insert fails, delete that bucket (compensation) so a retry with the same name is not rejected as a duplicate.
3. Build the `Task` (status `.open`, no membership, `createdAt = dayManager.now()`).
4. Origin `.mySprint`: the Sprints TSD sets membership to the active sprint before insert; no offer.
5. Otherwise `SprintOfferPolicy.decide`. If it offers, insert `deadlineDay` into `ignoredSprintOfferDays` in the same write (see 6.6).
6. `taskManager.insert` -> `bucketManager.setLastUsedBucketID(task.bucketID)` (failure here is logged, not surfaced: the task is saved) -> `recordDataChange()` -> `showSprintOffer` if decided.

Update task (AC-11, AC-13, AC-14, AC-39, AC-40, AC-44, AC-45, AC-48): load current task; if `expiredOn != nil` apply only title and effort (EX 3.6, APP-FLOW S-12 "only the title and effort are saved"); otherwise apply `TaskDraftPolicy` result. Moving bucket changes only `bucketID` (AC-13). Offer decided with the previous and new deadline. One `taskManager.update`.

Delete task (AC-15, AC-27): snapshot -> `taskManager.delete([id])` -> `recordDataChange()` -> `showUndo(.deletedTask(snapshot))`. Removing it from any sprint is implicit: membership is a field of the task.

Mark done (AC-28, AC-35, AC-36, AC-42): `SprintPlacementPolicy` on the current task; `TaskCompletionPolicy.complete(task, placement, today)`:
- `.nextSprint` -> throws `TaskActionError.markDoneNotAllowedInNextSprint` (guard; the UI never offers it).
- `.none` (including expired) -> status `.done(today)`, membership stays nil -> after save, `showUndo(.completedOutsideSprint(before:))`.
- `.thisSprint` -> status `.done(today)`, membership kept, so it shows in the Done section (Sprints TSD owns the "Marked done" toast for this case).

Undo completion outside sprint (AC-35): `taskManager.update(before)` restores it as open, unchanged (with `expiredOn` if it was expired, EX AC-41). Once the bar is gone, `bar(_:)` returns nil and `undo` throws `UndoError.noLongerAvailable`; no other path reopens a `.completed` task (AC-36).

Add to sprint (AC-38): forwarded to the Sprints TSD's orchestration with a `SprintSlot`. Accepting the O-2 offer (AC-39) calls the same with `.thisSprint` and removes the day from `ignoredSprintOfferDays` (accepted, not ignored).

---

## 6. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them. Time arrives as `today: CalendarDay`.

### 6.1 `BucketNamePolicy`
- Input: `rawName: String`, `existing: [Bucket]`, `excluding: BucketID?`.
- Output: `Result<String, BucketNameError>` (normalized name).
- Rules, in this order: trim `.whitespacesAndNewlines`; empty -> `.empty` (AC-2); `count > 40` (grapheme count after trim) -> `.tooLong(limit: 40)` (AC-23); equals "Expired" ignoring case -> `.reserved` (AC-22); equals any other bucket's name ignoring case (`compare(_, options: .caseInsensitive) == .orderedSame`, locale-independent) -> `.duplicate(existingName:)` (AC-21).
- Constants: `maxLength = 40`, `reservedName = "Expired"`.

### 6.2 `TaskDraftPolicy`
- Input: `draft: TaskDraft`, `today: CalendarDay`, `knownBucketIDs: Set<BucketID>`.
- Output: `Result<ValidatedTaskFields, TaskValidationError>`; `ValidatedTaskFields { title: String; effort: Effort; deadline: Deadline; bucketID: BucketID }`.
- Rules: title trimmed; empty -> `.titleEmpty` (AC-7); over 120 -> `.titleTooLong(limit: 120)` (AC-23); Firm or Soft with no day -> `.deadlineDateRequired` (AC-9); day before today -> `.deadlineDateInPast` (AC-24; today allowed); `.someday` always yields `Deadline.someday`, dropping any day (AC-10, AC-11); missing or unknown bucket -> `.bucketRequired` (AC-30 path supplies the bucket inline). All issues are collected, not just the first.
- Constant: `maxTitleLength = 120`.

### 6.3 `EffortPolicy` (PATTERNS 5: 1 point is about 1 hour)
- `allowedPoints: ClosedRange<Int> = 1...10`, `defaultPoints = 1`.
- `hours(for: Effort) -> Int` and `isOpenEnded(_ : Effort) -> Bool` (true for 10). ViewModels format "2h" / "10h+" from these (AC-8).

### 6.4 `DefaultBucketPolicy`
- Input: `origin: TaskEditorOrigin`, `buckets: [Bucket]` (creation order), `lastUsedBucketID: BucketID?`.
- Output: `BucketID?`.
- Rules: `.bucketDetail(id)` and `id` exists -> `id` (AC-12); else `lastUsedBucketID` if it still exists (AC-6); else first bucket in creation order (AC-41); else `nil` (AC-30). Before any task was created the result is the first bucket, which is Inbox on a fresh install.

### 6.5 `TaskOrderingPolicy`
- `bucketOrder(_ tasks: [Task]) -> [Task]`: tasks with a deadline day ascending; tasks without a deadline last; ties by `createdAt` ascending, then by `id` for determinism (AC-25). Shared with the Sprints TSD (which applies not-done before done on top).

### 6.6 `SprintOfferPolicy` (BT 3.2 "Offer to add to the current sprint")
- Input: `previousDeadline: Deadline?` (nil for a new task), `newDeadline: Deadline`, `placement: SprintPlacement` (after save), `origin: TaskEditorOrigin?`, `currentSprint: Sprint?`, `today: CalendarDay`, `ignoredDays: Set<CalendarDay>`.
- Output: `SprintOfferDecision` = `.offer(deadlineDay: CalendarDay)` | `.noOffer`.
- Offer only when all hold: origin is not `.mySprint`; `currentSprint != nil`; `placement == .none`; `newDeadline.day` exists; `today <= day <= currentSprint.lastDay` (AC-39, includes today and the last day); the day is newly set or changed, meaning `previousDeadline?.day != newDeadline.day`; `day` is not in `ignoredDays` (AC-44). Otherwise `.noOffer` (AC-40).
- Memory: when the offer is shown its day is added to `ignoredSprintOfferDays` in the same save; accepting removes it. So an offer that was shown and not accepted is never repeated for that task and day (AC-44), and a different day can be offered again (AC-45). Recording at display time, not on dismissal, means the memory survives the app being killed while the bar is up.

### 6.7 `SprintPlacementPolicy` (shared with the Sprints TSD)
- Input: `task: Task`, `currentSprint: Sprint?`.
- Output: `SprintPlacement`.
- open & membership start == current.start -> `.thisSprint`; open & membership start == current.nextSprintStart -> `.nextSprint`; done & membership start == current.start -> `.doneInThisSprint`; done otherwise -> `.completed`; open & no membership -> `.none`.

### 6.8 `TaskCompletionPolicy`
- Input: `task`, `placement`, `today`. Output: `Result<TaskCompletion, TaskActionError>` with `TaskCompletion { updated: Task; offersUndo: Bool }` (`offersUndo` true only for `.none`). Rules in 5.3 "Mark done" (AC-35, AC-42).

### 6.9 `BucketDeletionPolicy`
- Input: `bucket`, `tasks: [Task]` of that bucket, `currentSprint: Sprint?`.
- Output: `BucketDeletionSummary`: open = open and not expired; expired = open and expired; doneInSprint = placement `.doneInThisSprint` (AC-4, AC-34, EX AC-32).

### 6.10 `TransientBarTimingPolicy` (BT 3.2 "Undo toasts", APP-FLOW O-1/O-2)
- Input: `kind: TransientBarKindTag` (`.undo` | `.sprintOffer`), `assistiveTechnologyRunning: Bool`.
- Output: `TransientBarWindow`.

| kind | AT running | timeout | endsOnDataChange |
|---|---|---|---|
| undo | no | 6 s | no (a later action never ends an earlier window, AC-32) |
| undo | yes | none | yes (AC-43, AC-47) |
| sprintOffer | no | 6 s | yes |
| sprintOffer | yes | none | yes |

- Constant: `standardDuration = .seconds(6)`.

---

## 7. Feature interactor protocols (exact signatures)

All are `@MainActor`, live in `Features/<Feature>/`, and use only domain types. Streams emit the current value on subscription, then on every relevant change (tasks, buckets, sprint schedule, day change).

```swift
// Features/App/AppLaunchInteractor.swift  (used by the root view model; see 12)
@MainActor
protocol AppLaunchInteractor {
    func prepareForLaunch() async throws
}

// Features/Buckets/BucketListInteractor.swift  (S-07)
@MainActor
protocol BucketListInteractor {
    func bucketListUpdates() -> AsyncStream<BucketListSnapshot>
    func deletionSummary(for bucketID: BucketID) async throws -> BucketDeletionSummary
    func deleteBucket(_ bucketID: BucketID) async throws
}

// Features/Buckets/BucketDetailInteractor.swift  (S-08)
@MainActor
protocol BucketDetailInteractor {
    func bucketDetailUpdates(for bucketID: BucketID) -> AsyncStream<BucketDetailSnapshot?>  // nil: bucket gone
    func markDone(_ taskID: TaskID) async throws
    func deleteTask(_ taskID: TaskID) async throws
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws
    func deletionSummary(for bucketID: BucketID) async throws -> BucketDeletionSummary
    func deleteBucket(_ bucketID: BucketID) async throws
}

// Features/Buckets/BucketNameInteractor.swift  (S-09)
@MainActor
protocol BucketNameInteractor {
    func createBucket(named name: String) async throws -> Bucket        // throws BucketNameError, PersistenceError
    func renameBucket(_ bucketID: BucketID, to name: String) async throws -> Bucket
}

// Features/Tasks/TaskEditorInteractor.swift  (S-05 and its expired variant S-12)
@MainActor
protocol TaskEditorInteractor {
    func newTaskContextUpdates(origin: TaskEditorOrigin) -> AsyncStream<NewTaskContext>
    func taskEditorUpdates(for taskID: TaskID) -> AsyncStream<TaskEditorSnapshot?>  // nil: task gone
    func createTask(_ draft: TaskDraft, newBucketName: String?, origin: TaskEditorOrigin) async throws -> Task
        // throws TaskValidationError, BucketNameError (inline bucket), PersistenceError
    func updateTask(_ taskID: TaskID, with draft: TaskDraft) async throws -> Task
        // expired task: only title and effort are applied
    func markDone(_ taskID: TaskID) async throws
    func deleteTask(_ taskID: TaskID) async throws
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws
    func sendBackToBucket(_ taskID: TaskID) async throws                // behavior: Sprints TSD
    func markNotDone(_ taskID: TaskID) async throws                     // behavior: Sprints TSD
}

// Features/Suggestions/TransientBarsInteractor.swift  (app-level overlay: O-1, O-2)
@MainActor
protocol TransientBarsInteractor {
    func transientBarUpdates() -> AsyncStream<[TransientBar]>
    func undo(_ barID: TransientBarID) async throws                     // throws UndoError, PersistenceError
    func acceptSprintOffer(_ barID: TransientBarID) async throws
}
```

Builders (PATTERNS 7): `BucketListBuilder(interactor: BucketListInteractor)`, `BucketDetailBuilder(interactor: BucketDetailInteractor)`, `BucketNameBuilder(interactor: BucketNameInteractor)`, `TaskEditorBuilder(interactor: TaskEditorInteractor)`, `TransientBarsBuilder(interactor: TransientBarsInteractor)`. App passes the one `CoreInteractor` to each. The Extend content pushed inside the expired variant is built by the Expired TSD's builder, passed to `TaskEditorView` as a closure from App, so `TaskEditorViewModel` never sees another protocol.

---

## 8. ViewModels, state and display models

All `@MainActor @Observable final class`, each holding only its feature protocol. Display strings are produced in the ViewModel; Views only lay out. A shared pure mapper `TaskRowDisplayMapper` (Features/Tasks/) turns `PlacedTask` + `today` into `TaskRowDisplay`, so the "Firm" label and badges are identical in every list (AC-26); the Sprints and Expired TSDs reuse it.

```swift
struct TaskRowDisplay: Identifiable, Hashable {
    let id: TaskID
    let title: String                               // never truncated by the View
    let effortText: String                          // "2h", "10h+"
    let deadlineText: String?                       // "Thu 10 Jan"; nil for Someday
    let firmLabel: String?                          // "Firm" or nil (AC-26)
    let badgeText: String?                          // "This sprint" | "Next sprint" | nil (AC-29, AC-37)
    let canMarkDone: Bool                           // false for .nextSprint (AC-42)
    let canAddToSprint: Bool                        // true only for .none (AC-38)
    let accessibilityLabel: String                  // e.g. "Call bank, 2 hours, Firm, due Thu 10 Jan, This sprint"
}
```

### 8.1 `BucketListViewModel` (S-07)
- `state: State` = `.loading` | `.noBuckets` (copy "No buckets" / "Buckets keep your tasks organised. Every task lives in one.") | `.loaded(BucketListDisplay)`.
- `BucketListDisplay { expiredRow: ExpiredRowDisplay?; rows: [BucketRowDisplay]; firstTaskInvitation: String? }`. `ExpiredRowDisplay { countBadge: Int }` (nil when count is 0). `BucketRowDisplay { id; name; countText }` with "No tasks", "1 task", "5 tasks". `firstTaskInvitation` = "<name> is ready for your first task." when there is exactly one bucket, it has no open tasks and Expired is empty (AC-17).
- `deletionPrompt: BucketDeletionPrompt?` { bucketID; title "Delete “Work”?"; message; confirmTitle } built from `BucketDeletionSummary` using the O-4 copy rules. Set by `requestDelete(_:)`; `confirmDelete()` calls the interactor; `cancelDelete()` clears it without calling anything (AC-5).
- `alert: SaveErrorAlert?` (O-5 action variant, with retry closure).

### 8.2 `BucketDetailViewModel` (S-08)
- `title: String`; `state` = `.loading` | `.empty(message: "Nothing in Work yet")` (AC-18) | `.tasks([TaskRowDisplay])` | `.bucketGone` (View pops to S-07).
- `pullInChoice: TaskID?` drives O-3 with exactly "Add to this sprint" / "Add to next sprint" (AC-38).
- `deletionPrompt`, `alert` as in 8.1.
- Intents: `markDone(_:)`, `delete(_:)`, `choosePullIn(for:)`, `addToSprint(_:slot:)`, `requestDeleteBucket()`, `confirmDelete()`, `cancelDelete()`.

### 8.3 `BucketNameViewModel` (S-09)
- `mode: .create | .rename(BucketID)`, `name: String` (prefilled in rename), `inlineError: String?`, `isSaving: Bool`, `alert: SaveErrorAlert?`, `didFinish: Bool`.
- Error mapping: `.empty` -> "Add a name."; `.duplicate(n)` -> "You already have a bucket called “n”."; `.reserved` -> "“Expired” is used by the app. Pick another name."; `.tooLong` -> "Names can be up to 40 characters."; `PersistenceError` -> O-5 text variant. `name` is never cleared on failure (AC-20).

### 8.4 `TaskEditorViewModel` (S-05, S-12 variant)
- `mode: .new(TaskEditorOrigin) | .edit(TaskID) | .expired(TaskID)`.
- Draft fields: `title`, `effort`, `deadlineKind`, `deadlineDay`, `bucketID`, `newBucketName` (shown only when `NewTaskContext.defaultBucketID == nil`, prefilled "Inbox", AC-30).
- Display: `effortOptions: [EffortOption]` from `EffortPolicy.allowedPoints` ("1h" ... "9h", "10h+") (AC-8); `deadlineChipText` ("Someday", "Firm · Pick a date", "Firm · Thu 10 Jan"); `bucketChipText`; `calendarLowerBound: CalendarDay` (today; days before are unavailable, AC-24); `isDeadlineSectionExpanded`; `caption: String?` (new only, per origin); `isDeadlineEditable`, `isBucketEditable` (false in `.expired`); `actions: [EditorAction]` from placement (APP-FLOW S-05 item 5; no "Mark done" for `.nextSprint`, AC-42).
- Validation display: `titleMessage` ("Add a title to save." / "Titles can be up to 120 characters."), `deadlineMessage` ("Pick a date for a Firm or Soft deadline." which also expands the section / "Pick today or a later date."), `bucketNameMessage` (8.3 strings).
- `hasUnsavedChanges`, `discardPrompt: DiscardPrompt?` (O-7), `alert: SaveErrorAlert?` (O-5 text variant), `didClose`.
- Rules: choosing `.someday` sets `deadlineDay = nil` (AC-10). The draft is never cleared on a thrown error (AC-20). On `taskEditorUpdates` emitting `isExpired == true` while in `.edit`, the mode becomes `.expired` in place; `title` and `effort` keep the typed values; `deadlineKind`, `deadlineDay`, `bucketID` reset to the saved values; the deadline section collapses; focus is untouched because the same View and field stay mounted (AC-48). A `nil` snapshot (task deleted elsewhere) closes the sheet.

### 8.5 `TransientBarsViewModel` (app-level overlay)
- `toasts: [UndoToastDisplay]` (newest last; at most three visible), `collapsedCount: Int` ("2 more"), `offer: SprintOfferDisplay?`, `alert: SaveErrorAlert?`.
- `UndoToastDisplay { id; message; accessibilityAnnouncement }`: "Deleted “Call bank”", "Deleted “Work” and 5 tasks", "Marked done".
- `SprintOfferDisplay { id; message: "Due Thu 10 Jan, inside this sprint."; buttonTitle: "Add to this sprint" }`.
- Intents: `undo(_:)`, `accept(_:)`. The ViewModel holds no timers; bars disappear when the Manager's stream drops them.

---

## 9. Error handling

### 9.1 Error types (Domain/Entities)

```swift
enum BucketNameError: Error, Equatable { case empty, tooLong(limit: Int), reserved, duplicate(existingName: String) }
struct TaskValidationError: Error, Equatable { let issues: Set<TaskValidationIssue> }
enum TaskValidationIssue: Hashable { case titleEmpty, titleTooLong(limit: Int), deadlineDateRequired, deadlineDateInPast, bucketRequired }
enum TaskActionError: Error, Equatable { case taskNotFound, bucketNotFound, markDoneNotAllowedInNextSprint }
enum PersistenceError: Error, Equatable { case loadFailed, saveFailed }
enum UndoError: Error, Equatable { case noLongerAvailable }
```

### 9.2 Surfacing
- Validation errors -> inline messages (8.3, 8.4). Nothing is written.
- `PersistenceError` -> O-5 alert. "Try Again" repeats the same call with the same draft. The draft and typed text stay (BT 3.5, AC-20).
- `TaskActionError.taskNotFound` (deleted elsewhere): the row disappears via the stream; no alert.
- `UndoError.noLongerAvailable`: the toast is already gone; ignored silently.
- Stream read failures: the stream keeps the last good value and the ViewModel shows it; logged.

### 9.3 Multi-Manager writes
Bucket deletion, its undo, and task creation with an inline bucket write through two Managers. CoreInteractor orders the writes and compensates on failure (5.3), so the user sees either the full result or "Nothing was changed." If a compensation itself fails, the remaining state is a bucket-less task record, which no screen lists (3, mapping rules) and no data is lost. A cross-Manager transaction is not added in V1; if reviews find this insufficient, it needs an ADR (PATTERNS 11, Manager boundaries).

---

## 10. Testing approach (PATTERNS 10)

- Policies: table-driven unit tests, `Tests/Domain/Policies/`.
- CoreInteractor extensions: unit tests with `FakeTaskManager`, `FakeBucketManager`, `FakeSprintManager`, `FakeTransientBarManager`, `FakeDayManager` (`Tests/Fakes/`).
- ViewModels: unit tests with `FakeBucketListInteractor`, `FakeBucketDetailInteractor`, `FakeBucketNameInteractor`, `FakeTaskEditorInteractor`, `FakeTransientBarsInteractor`.
- Managers: integration tests on in-memory SwiftData; relaunch tests use an on-disk store in a temporary directory, recreating the container. `DefaultTransientBarManager` tests use `FakeClockService` (manual time advance) and `FakeAccessibilityService`.
- XCUITest: launched with a launch argument that makes App inject an in-memory store, a fixed `ClockService` date and a fixed accessibility state. Covers the three PATTERNS flows plus the flows marked UI below.

---

## 11. Acceptance criteria coverage

| AC | Type(s) that implement it | Test(s) that cover it |
|---|---|---|
| AC-1 | `BucketNamePolicy`, `CoreInteractor+BucketName`, `BucketManager` (creation order) | `CoreInteractorBucketNameTests.test_createBucket_validName_insertsNormalizedName`; `SwiftDataBucketManagerTests.test_buckets_areInCreationOrder`; UI `BucketsUITests.test_createBucket_appearsLast` |
| AC-2 | `BucketNamePolicy` (.empty), `BucketNameViewModel` | `BucketNamePolicyTests` rows "", "   "; `BucketNameViewModelTests.test_save_emptyName_showsAddAName_keepsText` |
| AC-3 | `CoreInteractor+BucketName.renameBucket`, name join in snapshots | `CoreInteractorBucketNameTests.test_rename_updatesName_tasksUntouched`; `CoreInteractorBucketListTests.test_snapshot_reflectsRenamedBucket` |
| AC-4 | `CoreInteractor+TaskCommands.deleteBucket`, `BucketDeletionPolicy` | `CoreInteractorBucketDeletionTests.test_deleteBucket_removesOpenSprintAndExpiredTasks_showsUndo`; `BucketDeletionPolicyTests` |
| AC-5 | `BucketListViewModel` / `BucketDetailViewModel` `cancelDelete` | `BucketListViewModelTests.test_cancelDelete_callsNothing`; `BucketDetailViewModelTests.test_cancelDelete_callsNothing` |
| AC-6 | `DefaultBucketPolicy`, `EffortPolicy.defaultPoints`, `TaskEditorViewModel` | `DefaultBucketPolicyTests`; `TaskEditorViewModelTests.test_newTask_defaults_1h_someday_defaultBucket`; `CoreInteractorTaskEditorTests.test_createTask_titleOnly_savesDefaults`; UI `TasksUITests.test_addTaskWithEffort` |
| AC-7 | `TaskDraftPolicy` (.titleEmpty), `TaskEditorViewModel` | `TaskDraftPolicyTests` rows "", "  "; `TaskEditorViewModelTests.test_save_emptyTitle_showsMessage_noCall` |
| AC-8 | `Effort`, `EffortPolicy`, `TaskEditorViewModel.effortOptions` | `EffortTests.test_init_rejectsOutside1to10`; `TaskEditorViewModelTests.test_effortOptions_1hTo9h_and10hPlus` |
| AC-9 | `TaskDraftPolicy` (.deadlineDateRequired) | `TaskDraftPolicyTests` rows firm/soft without day; `TaskEditorViewModelTests.test_save_firmWithoutDate_expandsCalendar` |
| AC-10 | `TaskDraftPolicy`, `TaskEditorViewModel.selectDeadlineKind` | `TaskDraftPolicyTests.someday_dropsDay`; `TaskEditorViewModelTests.test_selectSomeday_clearsDay` |
| AC-11 | `CoreInteractor+TaskEditor.updateTask` | `CoreInteractorTaskEditorTests.test_update_firmToSomeday_removesDate`; `SwiftDataTaskManagerTests.test_update_somedayStoresNilDayKey` |
| AC-12 | `DefaultBucketPolicy` (.bucketDetail), bucket chip | `DefaultBucketPolicyTests.bucketDetailOrigin`; `TaskEditorViewModelTests.test_fromBucketDetail_preselects_andCanChange` |
| AC-13 | `CoreInteractor+TaskEditor.updateTask` | `CoreInteractorTaskEditorTests.test_moveBucket_changesOnlyBucketID`; `CoreInteractorBucketDetailTests.test_movedTask_appearsInNewBucketOnly` |
| AC-14 | `CoreInteractor+TaskEditor.updateTask`, `SwiftDataTaskManager` | `CoreInteractorTaskEditorTests.test_update_appliesAllFields`; `SwiftDataTaskManagerTests.test_update_survivesContainerRecreation` |
| AC-15 | `CoreInteractor+TaskCommands.deleteTask`, `TaskEditorViewModel`, `BucketDetailViewModel` | `CoreInteractorTaskCommandsTests.test_deleteTask_removesFromSprint_showsUndo`; `BucketDetailViewModelTests.test_delete_noPrompt_callsInteractor` |
| AC-16 | No network dependency in any type (review check: no `URLSession`/`Network` import) | Manager integration suites and UI `BucketsUITests` exercise every listed action with no network entitlement or client in the target; review checklist confirms no networking import |
| AC-17 | `CoreInteractor+AppLaunch.prepareForLaunch`, `BucketManager.seedInboxIfNeeded`, `BucketListViewModel.firstTaskInvitation` | `CoreInteractorAppLaunchTests.test_firstLaunch_seedsInbox`; `BucketListViewModelTests.test_singleEmptyBucket_showsInvitation`; UI `LaunchUITests.test_firstLaunch_showsInbox` |
| AC-18 | `BucketDetailViewModel` `.empty` | `BucketDetailViewModelTests.test_noTasks_showsEmptyState` |
| AC-19 | `SwiftDataBucketManager`, `SwiftDataTaskManager`, `PersistenceService` | `SwiftDataBucketManagerTests.test_buckets_surviveContainerRecreation`; `SwiftDataTaskManagerTests.test_tasks_surviveContainerRecreation` |
| AC-20 | ViewModels keep drafts; Manager rollback | `TaskEditorViewModelTests.test_saveFails_showsAlert_keepsDraft_retrySucceeds`; `BucketNameViewModelTests.test_saveFails_keepsName`; `SwiftDataTaskManagerTests.test_failedSave_rollsBack` |
| AC-21 | `BucketNamePolicy` (.duplicate) | `BucketNamePolicyTests` rows "work", " WORK " vs "Work"; rename-to-self allowed |
| AC-22 | `BucketNamePolicy` (.reserved) | `BucketNamePolicyTests` rows "Expired", "expired", " EXPIRED " |
| AC-23 | `BucketNamePolicy` (.tooLong 40), `TaskDraftPolicy` (.titleTooLong 120) | `BucketNamePolicyTests` 40 ok / 41 rejected; `TaskDraftPolicyTests` 120 ok / 121 rejected |
| AC-24 | `TaskDraftPolicy` (.deadlineDateInPast), `TaskEditorViewModel.calendarLowerBound` | `TaskDraftPolicyTests` yesterday rejected / today accepted; `TaskEditorViewModelTests.test_calendarLowerBound_isToday` |
| AC-25 | `TaskOrderingPolicy` | `TaskOrderingPolicyTests` (soonest first, none last, then createdAt) |
| AC-26 | `TaskRowDisplayMapper`, `TaskEditorViewModel.deadlineChipText` | `TaskRowDisplayMapperTests.test_firm_hasFirmLabel_soft_hasNone` |
| AC-27 | `CoreInteractor+TransientBars.undo` | `CoreInteractorTransientBarsTests.test_undoDeletedTask_restores`; `.test_undoDeletedBucket_restoresBucketAndTasks` |
| AC-28 | `TaskCompletionPolicy`, `CoreInteractor+BucketDetail` filter | `TaskCompletionPolicyTests`; `CoreInteractorBucketDetailTests.test_doneTask_leavesBucket` |
| AC-29 | `SprintPlacementPolicy`, `TaskRowDisplayMapper.badgeText` | `SprintPlacementPolicyTests`; `TaskRowDisplayMapperTests.test_thisSprint_badge` |
| AC-30 | `DefaultBucketPolicy` (nil), `CoreInteractor+TaskEditor.createTask(newBucketName:)`, `TaskEditorViewModel` | `CoreInteractorTaskEditorTests.test_noBuckets_createsBucketThenTask`; `.test_inlineBucket_taskInsertFails_bucketRemoved`; `TaskEditorViewModelTests.test_noBucket_showsInlineField_prefilledInbox` |
| AC-31 | `BucketManager.seedInboxIfNeeded` (`inboxSeeded` flag) | `SwiftDataBucketManagerTests.test_seed_onlyOnce_evenAfterInboxDeleted`; `CoreInteractorAppLaunchTests.test_relaunchAfterInboxDeleted_noSeed` |
| AC-32 | `TransientBarTimingPolicy`, `DefaultTransientBarManager` | `TransientBarTimingPolicyTests` (undo, no AT = 6 s, not ending on change); `DefaultTransientBarManagerTests.test_undoBar_removedAfter6s_withFakeClock`; `.test_laterBar_doesNotEndEarlier`; `CoreInteractorTransientBarsTests.test_undoAfterExpiry_throwsNoLongerAvailable_deletionStays` |
| AC-33 | `UndoPayload.deletedBucket` holds tasks with `sprintMembership` | `CoreInteractorTransientBarsTests.test_undoBucket_restoresSprintMembership` |
| AC-34 | `BucketDeletionPolicy.doneInSprintCount`, deletion of all bucket task records | `CoreInteractorBucketDeletionTests.test_deleteBucket_removesDoneSectionTasks_undoRestoresThem`; `BucketListViewModelTests.test_prompt_mentionsDoneSection` |
| AC-35 | `TaskCompletionPolicy` (`offersUndo`), `UndoPayload.completedOutsideSprint` | `CoreInteractorTaskCommandsTests.test_markDone_noSprint_showsUndo_noDoneEntry`; `CoreInteractorTransientBarsTests.test_undoCompletion_restoresOpen` |
| AC-36 | `SprintPlacementPolicy` (.completed) filtered from every snapshot; `UndoError` | `SprintPlacementPolicyTests.doneWithoutMembership_isCompleted`; `CoreInteractorBucketListTests.test_completedTask_notCounted`; `CoreInteractorTransientBarsTests.test_undoAfterExpiry_throwsNoLongerAvailable` |
| AC-37 | `SprintPlacementPolicy`, `TaskRowDisplayMapper` | `TaskRowDisplayMapperTests.test_badges_thisSprint_nextSprint_carriedOrNot` |
| AC-38 | `SprintSlot`, `BucketDetailViewModel.pullInChoice`, `TaskEditorViewModel.actions` | `BucketDetailViewModelTests.test_pullInChoice_offersExactlyTwo_forwardsSlot`; `TaskRowDisplayMapperTests.test_canAddToSprint_onlyWhenNone` |
| AC-39 | `SprintOfferPolicy`, `CoreInteractor+TaskEditor`, `acceptSprintOffer` | `SprintOfferPolicyTests` (new task with today, last day, mid-sprint); `CoreInteractorTaskEditorTests.test_save_deadlineInSprint_showsOffer`; `CoreInteractorTransientBarsTests.test_acceptOffer_addsToThisSprint`; `.test_offerTimesOut_taskStaysInBucket` |
| AC-40 | `SprintOfferPolicy` (.noOffer) | `SprintOfferPolicyTests` rows: someday, after last day, placement this/next sprint, origin mySprint, no sprint |
| AC-41 | `DefaultBucketPolicy`, `BucketCatalogStateRecord.lastUsedBucketID` | `DefaultBucketPolicyTests.lastUsedDeleted_fallsBackToFirstInCreationOrder`; `CoreInteractorTaskEditorTests.test_newTaskContext_afterLastUsedDeleted` |
| AC-42 | `TaskCompletionPolicy` (guard), `TaskRowDisplayMapper.canMarkDone`, `TaskEditorViewModel.actions` | `TaskCompletionPolicyTests.nextSprint_isRejected`; `TaskRowDisplayMapperTests.test_nextSprint_cannotMarkDone`; `TaskEditorViewModelTests.test_nextSprintTask_hasNoMarkDone`; becoming active: Sprints TSD rollover tests |
| AC-43 | `TransientBarTimingPolicy`, `recordDataChange()`, `AccessibilityService` | `TransientBarTimingPolicyTests` (AT = no timeout, ends on change); `DefaultTransientBarManagerTests.test_withAT_barOutlives6s`; `CoreInteractorDataChangeTests.test_withAT_nextMutation_endsToasts`; `.test_undoWithAT_restores` |
| AC-44 | `SprintOfferPolicy` (`ignoredDays`), offer memory write | `SprintOfferPolicyTests.ignoredDay_noOffer`; `CoreInteractorTaskEditorTests.test_resaveSameDeadline_noSecondOffer` |
| AC-45 | `SprintOfferPolicy` (different day) | `SprintOfferPolicyTests.changedToOtherDayInSprint_offers`; `CoreInteractorTaskEditorTests.test_changeDeadlineAfterIgnore_offersAgain` |
| AC-46 | `TaskEditorInteractor.markNotDone` (signature here; behavior Sprints TSD), `SprintPlacementPolicy` (.doneInThisSprint) | `SprintPlacementPolicyTests.doneInCurrentSprint`; checkmark vs row tap: Sprints TSD (`MySprintViewModelTests`) |
| AC-47 | 5.2 data-change rule: only mutating interactor methods call `recordDataChange()` | `CoreInteractorDataChangeTests.test_withAT_readsAndSubscriptions_doNotEndToasts`; `.test_withAT_failedWrite_doesNotEndToasts`; `TransientBarsViewModelTests.test_toastStaysWhenOtherScreensSubscribe` |
| AC-48 | `TaskEditorViewModel` mode switch on `TaskEditorSnapshot.isExpired`; `updateTask` expired variant | `TaskEditorViewModelTests.test_taskExpiresWhileEditing_switchesInPlace_keepsTitleAndEffort`; `CoreInteractorTaskEditorTests.test_updateExpiredTask_appliesOnlyTitleAndEffort` |

---

## 12. Fit with PATTERNS.md and open points

Fit:
- Layers, one feature protocol per screen, conformance in `CoreInteractor+<Feature>.swift`, CoreInteractor.swift holds only stored managers and `init`, shared logic in private helper extensions: as in PATTERNS 1 to 3.
- Three model kinds kept apart; no `@Query`; persistence CloudKit-compatible (PATTERNS 4).
- No Manager calls another; cross-Manager steps are orchestrated in CoreInteractor (9.3).
- Policies pure, time passed in (PATTERNS 5). The "Add to this sprint?" offer is produced by a Policy and surfaced through CoreInteractor, as PATTERNS 5 asks for V1 suggestions.
- New Services `AccessibilityService` and Manager `TransientBarManager` follow PATTERNS 2 and 9 naming; no third-party dependency.
- Placement: the overlay sits in `Features/Suggestions/` because it hosts the O-2 suggestion; `AppLaunchInteractor` sits in `Features/App/` beside the root view. If the reviewer prefers different folders, this is a file move, not a design change.

Interpretations the product owner may want to confirm (no FSD text changed):
1. "Deadline newly set or changed" means the deadline date changed (or a date was set where there was none). Changing only Firm to Soft on the same date does not trigger the offer.
2. A task title is trimmed of leading and trailing spaces; a whitespace-only title counts as empty (AC-7), as for bucket names.
3. "Last used bucket" is the bucket of the most recently created task. Moving a task to another bucket does not change it.
4. The "ignored" memory is per task and per date: a date that was offered and not accepted is never offered again for that task, even if the deadline later moves away and back.
