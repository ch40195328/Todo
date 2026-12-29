Status: Draft

# TSD: Buckets and Tasks

Sources: `docs/fsd/buckets-and-tasks.md` (Approved, "BT", AC-1 to AC-51), `docs/arch/PATTERNS.md` (law), `docs/design/ux/APP-FLOW.md` (Approved; screens S-05, S-07, S-08, S-09, S-12 and overlays O-1 to O-7), `docs/DECISIONS.md` (in particular the 2026-12-28 entries "UX specs: choices DP, DS, PL-D, SC-D, DX", "FSD changes from the UX specs and TSDs" and "Technical points accepted"). Changes proposed to this TSD by the Draft TSDs `docs/tsd/sprints.md` ("SP TSD", section 12), `docs/tsd/sprint-planning.md` ("PL TSD", section 13), `docs/tsd/sprint-check.md` ("SC TSD", section 13) and `docs/tsd/expired-bucket.md` ("EX TSD", section 13) are applied here; section 12 traces each one. Read for consistency only: `docs/fsd/sprints.md` ("SP"), `docs/fsd/expired-bucket.md` ("EX"), `docs/fsd/sprint-planning.md` ("PL"), `docs/design/ux/buckets-and-tasks.md` ("BT UX doc").

This document says how V1 feature 1 is built. It defines the shared entities `Task`, `Bucket` and `CalendarDay`, the transient bar (undo toast and offer) machinery, and the task row mapper every list uses. Fields owned by other features are named here so each entity is complete, and marked with the TSD that owns their rules.

No ADR was needed: everything below fits PATTERNS.md (section 13).

---

## 1. Scope

In scope: creating, renaming and deleting buckets (including case-only rename); the Inbox seed; creating, editing, moving, completing and deleting tasks from My Buckets and the Task editor; title trimming; default bucket; validation and length counters; ordering; sprint badges; "Add to sprint" entry points; the "Add to this sprint?" offer; every undo toast, its timing, its undo and its invalidation (including bucket deletion ending the pending undo toasts of its tasks); the transient bar overlay; save errors; the store failing to open at launch (the error side); the Task editor action set per placement and its switch in place when its task expires.

Owned by other TSDs and only called from here:
- SP TSD: what "Add to this sprint" / "Add to next sprint" / "Send back to bucket" / "Mark not done" do (`SprintMembershipPolicy`), rollover and carrying, `SprintWindowPolicy`, `SprintManager` and `DayManager` definitions, `evaluateDay()` / `ensureDayEvaluated()` / `currentSchedule()`, task creation from My Sprint landing in the sprint, the root route and the "Can't open your tasks" alert screen.
- EX TSD: setting `Task.expiredOn` (`ExpiryPolicy`), the Expired list, Extend, the expired details display.
- PL TSD: `PlanningMemory` rules and the undo behaviour of accepted and skipped suggestions.
- SC TSD: `carriedCount` rules, the card.

---

## 2. Domain entities (Domain/Entities, Foundation only)

All are `struct` or `enum`, `Sendable`, `Hashable`. No SwiftUI, SwiftData or UIKit import.

```swift
struct TaskID: Hashable, Sendable { let rawValue: UUID }
struct BucketID: Hashable, Sendable { let rawValue: UUID }

/// A local calendar date with no time of day (BT 3.2 "date-only, local time zone").
struct CalendarDay: Hashable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int
    init(year: Int, month: Int, day: Int)
    init(date: Date, calendar: Calendar)           // Gregorian components in calendar.timeZone; the only Date entry point
    func adding(days: Int) -> CalendarDay          // pure civil-day arithmetic, no Calendar (SP TSD 12.2)
    func days(to other: CalendarDay) -> Int        // whole days from self to other; negative when other is earlier
}

struct Effort: Hashable, Sendable {
    let points: Int                                // 1 point is about 1 hour
    init?(points: Int)                             // nil outside allowedPoints
    static let allowedPoints: ClosedRange<Int> = 1...10
    static let openEndedPoints = 10                // shown "10h+"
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

/// A task belongs to at most one sprint (SP 3.4). Rules: SP TSD; carriedCount rules: SC TSD 7.5.
struct SprintMembership: Hashable, Sendable {
    let sprintStart: CalendarDay                   // identifies the sprint (sprints are back to back)
    var carriedCount: Int
}

/// Planning decisions per planned sprint (PL TSD 2). Not a user-visible attribute.
struct PlanningMemory: Hashable, Sendable {
    var skipped: Set<CalendarDay>
    var accepted: Set<CalendarDay>
    static let empty: PlanningMemory
}

struct Task: Identifiable, Hashable, Sendable {
    let id: TaskID
    var title: String                              // stored trimmed, 1...maxTitleLength characters (AC-49)
    var effort: Effort
    var deadline: Deadline
    var bucketID: BucketID
    var status: TaskStatus
    var sprintMembership: SprintMembership?        // SP TSD
    var expiredOn: CalendarDay?                    // EX TSD 2.1; non-nil with status .open means "in Expired"
    var ignoredSprintOfferDays: Set<CalendarDay>   // "Add to this sprint?" memory (6.6)
    var planningMemory: PlanningMemory             // PL TSD; .empty on creation
    let createdAt: Date
    static let maxTitleLength = 120
}

struct Bucket: Identifiable, Hashable, Sendable {
    let id: BucketID
    var name: String                               // trimmed, 1...maxNameLength characters, unique ignoring case
    let createdAt: Date
    static let maxNameLength = 40
    static let reservedName = "Expired"
    static let inboxName = "Inbox"
}

/// Full definition and rules in the SP TSD.
struct Sprint: Hashable, Sendable {
    let start: CalendarDay
    let length: SprintLength                       // SP TSD; the length in force when this sprint began
    let lastDay: CalendarDay                       // inclusive (SP 3.3)
    let nextSprintStart: CalendarDay               // lastDay + 1
}
```

The limits live on the entities so that Policies and ViewModels read the same constant without a ViewModel calling a Policy (PATTERNS 5: only CoreInteractor calls Policies).

`CalendarDay` arithmetic is a pure Gregorian day count, so daylight saving and time zone changes never move a deadline or a sprint date. `CalendarDayTests` cover month, year and leap-day boundaries.

Derived read models (Domain/Entities, built by CoreInteractor, used in feature protocols):

```swift
/// Where a task sits relative to the current sprint. Computed by SprintPlacementPolicy.
enum SprintPlacement: Hashable, Sendable {
    case none                  // open, in no sprint (expired tasks included)
    case thisSprint            // open, in the active sprint
    case nextSprint            // open, in the Next sprint section
    case doneInThisSprint      // done, shown in the Done section
    case completed             // done outside a sprint, or done in a past sprint: never listed (AC-36)
}

enum SprintSlot: Hashable, Sendable { case thisSprint, nextSprint }   // the two pull-in choices (AC-38)

struct PlacedTask: Hashable, Sendable {
    let task: Task
    let placement: SprintPlacement
    let bucketName: String
}

struct BucketSummary: Hashable, Sendable {
    let bucket: Bucket
    let openTaskCount: Int     // open, not in Expired, including tasks in a sprint (APP-FLOW S-07)
}

struct BucketListSnapshot: Hashable, Sendable {
    let expiredTaskCount: Int  // EX TSD expiredItems(...).count; 0 hides the Expired row
    let buckets: [BucketSummary]                   // creation order
}

struct BucketDetailSnapshot: Hashable, Sendable {
    let bucket: Bucket
    let tasks: [PlacedTask]                        // open, not in Expired, ordered by TaskOrderingPolicy.bucketOrder
}

struct BucketDeletionSummary: Hashable, Sendable {
    let bucketName: String
    let openTaskCount: Int                         // open, not in Expired
    let expiredTaskCount: Int
    let doneInSprintCount: Int                     // Done-section entries that will leave (AC-34)
    var deletedTaskCount: Int { openTaskCount + expiredTaskCount }
}

enum TaskEditorOrigin: Hashable, Sendable {
    case mySprint                                  // SP TSD: lands in the active sprint, no offer
    case myBuckets
    case bucketDetail(BucketID)
}

struct TaskDraft: Hashable, Sendable {
    var title: String                              // raw, as typed; trimmed by TaskDraftPolicy
    var effort: Effort
    var deadlineKind: DeadlineKind
    var deadlineDay: CalendarDay?                  // may be nil while editing; validated on save
    var bucketID: BucketID?                        // nil only when no bucket exists (inline bucket)
}

struct NewTaskContext: Hashable, Sendable {
    let today: CalendarDay
    let buckets: [Bucket]                          // creation order, for the bucket chip menu
    let defaultBucketID: BucketID?                 // nil means "ask for a bucket inline" (AC-30)
}

struct TaskEditorSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let placedTask: PlacedTask
    let isExpired: Bool                            // ExpiryPolicy.isInExpired (EX TSD 6.3)
    let overdue: OverdueAge?                       // EX TSD type; non-nil exactly when isExpired
    let buckets: [Bucket]
}
```

Transient bar types (Domain/Entities):

```swift
struct TransientBarID: Hashable, Sendable { let rawValue: UUID }

struct TransientBar: Identifiable, Hashable, Sendable {
    let id: TransientBarID
    let kind: Kind
    enum Kind: Hashable, Sendable {
        case undo(UndoPayload)                                                     // O-1
        case sprintOffer(taskID: TaskID, deadlineDay: CalendarDay, context: SprintOfferContext)  // O-2
        case extendConfirmation(bucketName: String, deadline: Deadline)            // O-6, EX TSD
        var tag: TransientBarKindTag { get }
    }
}

enum TransientBarKindTag: Hashable, Sendable { case undo, sprintOffer, extendConfirmation }

enum SprintOfferContext: Hashable, Sendable {
    case taskEditor
    case extend(bucketName: String)                // EX TSD
}

/// Snapshots needed to restore. Every undo toast of the app is one case here.
enum UndoPayload: Hashable, Sendable {
    case deletedTask(Task)
    case deletedBucket(Bucket, tasks: [Task], wasLastUsed: Bool)
    case completedOutsideSprint(before: Task)
    case acceptedSuggestion(taskID: TaskID, plannedSprintStart: CalendarDay, slot: SprintSlot)  // PL TSD
    case skippedSuggestion(taskID: TaskID, plannedSprintStart: CalendarDay)                    // PL TSD (decision 2026-12-28)
}

struct TransientBarWindow: Hashable, Sendable {
    let timeout: Duration?                         // nil = no timeout
    let endsOnDataChange: Bool
}
```

There is no "Marked done" toast for a task in the active sprint and no toast after "Send back to bucket" (SP TSD 12.9; DECISIONS 2026-12-28). The only "Marked done" toast is `.completedOutsideSprint`.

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
    var inboxSeeded: Bool = false                  // AC-31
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
    var sprintStartDayKey: Int? = nil              // SP TSD
    var carriedCount: Int = 0                      // SC TSD
    var expiredDayKey: Int? = nil                  // EX TSD
    var ignoredSprintOfferDayKeys: [Int] = []
    var planningSkippedDayKeys: [Int] = []         // PL TSD
    var planningAcceptedDayKeys: [Int] = []        // PL TSD
    var createdAt: Date = Date.distantPast
}
```

Mapping rules (in the Managers):
- `CalendarDay` <-> `Int` as `year * 10000 + month * 100 + day`. No `Date` is stored for deadlines, so time zone changes never move a deadline.
- A record that fails to map (unknown `deadlineKindRaw`, effort outside `Effort.allowedPoints`, missing `bucketID`) is skipped and logged, never crashes the app. A day key in a list that fails to map is dropped and logged.
- `sprintStartDayKey == nil` <-> `sprintMembership == nil`; writing a nil membership also writes `carriedCount = 0` (SP TSD 3).
- `expiredDayKey` on a Someday task maps to `expiredOn = nil` and is logged (EX TSD 3); no code path writes it.
- `planningSkippedDayKeys` / `planningAcceptedDayKeys` <-> `PlanningMemory` sets by the day-key rule. New records get empty lists.
- A task whose `bucketID` matches no bucket is not listed anywhere (defensive; see 9.3).

---

## 4. Services and Managers

### 4.1 Services (Data/Services)

| Service | Shape | Used by |
|---|---|---|
| `PersistenceService` | `func container() throws -> ModelContainer`: opens the store on first call (on disk in the app, in memory in tests) and caches it on success; a failure throws `PersistenceError.loadFailed` and the next call tries again. It never deletes or replaces a store it cannot open. | All SwiftData Managers |
| `ClockService` | `func now() -> Date`, `var calendar: Calendar { get }` (current, autoupdating time zone), `func sleep(for: Duration) async throws` | `DefaultTransientBarManager`, `DefaultDayManager` |
| `TimeChangeService` | SP TSD 4.1 | `DefaultDayManager` |
| `AccessibilityService` | `@MainActor func isAssistiveTechnologyRunning() -> Bool` (VoiceOver or Switch Control), `func assistiveTechnologyChanges() -> AsyncStream<Bool>` | `DefaultTransientBarManager` |

No network service exists in this feature (AC-16, 3.4).

### 4.2 Managers (Data/Managers)

All protocols are `Sendable`. Each SwiftData implementation is an actor that obtains the container from `PersistenceService.container()` on first use and keeps a `@ModelActor` store built from it, so the app's object graph can be built at launch even when the store cannot be opened, and "Try Again" (SP AC-66) just calls again. A failed open throws `PersistenceError.loadFailed`. A failed `save()` calls `modelContext.rollback()` before throwing `PersistenceError.saveFailed`, so a retry never double-inserts. Each write method saves once, so each call is atomic within its Manager. No Manager calls another.

```swift
protocol BucketManager: Sendable {                 // SwiftDataBucketManager
    func buckets() async throws -> [Bucket]        // creation order
    func bucketUpdates() -> AsyncStream<[Bucket]>  // emits current value, then after every write
    func insert(_ bucket: Bucket) async throws
    func rename(_ id: BucketID, to name: String) async throws
    func delete(_ id: BucketID) async throws
    func restore(_ bucket: Bucket) async throws    // upsert with the same id and createdAt; idempotent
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
    func update(_ tasks: [Task]) async throws      // SP TSD 4.4; one save, all or none
    func replaceIfUnchanged(_ replacements: [TaskReplacement]) async throws -> Set<TaskID>   // SP TSD 4.4
    func delete(_ ids: [TaskID]) async throws      // one save
    func restore(_ tasks: [Task]) async throws     // one save; upsert with the same ids and createdAt; idempotent
}

struct TaskReplacement: Hashable, Sendable { let expected: Task; let updated: Task }   // SP TSD 4.4

protocol SprintManager: Sendable { /* SP TSD 4.3, SC TSD 5 */ }
protocol DayManager: Sendable { /* SP TSD 4.2, EX TSD 4: now(), today(), dayUpdates(), appDidBecomeActive(), evaluation issue */ }

/// In-memory state of the app-level overlay: undo toasts (O-1), the "Add to this sprint?" bar (O-2)
/// and the extend confirmation (O-6).
protocol TransientBarManager: Sendable {           // DefaultTransientBarManager (actor)
    func show(_ bar: TransientBar, window: TransientBarWindow) async
    func bar(_ id: TransientBarID) async -> TransientBar?          // peek, nil when gone
    func bars() async -> [TransientBar]                            // all live bars, oldest first
    func dismiss(_ ids: [TransientBarID]) async                    // unknown ids are ignored
    func endBarsThatEndOnDataChange() async
    func barUpdates() -> AsyncStream<[TransientBar]>              // oldest first
    func isAssistiveTechnologyRunning() async -> Bool             // via AccessibilityService
}
```

`restore` is an upsert so that a repeated undo (a double tap racing its own dismissal) restores once and never fails on a duplicate id.

`DefaultTransientBarManager` starts one sleep per bar with a timeout (`ClockService.sleep`) and removes the bar when it fires. It keeps no other logic: which bars to end is decided in CoreInteractor (6.11). Bars are not persisted; if the app is terminated, the action stays (BT 3.2 "the action stays").

---

## 5. CoreInteractor

`CoreInteractor.swift` holds `taskManager`, `bucketManager`, `sprintManager`, `transientBarManager` and `dayManager`, and `init` only (PATTERNS 3). CoreInteractor never calls a Service directly (PATTERNS 2).

Today is always `dayManager.today()` and is passed into Policies (PATTERNS 5).

### 5.1 Extensions

| File | Conforms to | Responsibilities |
|---|---|---|
| `CoreInteractor+AppLaunch.swift` | `AppLaunchInteractor` | Seed Inbox once (BT 3.1, AC-17, AC-31). Surfaces `PersistenceError.loadFailed` when the store cannot open (5.6). SP, SC and EX TSDs add the day evaluation, route, foreground, card recorder and evaluation-issue members here. |
| `CoreInteractor+BucketList.swift` | `BucketListInteractor` | Combine bucket, task, schedule and day streams into `BucketListSnapshot`: open tasks per bucket; `expiredTaskCount` through the EX TSD helper `expiredItems(...)`. |
| `CoreInteractor+BucketDetail.swift` | `BucketDetailInteractor` | Build `BucketDetailSnapshot`: open and not `ExpiryPolicy.isInExpired`; place with `SprintPlacementPolicy`; order with `TaskOrderingPolicy.bucketOrder`. Emit `nil` when the bucket no longer exists. |
| `CoreInteractor+BucketName.swift` | `BucketNameInteractor` | Validate with `BucketNamePolicy`; insert or rename; end a pending bucket-deletion undo whose name is now taken (5.5). |
| `CoreInteractor+TaskEditor.swift` | `TaskEditorInteractor` | New-task context with `DefaultBucketPolicy`; validate with `TaskDraftPolicy`; create (including inline bucket) and update (expired variant: title and effort only); decide the offer with `SprintOfferPolicy`; set last used bucket; editor snapshot with `overdue`. |
| `CoreInteractor+TransientBars.swift` | `TransientBarsInteractor` | Expose bars; `undo` by payload (5.4); accept the offer. |
| `CoreInteractor+TaskCommands.swift` (shared, non-private methods) | — | `deleteTask`, `markDone`, `deletionSummary`, `deleteBucket`. One method satisfies the identical requirement in every protocol that declares it (`BucketDetailInteractor`, `TaskEditorInteractor`, `MySprintInteractor`, `ExpiredListInteractor`). `addToSprint`, `sendBackToBucket`, `markNotDone` are in the SP TSD's `+SprintCommands`. |
| `CoreInteractor+DataChange.swift` (private helpers) | — | `recordDataChange()`; `showUndo(_:)`, `showSprintOffer(_:)` and the EX TSD's `showExtendConfirmation(...)`: pick the window with `TransientBarTimingPolicy` and the AT state; `endBars(_ ids:)`. |
| `CoreInteractor+Undo.swift` (private helpers) | — | The restore of each BT payload, the restore guards, the post-restore `evaluateDay()` (5.4). Keeps `+TransientBars` under ~200 lines. |

Each extension stays under ~200 lines; if TaskEditor grows past that, validation mapping moves to a further private helper extension.

### 5.2 Data-change rule (BT 3.2 "Undo toasts", AC-43, AC-47)

Every interactor method that changes task, bucket or sprint data (the sprint length included) calls `recordDataChange()` after its write succeeds and before it shows its own bar. That ends bars whose window says `endsOnDataChange` (all undo toasts while AT runs; the O-2 offer and the O-6 confirmation always).

Not data changes, so they never call it: reads, stream subscriptions, navigation, sheet presentation and dismissal, the day evaluation (SP TSD 5.2), card memory writes ("Not now", closing the wrap-up flow, the card recorder; SC TSD 6.2), and closing planning. Moving VoiceOver focus or changing screens therefore cannot end a toast. A failed write is not a data change and ends nothing.

`undo(_:)` is a data change (APP-FLOW O-1 "using another undo"): after its restore succeeds it calls `recordDataChange()`, so tapping one Undo ends the other held toasts.

### 5.3 Orchestrations

**Create bucket** (AC-1, AC-2, AC-21 to AC-23): `BucketNamePolicy.validate(rawName, existing: all, excluding: nil)` -> `bucketManager.insert(Bucket(id: new, name: normalized, createdAt: dayManager.now()))` -> end a pending bucket-deletion undo with that name (5.5) -> `recordDataChange()`. The user stays on S-07 (DP-1, section 8.1).

**Rename bucket** (AC-3, AC-50): `BucketNamePolicy.validate(rawName, existing: all, excluding: id)`.
- The normalized name equals the current name exactly: return the bucket, no write, not a data change.
- Otherwise, including a change of letter case only ("work" to "Work"): `bucketManager.rename` -> end a pending bucket-deletion undo with that name (5.5) -> `recordDataChange()`.
- Tasks are not touched; names are joined at read time, so the new name shows everywhere.

**Delete bucket** (AC-4, AC-33, AC-34, AC-51, EX AC-32, EX AC-50):
1. Snapshot `bucket`, `tasks(inBucket:)` (all statuses, so Done-section entries and hidden completed records go too and no orphan stays), and `wasLastUsed`.
2. `bucketManager.delete(id)`.
3. `taskManager.delete(allIDs)`. If it throws: `bucketManager.restore(bucket)` (compensation), rethrow. The user sees O-5 "Nothing was changed." Nothing else has happened, so no bar is ended.
4. `endBars(UndoInvalidationPolicy.barsEndedByBucketDeletion(bars: transientBarManager.bars(), bucketID: id, deletedTaskIDs: allIDs))` (AC-51).
5. `recordDataChange()`; `showUndo(.deletedBucket(bucket, tasks, wasLastUsed))`.

A task completed outside a sprint whose toast was ended in step 4 is still a record of the bucket, so it is in the bucket's snapshot and an undo of the bucket deletion brings it back as it was: completed, listed nowhere. A task deleted before the bucket is not in the snapshot and stays deleted. That is AC-51 "the task is not restored by it; the bucket deletion's own undo toast applies instead".

**Create task** (AC-6, AC-7, AC-9 to AC-12, AC-23, AC-24, AC-30, AC-49):
1. `TaskDraftPolicy.validate(draft, today:, knownBucketIDs:)`. If `bucketID == nil` and `newBucketName` is given, also `BucketNamePolicy.validate`. All validation happens before any write. The title is trimmed here.
2. `ensureDayEvaluated()` (SP TSD 5.4), so the offer and a My Sprint placement see the sprint of the moment of saving.
3. Inline bucket: insert the bucket first; if the task insert fails, delete that bucket (compensation) so a retry with the same name is not rejected as a duplicate.
4. Build the `Task`: status `.open`, no membership, `expiredOn = nil`, `ignoredSprintOfferDays = []`, `planningMemory = .empty`, `createdAt = dayManager.now()`.
5. Origin `.mySprint`: `placeInActiveSprint(task)` (SP TSD 5.5) sets membership before insert; no offer.
6. Otherwise `SprintOfferPolicy.decide`. If it offers, insert `deadlineDay` into `ignoredSprintOfferDays` in the same write (6.6).
7. `taskManager.insert` -> `bucketManager.setLastUsedBucketID(task.bucketID)` (failure here is logged, not surfaced: the task is saved) -> `recordDataChange()` -> `showSprintOffer` if decided.

**Update task** (AC-11, AC-13, AC-14, AC-39, AC-40, AC-44, AC-45, AC-48, AC-49):
1. `ensureDayEvaluated()` (EX TSD 5.7), so a save in the second after midnight already sees the task as expired.
2. Load the current task (missing: `TaskActionError.taskNotFound`).
3. `expiredOn != nil`: `TaskDraftPolicy.validateTitle` and apply only the trimmed title and the effort (EX 3.6, AC-48; APP-FLOW S-12). Deadline and bucket in the draft are ignored. No offer.
4. Otherwise apply the `TaskDraftPolicy` result. Moving bucket changes only `bucketID` (AC-13). `sprintMembership`, `ignoredSprintOfferDays` (except the offer write), `planningMemory`, `status` and `createdAt` keep their stored values. The offer is decided with the previous and new deadline.
5. One `taskManager.update` -> `recordDataChange()` -> `showSprintOffer` if decided. The last used bucket is not changed by an update (6.4).

**Delete task** (AC-15, AC-27): snapshot -> `taskManager.delete([id])` -> `recordDataChange()` -> `showUndo(.deletedTask(snapshot))`. Removing it from any sprint is implicit: membership is a field of the task.

**Mark done** (AC-28, AC-35, AC-36, AC-42): `ensureDayEvaluated()` (SP TSD 12.10) -> load -> `SprintPlacementPolicy` -> `TaskCompletionPolicy.complete(task, placement, today)`:
- `.nextSprint` -> throws `TaskActionError.markDoneNotAllowedInNextSprint` (guard; the UI never offers it).
- `.none` (including expired) -> status `.done(today)`, membership stays nil -> `update` -> `recordDataChange()` -> `showUndo(.completedOutsideSprint(before:))`.
- `.thisSprint` -> status `.done(today)`, membership kept, so it shows in the Done section -> `update` -> `recordDataChange()`. No toast.

**Add to sprint** (AC-38): the SP TSD's `addToSprint(_:slot:)` (SP TSD 5.5).

**Accept the offer** `acceptSprintOffer(_:)` (AC-39, SP AC-50): peek the bar (gone: `UndoError.noLongerAvailable`, ignored) -> `currentSchedule()` -> load -> `SprintMembershipPolicy.pull(task, placement:, slot: .thisSprint, schedule:)`. On `.updated(t)`, also remove the offered day from `t.ignoredSprintOfferDays` (accepted, not ignored), one `taskManager.update(t)`. On `.unchanged` or a guard error (expired, already in a sprint since): no write. Then dismiss the bar and, if written, `recordDataChange()`.

### 5.4 Undo (AC-27, AC-32 to AC-36, AC-43, AC-51; EX AC-12, AC-41, AC-42; PL AC-23, AC-45)

`undo(_ barID:)`:
1. `bar(barID)`; nil or not `.undo` -> throw `UndoError.noLongerAvailable` (the window has passed; AC-32, AC-36). The ViewModel ignores it silently.
2. Guard (`UndoGuardPolicy`, 6.12) against current buckets. If the restore is no longer valid, dismiss the bar and throw `UndoError.noLongerAvailable`. Nothing is written.
3. Restore by payload:
   - `.deletedTask(t)`: `taskManager.restore([t])`.
   - `.completedOutsideSprint(before)`: `taskManager.update(before)`; it comes back open, unchanged, and with `expiredOn` if it was in Expired (EX AC-41).
   - `.deletedBucket(b, tasks, wasLastUsed)`: `bucketManager.restore(b)` -> `taskManager.restore(tasks)` (on failure, delete the bucket again as compensation and rethrow) -> `setLastUsedBucketID(b.id)` if `wasLastUsed` (failure logged). Sprint membership, carried counts, Done entries, `expiredOn` and planning memory come back because they are fields of the restored tasks (AC-33, AC-34, EX AC-42).
   - `.acceptedSuggestion(...)`: PL TSD `undoAcceptedSuggestion(taskID:plannedSprintStart:)`.
   - `.skippedSuggestion(...)`: PL TSD helper that removes the skip key (PL AC-45); behaviour owned by the PL TSD.
4. On success: dismiss the bar -> `recordDataChange()` -> `evaluateDay()` (5.4.1).
5. On a thrown `PersistenceError`: the bar stays (if its window has not passed) and the ViewModel shows O-5; "Try Again" calls `undo` again.

**5.4.1 Day evaluation after every restore** (EX TSD 13.4; APP-FLOW O-1 "Day change"). After any successful restore, `evaluateDay()` (SP TSD 5.4) runs. So a restored task whose deadline passed while the toast was up lands in Expired, and a restored membership that points to an ended sprint is normalized like any other (carried, or moved without a mark; SP TSD 5.5 "Undo after a rollover"). Its failure is logged and retried at the next trigger; the restore stands.

**5.4.2 A restored task** is the snapshot as it was, nothing more:
- same id, `createdAt`, title, effort, deadline, bucket, status, membership, carried count, `expiredOn`, offer memory and planning memory, so it returns to the same position in every ordered list;
- a restore is not a save that sets a deadline, so it never produces an "Add to this sprint?" offer and shows no new toast;
- there is no redo: the bar is gone after the restore, and doing the action again (delete, mark done) shows a new toast with a new window;
- a restored task whose own earlier toast was ended by a bucket deletion (AC-51) cannot be restored a second time by that toast, because the toast no longer exists.

### 5.5 Ending undo toasts that can no longer apply (AC-51, EX AC-50)

Without assistive technology, a later action never ends an earlier toast (AC-32). Two actions make an earlier toast's restore invalid, and they end it explicitly through `UndoInvalidationPolicy` (6.11):
1. **Deleting a bucket** ends the pending undo toasts of its tasks (decided; BT 3.1, AC-51): `.deletedTask` and `.completedOutsideSprint` whose task's bucket is the deleted one, and `.acceptedSuggestion` / `.skippedSuggestion` / `.sprintOffer` for a task that was deleted with it. So a task can never be restored into a bucket that no longer exists.
2. **A bucket name being taken** while a bucket-deletion toast with that name (ignoring case) is pending ends that toast, because restoring it would create two buckets with the same name (AC-21). Section 14, open point 1: this is a proposal awaiting the product owner; the guard in 5.4 step 2 holds either way.

With assistive technology both actions are data changes and end every held toast anyway (5.2); the explicit end is then a no-op.

### 5.6 Store cannot be opened at launch (SP AC-66; DECISIONS 2026-12-28 "Technical points accepted")

`prepareForLaunch()` starts with `bucketManager.seedInboxIfNeeded`, the first store access. If `PersistenceService` cannot open the store, it throws `PersistenceError.loadFailed`, nothing is written, and no Inbox is seeded (so AC-31 holds after a later successful open). `RootViewModel` (SP TSD 8.1) shows the plain alert "Can't open your tasks" with "Try Again", which calls `prepareForLaunch()` again. Nothing in this design deletes, resets or recreates the store, and the alert says nothing about lost data.

---

## 6. Policies (Domain/Policies, pure, table-driven tests)

Only CoreInteractor calls them. Time arrives as `today: CalendarDay`.

### 6.1 `BucketNamePolicy`
- Input: `rawName: String`, `existing: [Bucket]`, `excluding: BucketID?` (the bucket being renamed).
- Output: `Result<String, BucketNameError>` (normalized name).
- Rules, in this order:
  1. trim `.whitespacesAndNewlines`;
  2. empty -> `.empty` (AC-2);
  3. `count > Bucket.maxNameLength` (grapheme count after trim) -> `.tooLong(limit: 40)` (AC-23);
  4. equals `Bucket.reservedName` ignoring case -> `.reserved` (AC-22);
  5. equals the name of any bucket other than `excluding`, ignoring case (`compare(_, options: .caseInsensitive) == .orderedSame`, locale-independent) -> `.duplicate(existingName:)` (AC-21).
- Because the bucket being renamed is excluded, a rename to a different letter case of its own name is accepted (AC-50), and the same name on another bucket is still refused.

### 6.2 `TaskDraftPolicy`
- `validate(draft: TaskDraft, today: CalendarDay, knownBucketIDs: Set<BucketID>) -> Result<ValidatedTaskFields, TaskValidationError>`; `ValidatedTaskFields { title: String; effort: Effort; deadline: Deadline; bucketID: BucketID }`.
- `validateTitle(_ raw: String) -> Result<String, TaskValidationError>`: the title rules alone, used by the expired variant.
- Title rules (AC-7, AC-23, AC-49): trim leading and trailing `.whitespacesAndNewlines`, keep inner spaces and line breaks; a title that is empty after trimming -> `.titleEmpty`; `count > Task.maxTitleLength` after trimming -> `.titleTooLong(limit: 120)`. The saved title is the trimmed one.
- Deadline rules: Firm or Soft with no day -> `.deadlineDateRequired` (AC-9); day before today -> `.deadlineDateInPast` (AC-24; today allowed); `.someday` always yields `Deadline.someday`, dropping any day (AC-10, AC-11).
- Bucket rule: missing or unknown bucket -> `.bucketRequired` (the AC-30 path supplies the bucket inline).
- All issues are collected, not just the first.

### 6.3 `EffortPolicy` (PATTERNS 5: 1 point is about 1 hour)
- `hours(for: Effort) -> Int` and `isOpenEnded(_: Effort) -> Bool` (true for `Effort.openEndedPoints`). Range and default are on `Effort`. ViewModels format "2h" / "10h+" from the entity (AC-8). Totals and the DS-4 "12h+" rule are SP TSD (`SprintEffortSummary.includesOpenEnded`).

### 6.4 `DefaultBucketPolicy`
- Input: `origin: TaskEditorOrigin`, `buckets: [Bucket]` (creation order), `lastUsedBucketID: BucketID?`.
- Output: `BucketID?`.
- Rules: `.bucketDetail(id)` and `id` exists -> `id` (AC-12); else `lastUsedBucketID` if it still exists (AC-6); else the first bucket in creation order (AC-41); else `nil` (AC-30). Before any task was created the result is the first bucket, which is Inbox on a fresh install.
- The last used bucket is the bucket of the most recently created task (decided, BT 3.2). Only task creation writes it; moving or editing a task does not.

### 6.5 `TaskOrderingPolicy`
- `bucketOrder(_ tasks: [Task]) -> [Task]`: deadline day ascending; tasks without a deadline last; ties by `createdAt` ascending, then by `id` for determinism (AC-25). Used by Bucket detail, My Sprint sections including Next sprint (SP TSD 6.5), and the picker.
- `deadlineOrderFirmFirst(_ tasks: [Task]) -> [Task]` (SC TSD 13.1): deadline day ascending, Someday last, Firm before Soft on the same day, then `createdAt`, then `id`. Used by the sprint check (SC AC-32), planning suggestions (PL TSD) and the Expired list (EX AC-29).

### 6.6 `SprintOfferPolicy` (BT 3.2 "Offer to add to the current sprint")
- Input: `previousDeadline: Deadline?` (nil for a new task), `newDeadline: Deadline`, `placement: SprintPlacement` (after save), `origin: TaskEditorOrigin?` (nil for Extend), `currentSprint: Sprint?`, `today: CalendarDay`, `ignoredDays: Set<CalendarDay>`.
- Output: `SprintOfferDecision` = `.offer(deadlineDay: CalendarDay)` | `.noOffer`.
- Offer only when all hold: origin is not `.mySprint`; `currentSprint != nil`; `placement == .none`; `newDeadline.day` exists; `today <= day <= currentSprint.lastDay` (AC-39, includes today and the last day); the date changed, meaning `previousDeadline?.day != newDeadline.day`; `day` is not in `ignoredDays` (AC-44). Otherwise `.noOffer` (AC-40).
- Decided (DECISIONS 2026-12-28 "Technical points accepted"): the offer fires only when the deadline date changes. Changing Firm to Soft on the same date, or saving other fields, does not offer.
- Memory: when the offer is shown its day is added to `ignoredSprintOfferDays` in the same save; accepting removes it. A date that was offered and not accepted is never offered again for that task, even if the deadline later moves away and back (decided). A different date can be offered (AC-45). Recording at display time means the memory survives the app being killed while the bar is up.

### 6.7 `SprintPlacementPolicy` (shared with the SP TSD)
- Input: `task: Task`, `currentSprint: Sprint?`. Output: `SprintPlacement`.
- open & membership start == current.start -> `.thisSprint`; open & membership start == current.nextSprintStart -> `.nextSprint`; done & membership start == current.start -> `.doneInThisSprint`; done otherwise -> `.completed`; open & no membership -> `.none`.

### 6.8 `TaskCompletionPolicy`
- Input: `task`, `placement`, `today`. Output: `Result<TaskCompletion, TaskActionError>` with `TaskCompletion { updated: Task; offersUndo: Bool }` (`offersUndo` true only for `.none`). Rules in 5.3 "Mark done" (AC-35, AC-42). Also used by the check (SC TSD 6.5).

### 6.9 `BucketDeletionPolicy`
- Input: `bucket`, `tasks: [Task]` of that bucket, `currentSprint: Sprint?`.
- Output: `BucketDeletionSummary`: open = open and not in Expired; expired = `ExpiryPolicy.isInExpired`; doneInSprint = placement `.doneInThisSprint` (AC-4, AC-34, EX AC-32).

### 6.10 `TransientBarTimingPolicy` (BT 3.2 "Undo toasts", APP-FLOW O-1, O-2, O-6)
- Input: `tag: TransientBarKindTag`, `assistiveTechnologyRunning: Bool`. Output: `TransientBarWindow`.

| tag | AT running | timeout | endsOnDataChange |
|---|---|---|---|
| undo | no | 6 s | no (a later action never ends an earlier window, AC-32; exceptions in 5.5) |
| undo | yes | none | yes (AC-43, AC-47) |
| sprintOffer | no | 6 s | yes |
| sprintOffer | yes | none | yes |
| extendConfirmation | no | 6 s | yes |
| extendConfirmation | yes | none | yes |

- Constant: `standardDuration = .seconds(6)`. The same rows apply to every undo toast of the app, including "Added to next sprint" and "Skipped" (PL).

### 6.11 `UndoInvalidationPolicy` (AC-51; section 5.5)
- `barsEndedByBucketDeletion(bars: [TransientBar], bucketID: BucketID, deletedTaskIDs: Set<TaskID>) -> [TransientBarID]`:
  - `.undo(.deletedTask(t))` or `.undo(.completedOutsideSprint(t))` with `t.bucketID == bucketID` or `t.id` in `deletedTaskIDs`;
  - `.undo(.acceptedSuggestion)` / `.undo(.skippedSuggestion)` / `.sprintOffer` whose `taskID` is in `deletedTaskIDs`;
  - nothing else (other buckets' deletion toasts, extend confirmations).
- `barsEndedByBucketName(bars: [TransientBar], name: String) -> [TransientBarID]`: `.undo(.deletedBucket(b, …))` with `b.name` equal to `name` ignoring case (open point 1).

### 6.12 `UndoGuardPolicy` (5.4 step 2)
- `canRestore(_ payload: UndoPayload, buckets: [Bucket]) -> Bool`:
  - `.deletedTask(t)`, `.completedOutsideSprint(t)`: `t.bucketID` is among `buckets`;
  - `.deletedBucket(b, …)`: no bucket in `buckets` has `b.name` ignoring case;
  - suggestion payloads: true (the PL helper handles a missing task as "nothing happens").
- This is the safety net for an undo tapped in the same moment as the invalidating action; normally 6.11 has already ended the toast.

---

## 7. Feature interactor protocols (exact signatures)

All are `@MainActor`, live in `Features/<Feature>/`, and use only domain types. Streams emit the current value on subscription, then on every relevant change (tasks, buckets, sprint schedule, day change), with equal consecutive values dropped.

```swift
// Features/App/AppLaunchInteractor.swift  (root view model; SP, SC and EX TSDs add members)
@MainActor
protocol AppLaunchInteractor {
    func prepareForLaunch() async throws        // seeds Inbox, then SP evaluateDay(); throws PersistenceError.loadFailed
    // SP TSD: appRouteUpdates(), appDidBecomeActive(), observeDayChanges()
    // SC TSD: observeWrapUpCard()
    // EX TSD: dayEvaluationIssueUpdates(), retryDayEvaluation(), dismissDayEvaluationIssue()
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
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws      // behaviour: SP TSD
    func deletionSummary(for bucketID: BucketID) async throws -> BucketDeletionSummary
    func deleteBucket(_ bucketID: BucketID) async throws
}

// Features/Buckets/BucketNameInteractor.swift  (S-09)
@MainActor
protocol BucketNameInteractor {
    func createBucket(named name: String) async throws -> Bucket        // throws BucketNameError, PersistenceError
    func renameBucket(_ bucketID: BucketID, to name: String) async throws -> Bucket
        // throws BucketNameError, TaskActionError.bucketNotFound, PersistenceError; same name: returns without a write
}

// Features/Tasks/TaskEditorInteractor.swift  (S-05 and its expired variant S-12)
@MainActor
protocol TaskEditorInteractor {
    func newTaskContextUpdates(origin: TaskEditorOrigin) -> AsyncStream<NewTaskContext>
    func taskEditorUpdates(for taskID: TaskID) -> AsyncStream<TaskEditorSnapshot?>  // nil: task gone
    func createTask(_ draft: TaskDraft, newBucketName: String?, origin: TaskEditorOrigin) async throws -> Task
        // throws TaskValidationError, BucketNameError (inline bucket), PersistenceError
    func updateTask(_ taskID: TaskID, with draft: TaskDraft) async throws -> Task
        // expired task: only the trimmed title and the effort are applied
    func markDone(_ taskID: TaskID) async throws
    func deleteTask(_ taskID: TaskID) async throws
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws      // behaviour: SP TSD
    func sendBackToBucket(_ taskID: TaskID) async throws                   // behaviour: SP TSD
    func markNotDone(_ taskID: TaskID) async throws                        // behaviour: SP TSD
}

// Features/Suggestions/TransientBarsInteractor.swift  (app-level overlay: O-1, O-2, O-6)
@MainActor
protocol TransientBarsInteractor {
    func transientBarUpdates() -> AsyncStream<[TransientBar]>
    func undo(_ barID: TransientBarID) async throws                        // throws UndoError, PersistenceError
    func acceptSprintOffer(_ barID: TransientBarID) async throws           // throws UndoError, PersistenceError
    func dismissBar(_ barID: TransientBarID) async                         // swipe down on O-2 / O-6; not a data change
}
```

Builders (PATTERNS 7):
- `BucketListBuilder(interactor: BucketListInteractor, bucketNameBuilder: @MainActor (BucketNameMode, @escaping (BucketID) -> Void) -> AnyView, expiredListBuilder: @MainActor () -> AnyView)` (EX TSD 13.9; the second closure argument reports the created bucket, DP-1).
- `BucketDetailBuilder(interactor: BucketDetailInteractor)`.
- `BucketNameBuilder(interactor: BucketNameInteractor, mode: BucketNameMode, onFinished: (BucketID) -> Void)`.
- `TaskEditorBuilder(interactor: TaskEditorInteractor, mode: TaskEditorMode, extendBuilder: @MainActor (TaskID, ExtendHost) -> AnyView)` (EX TSD 13.3).
- `TransientBarsBuilder(interactor: TransientBarsInteractor)`.

App passes the one `CoreInteractor` to each. Other screens arrive as closures, so no ViewModel sees another protocol.

---

## 8. ViewModels, state and display models

All `@MainActor @Observable final class`, each holding only its feature protocol. Display strings are produced in the ViewModel or a pure mapper; Views only lay out. Dates use the SP TSD's `DayFormatter`.

### 8.0 Shared row mapper `TaskRowDisplayMapper` (Features/Tasks, pure)

`PlacedTask` + `today` + `context: TaskRowContext` -> `TaskRowDisplay`, so the "Firm" label, effort and badges are identical in every list (AC-26). Every TSD reuses it.

```swift
enum TaskRowContext: Hashable { case myBuckets, mySprint, picker, sprintCheck, expired }

struct TaskRowDisplay: Identifiable, Hashable {
    let id: TaskID
    let title: String                               // never truncated by the View
    let effortText: String                          // "2h", "10h+"
    let deadlineText: String?                       // "Thu 10 Jan"; nil for Someday
    let firmLabel: String?                          // "Firm" or nil (AC-26)
    let badgeText: String?                          // "This sprint" | "Next sprint" | nil (AC-29, AC-37)
    let carriedText: String?                        // "Carried once" | "Carried 2 times" | nil (SP TSD 12.8)
    let canMarkDone: Bool
    let canMarkNotDone: Bool
    let canAddToSprint: Bool
    let accessibilityLabel: String                  // "Call bank, 2 hours, Firm, due Thu 10 Jan, This sprint"
}
```

| Field | myBuckets | mySprint | picker | sprintCheck | expired |
|---|---|---|---|---|---|
| `badgeText` | This/Next sprint by placement | nil | nil | nil | nil |
| `carriedText` | nil (SC-D3) | when `carriedCount > 0` | nil | when `carriedCount > 0` | nil |
| `canMarkDone` | placement `.none` or `.thisSprint` | `.thisSprint` | false | false (three choices instead) | true |
| `canMarkNotDone` | false | `.doneInThisSprint` | false | false | false |
| `canAddToSprint` | `.none` and not expired (AC-38) | false | false | false | false (EX AC-30) |

`canMarkDone` is false for `.nextSprint` in every context (AC-42, SP AC-52). The accessibility label adds ", carried 2 times" only where `carriedText` is shown; the `.sprintCheck` label follows SC TSD 13.2.

### 8.1 `BucketListViewModel` (S-07)
- `state: State` = `.loading` | `.noBuckets` (copy "No buckets" / "Buckets keep your tasks organised. Every task lives in one.") | `.loaded(BucketListDisplay)`.
- `BucketListDisplay { expiredRow: ExpiredRowDisplay?; rows: [BucketRowDisplay]; firstTaskInvitation: String? }`. The View lays out `expiredRow` first (EX AC-38).
- `ExpiredRowDisplay { countBadge: Int; accessibilityLabel: String }` ("Expired, 4 tasks" / "Expired, 1 task"), nil when the count is 0 (EX TSD 13.10).
- `BucketRowDisplay { id; name; countText }` with "No tasks", "1 task", "5 tasks".
- `firstTaskInvitation` = "<name> is ready for your first task." when there is exactly one bucket, it has no open tasks and Expired is empty (AC-17).
- `deletionPrompt: BucketDeletionPrompt?` { bucketID; title "Delete “Work”?"; message; confirmTitle } built from `BucketDeletionSummary` using the O-4 copy rules. Set by `requestDelete(_:)`; `confirmDelete()` calls the interactor; `cancelDelete()` clears it without calling anything (AC-5).
- `highlightedBucketID: BucketID?`: set by `bucketCreated(_:)` (the closure from `BucketNameBuilder`), so after creating a bucket the user stays on S-07 and the new row is briefly highlighted and receives VoiceOver focus (DP-1 A). Cleared after the highlight.
- `alert: SaveErrorAlert?` (O-5 action variant, with retry closure).

### 8.2 `BucketDetailViewModel` (S-08)
- `title: String`; `state` = `.loading` | `.empty(message: "Nothing in Work yet")` (AC-18) | `.tasks([TaskRowDisplay])` (context `.myBuckets`) | `.bucketGone` (View pops to S-07).
- `pullInChoice: TaskID?` drives O-3 with exactly "Add to this sprint" / "Add to next sprint" (AC-38).
- `deletionPrompt`, `alert` as in 8.1.
- Intents: `markDone(_:)`, `delete(_:)`, `choosePullIn(for:)`, `addToSprint(_:slot:)`, `requestDeleteBucket()`, `confirmDelete()`, `cancelDelete()`.

### 8.3 `BucketNameViewModel` (S-09)
- `mode: BucketNameMode` = `.create | .rename(BucketID, currentName: String)`, `name: String` (prefilled in rename), `inlineError: String?`, `isSaving: Bool`, `alert: SaveErrorAlert?`, `didFinish: BucketID?`.
- `nameCounterText: String?` (DP-3 B): "32 of 40" once the trimmed name has at least `Bucket.maxNameLength - 10` characters, including over the limit ("41 of 40"); nil below. It is part of the field's footer, read by VoiceOver on focus, not announced on change.
- Error mapping: `.empty` -> "Add a name."; `.duplicate(n)` -> "You already have a bucket called “n”."; `.reserved` -> "“Expired” is used by the app. Pick another name."; `.tooLong` -> "Names can be up to 40 characters."; `PersistenceError` -> O-5 text variant. `name` is never cleared on failure (AC-20).
- A rename to a different letter case of the current name is sent to the interactor like any other change (AC-50); Save is not disabled for it.

### 8.4 `TaskEditorViewModel` (S-05, S-12 variant)
- `mode: TaskEditorMode` = `.new(TaskEditorOrigin) | .edit(TaskID) | .expired(TaskID)`.
- Draft fields: `title`, `effort`, `deadlineKind`, `deadlineDay`, `bucketID`, `newBucketName` (shown only when `NewTaskContext.defaultBucketID == nil`, prefilled `Bucket.inboxName`, AC-30).
- Display:
  - `effortOptions: [EffortOption]` from `Effort.allowedPoints` ("1h" ... "9h", "10h+") (AC-8);
  - `deadlineChipText` ("Someday", "Firm · Pick a date", "Firm · Thu 10 Jan"); `bucketChipText`;
  - `deadlineFooterText: String?` = "Firm deadlines are labelled and listed first on their date." while Firm or Soft is chosen, else nil (DP-2 B; see open point 2);
  - `titleCounterText: String?` (DP-3 B): "112 of 120" once the trimmed title has at least `Task.maxTitleLength - 10` characters, including over the limit; same VoiceOver rule as 8.3;
  - `calendarLowerBound: CalendarDay` (today; days before are unavailable, AC-24); `isDeadlineSectionExpanded`;
  - `caption: String?` (new only, per origin);
  - `isDeadlineEditable`, `isBucketEditable` (false in `.expired`);
  - `expiredDetails: ExpiredDetailsDisplay?` (EX TSD 8.3), non-nil in `.expired`.
- `actions: [EditorAction]`, edit and expired modes only, from placement and `isExpired` (APP-FLOW S-05 item 5; EditorAction = `.markDone | .markNotDone | .addToSprint | .sendBackToBucket | .extend | .delete`):

| Task | Actions |
|---|---|
| in no sprint | `.markDone`, `.addToSprint` (inline menu with the two slots, AC-38), `.delete` |
| This sprint, not done | `.markDone`, `.sendBackToBucket`, `.delete` |
| Next sprint section | `.sendBackToBucket`, `.delete` (no Mark done, AC-42) |
| done, Done section | `.markNotDone`, `.delete` (no Send back to bucket; decided 2026-12-28) |
| in Expired | `.extend`, `.markDone`, `.delete`, with `isDeleteDestructive == false` (EX TSD 8.3) |

- `saveBeforeAction() async throws` (EX TSD 13.3): if the fields differ from the saved values, validate and call `updateTask`; otherwise do nothing. Every action runs it first and closes the sheet after the action applies (APP-FLOW S-05 item 5). A `TaskValidationError` sets the inline message and is rethrown; a `PersistenceError` shows O-5 and the action is not run. Passed as `ExtendHost.beforeApply` for the pushed Extend.
- Validation display: `titleMessage` ("Add a title to save." / "Titles can be up to 120 characters."), `deadlineMessage` ("Pick a date for a Firm or Soft deadline." which also expands the section / "Pick today or a later date."), `bucketNameMessage` (8.3 strings). A title of only spaces shows "Add a title to save." (AC-7). The typed title is not rewritten in the field; the trimmed value is what is saved (AC-49).
- `hasUnsavedChanges` (in `.expired`, title and effort only), `discardPrompt: DiscardPrompt?` (O-7), `alert: SaveErrorAlert?` (O-5 text variant), `didClose`.
- Rules:
  - Choosing `.someday` sets `deadlineDay = nil` (AC-10). The draft is never cleared on a thrown error (AC-20).
  - On `taskEditorUpdates` emitting `isExpired == true` while in `.edit`, the mode becomes `.expired` in place: `title` and `effort` keep the typed values; `deadlineKind`, `deadlineDay`, `bucketID` reset to the saved values; the deadline section collapses; focus is untouched because the same View and field stay mounted (AC-48).
  - In `.expired`, a snapshot with `isExpired == false` (extended) closes the sheet without O-7 (EX TSD 8.3).
  - A `nil` snapshot (task deleted elsewhere) closes the sheet.

### 8.5 `TransientBarsViewModel` (app-level overlay)
- `toasts: [UndoToastDisplay]` (newest last; at most three visible, D-12 A), `collapsedCount: Int` ("2 more"), `offer: SprintOfferDisplay?`, `confirmation: ExtendConfirmationDisplay?` (EX TSD 8.6), `inFlight: Set<TransientBarID>` (a tapped Undo or Add is disabled until its call returns), `alert: SaveErrorAlert?` (O-5 action variant; "Try Again" repeats the call).
- `UndoToastDisplay { id; message; accessibilityAnnouncement: String? }`, messages by payload:
  - `.deletedTask`: "Deleted “Call bank”";
  - `.deletedBucket`: "Deleted “Work”" / "Deleted “Work” and 1 task" / "Deleted “Work” and 5 tasks" (count of open tasks in the payload, as in O-4);
  - `.completedOutsideSprint`: "Marked done";
  - `.acceptedSuggestion`: "Added to next sprint" / "Added to this sprint" by slot; announcement nil (PL TSD 13.3);
  - `.skippedSuggestion`: "Skipped “Tax return”"; announcement nil, planning posts its own (PL TSD owns the copy).
- `SprintOfferDisplay { id; message; buttonTitle: "Add to this sprint" }`: `.taskEditor` -> "Due Thu 10 Jan, inside this sprint."; `.extend(bucketName:)` -> "Back in Work, due Thu 10 Jan, inside this sprint." (EX TSD 13.7).
- Intents: `undo(_:)`, `accept(_:)`, `dismiss(_:)` (O-2 and O-6 swipe). The ViewModel holds no timers; bars disappear when the Manager's stream drops them. `UndoError.noLongerAvailable` is ignored silently.

---

## 9. Error handling

### 9.1 Error types (Domain/Entities)

```swift
enum BucketNameError: Error, Equatable { case empty, tooLong(limit: Int), reserved, duplicate(existingName: String) }
struct TaskValidationError: Error, Equatable { let issues: Set<TaskValidationIssue> }
enum TaskValidationIssue: Hashable { case titleEmpty, titleTooLong(limit: Int), deadlineDateRequired, deadlineDateInPast, bucketRequired }
enum TaskActionError: Error, Equatable {
    case taskNotFound, bucketNotFound, markDoneNotAllowedInNextSprint                  // this TSD
    case noActiveSprint, doneCannotBePulled, expiredCannotBePulled,
         alreadyInSprint, notInSprint, markNotDoneNotAllowed                           // SP TSD 9.1
}
enum PersistenceError: Error, Equatable { case loadFailed, saveFailed }
enum UndoError: Error, Equatable { case noLongerAvailable }
```

### 9.2 Surfacing
- Validation errors -> inline messages (8.3, 8.4). Nothing is written.
- `PersistenceError.saveFailed` -> O-5 alert. "Try Again" repeats the same call with the same draft. The draft and typed text stay (BT 3.5, AC-20).
- `PersistenceError.loadFailed` at launch -> "Can't open your tasks" with "Try Again" (5.6). Elsewhere (the store became unreadable mid-session) it is treated like `saveFailed`.
- `TaskActionError.taskNotFound` (deleted elsewhere): the row disappears via the stream; no alert. SP TSD guard cases: silent (SP TSD 9.2).
- `UndoError.noLongerAvailable`: the toast is already gone or was ended (5.5); ignored silently.
- Stream read failures: the stream keeps the last good value and the ViewModel shows it; logged.

### 9.3 Multi-Manager writes
Bucket deletion, its undo, and task creation with an inline bucket write through two Managers. CoreInteractor orders the writes and compensates on failure (5.3, 5.4), so the user sees either the full result or "Nothing was changed." If a compensation itself fails, the remaining state is a bucket-less task record, which no screen lists (section 3, mapping rules), and no data is lost. A cross-Manager transaction is not added in V1; if reviews find this insufficient, it needs an ADR (PATTERNS 11, Manager boundaries).

---

## 10. Testing approach (PATTERNS 10)

- Policies: table-driven unit tests, `Tests/Domain/Policies/`: `BucketNamePolicyTests`, `TaskDraftPolicyTests`, `DefaultBucketPolicyTests`, `TaskOrderingPolicyTests`, `SprintOfferPolicyTests`, `SprintPlacementPolicyTests`, `TaskCompletionPolicyTests`, `BucketDeletionPolicyTests`, `TransientBarTimingPolicyTests`, `UndoInvalidationPolicyTests`, `UndoGuardPolicyTests`. Entities: `CalendarDayTests`, `EffortTests`.
- CoreInteractor extensions: unit tests with `FakeTaskManager`, `FakeBucketManager`, `FakeSprintManager`, `FakeTransientBarManager`, `FakeDayManager` (`Tests/Fakes/`). Suites: `CoreInteractorAppLaunchTests`, `CoreInteractorBucketListTests`, `CoreInteractorBucketDetailTests`, `CoreInteractorBucketNameTests`, `CoreInteractorTaskEditorTests`, `CoreInteractorTaskCommandsTests`, `CoreInteractorBucketDeletionTests`, `CoreInteractorTransientBarsTests`, `CoreInteractorDataChangeTests`.
- ViewModels: unit tests with `FakeBucketListInteractor`, `FakeBucketDetailInteractor`, `FakeBucketNameInteractor`, `FakeTaskEditorInteractor`, `FakeTransientBarsInteractor`; plus `TaskRowDisplayMapperTests` (every context column of 8.0). Formatting pinned to en_GB.
- Managers: integration tests on in-memory SwiftData; relaunch tests use an on-disk store in a temporary directory, recreating the container. `PersistenceServiceTests` use an unreadable store path for `loadFailed` and check the file is left untouched. `DefaultTransientBarManagerTests` use `FakeClockService` (manual time advance) and `FakeAccessibilityService`.
- XCUITest: launched with a launch argument that makes App inject an in-memory store, a fixed `ClockService` date and a fixed accessibility state. Covers the PATTERNS flows (create bucket, add task with effort) plus the flows marked UI below.

---

## 11. Acceptance criteria coverage

| AC | Type(s) that implement it | Test(s) that cover it |
|---|---|---|
| AC-1 | `BucketNamePolicy`, `CoreInteractor+BucketName`, `BucketManager` (creation order) | `CoreInteractorBucketNameTests.test_createBucket_validName_insertsNormalizedName`; `SwiftDataBucketManagerTests.test_buckets_areInCreationOrder`; `BucketListViewModelTests.test_bucketCreated_staysOnList_highlightsNewRow`; UI `BucketsUITests.test_createBucket_appearsLast` |
| AC-2 | `BucketNamePolicy` (.empty), `BucketNameViewModel` | `BucketNamePolicyTests` rows "", "   "; `BucketNameViewModelTests.test_save_emptyName_showsAddAName_keepsText` |
| AC-3 | `CoreInteractor+BucketName.renameBucket`, name join in snapshots | `CoreInteractorBucketNameTests.test_rename_updatesName_tasksUntouched`; `CoreInteractorBucketListTests.test_snapshot_reflectsRenamedBucket` |
| AC-4 | `CoreInteractor+TaskCommands.deleteBucket`, `BucketDeletionPolicy` | `CoreInteractorBucketDeletionTests.test_deleteBucket_removesOpenSprintAndExpiredTasks_showsUndo`; `BucketDeletionPolicyTests` |
| AC-5 | `BucketListViewModel` / `BucketDetailViewModel` `cancelDelete` | `BucketListViewModelTests.test_cancelDelete_callsNothing`; `BucketDetailViewModelTests.test_cancelDelete_callsNothing` |
| AC-6 | `DefaultBucketPolicy`, `Effort.default`, `TaskEditorViewModel` | `DefaultBucketPolicyTests`; `TaskEditorViewModelTests.test_newTask_defaults_1h_someday_defaultBucket`; `CoreInteractorTaskEditorTests.test_createTask_titleOnly_savesDefaults`; UI `TasksUITests.test_addTaskWithEffort` |
| AC-7 | `TaskDraftPolicy` (.titleEmpty after trim), `TaskEditorViewModel` | `TaskDraftPolicyTests` rows "", "  ", "\n "; `TaskEditorViewModelTests.test_save_emptyOrSpacesTitle_showsMessage_noCall` |
| AC-8 | `Effort`, `EffortPolicy`, `TaskEditorViewModel.effortOptions` | `EffortTests.test_init_rejectsOutside1to10`; `TaskEditorViewModelTests.test_effortOptions_1hTo9h_and10hPlus` |
| AC-9 | `TaskDraftPolicy` (.deadlineDateRequired) | `TaskDraftPolicyTests` rows firm/soft without day; `TaskEditorViewModelTests.test_save_firmWithoutDate_expandsCalendar` |
| AC-10 | `TaskDraftPolicy`, `TaskEditorViewModel.selectDeadlineKind` | `TaskDraftPolicyTests.someday_dropsDay`; `TaskEditorViewModelTests.test_selectSomeday_clearsDay` |
| AC-11 | `CoreInteractor+TaskEditor.updateTask` | `CoreInteractorTaskEditorTests.test_update_firmToSomeday_removesDate`; `SwiftDataTaskManagerTests.test_update_somedayStoresNilDayKey` |
| AC-12 | `DefaultBucketPolicy` (.bucketDetail), bucket chip | `DefaultBucketPolicyTests.bucketDetailOrigin`; `TaskEditorViewModelTests.test_fromBucketDetail_preselects_andCanChange` |
| AC-13 | `CoreInteractor+TaskEditor.updateTask` | `CoreInteractorTaskEditorTests.test_moveBucket_changesOnlyBucketID_lastUsedUnchanged`; `CoreInteractorBucketDetailTests.test_movedTask_appearsInNewBucketOnly` |
| AC-14 | `CoreInteractor+TaskEditor.updateTask`, `SwiftDataTaskManager` | `CoreInteractorTaskEditorTests.test_update_appliesAllFields_keepsMembershipAndPlanningMemory`; `SwiftDataTaskManagerTests.test_update_survivesContainerRecreation` |
| AC-15 | `CoreInteractor+TaskCommands.deleteTask`, `TaskEditorViewModel`, `BucketDetailViewModel` | `CoreInteractorTaskCommandsTests.test_deleteTask_removesFromSprint_showsUndo`; `BucketDetailViewModelTests.test_delete_noPrompt_callsInteractor` |
| AC-16 | No network dependency in any type (review check: no `URLSession`/`Network` import) | Manager integration suites and UI `BucketsUITests` exercise every listed action with no network entitlement or client in the target; review checklist |
| AC-17 | `prepareForLaunch`, `BucketManager.seedInboxIfNeeded`, `BucketListViewModel.firstTaskInvitation` | `CoreInteractorAppLaunchTests.test_firstLaunch_seedsInbox`; `BucketListViewModelTests.test_singleEmptyBucket_showsInvitation`; UI `LaunchUITests.test_firstLaunch_showsInbox` |
| AC-18 | `BucketDetailViewModel` `.empty` | `BucketDetailViewModelTests.test_noTasks_showsEmptyState` |
| AC-19 | `SwiftDataBucketManager`, `SwiftDataTaskManager`, `PersistenceService` | `SwiftDataBucketManagerTests.test_buckets_surviveContainerRecreation`; `SwiftDataTaskManagerTests.test_tasks_surviveContainerRecreation` |
| AC-20 | ViewModels keep drafts; Manager rollback | `TaskEditorViewModelTests.test_saveFails_showsAlert_keepsDraft_retrySucceeds`; `BucketNameViewModelTests.test_saveFails_keepsName`; `SwiftDataTaskManagerTests.test_failedSave_rollsBack` |
| AC-21 | `BucketNamePolicy` (.duplicate) | `BucketNamePolicyTests` rows "work", " WORK " vs "Work" (create, and rename of another bucket) |
| AC-22 | `BucketNamePolicy` (.reserved) | `BucketNamePolicyTests` rows "Expired", "expired", " EXPIRED " (create and rename) |
| AC-23 | `BucketNamePolicy` (.tooLong 40), `TaskDraftPolicy` (.titleTooLong 120); counters | `BucketNamePolicyTests` 40 ok / 41 rejected; `TaskDraftPolicyTests` 120 ok / 121 rejected, 120 plus surrounding spaces ok; `BucketNameViewModelTests.test_counter_from30of40`; `TaskEditorViewModelTests.test_counter_from110of120` |
| AC-24 | `TaskDraftPolicy` (.deadlineDateInPast), `TaskEditorViewModel.calendarLowerBound` | `TaskDraftPolicyTests` yesterday rejected / today accepted; `TaskEditorViewModelTests.test_calendarLowerBound_isToday` |
| AC-25 | `TaskOrderingPolicy.bucketOrder` | `TaskOrderingPolicyTests.bucketOrder_soonestFirst_noneLast_thenCreatedAt_thenID` |
| AC-26 | `TaskRowDisplayMapper` (every context), `TaskEditorViewModel.deadlineChipText` | `TaskRowDisplayMapperTests.test_firm_hasFirmLabel_soft_hasNone_inEveryContext` |
| AC-27 | `CoreInteractor+TransientBars.undo`, `+Undo` | `CoreInteractorTransientBarsTests.test_undoDeletedTask_restores`; `.test_undoDeletedBucket_restoresBucketAndTasks`; `.test_undo_runsEvaluateDayAfterRestore` |
| AC-28 | `TaskCompletionPolicy`, `CoreInteractor+BucketDetail` filter | `TaskCompletionPolicyTests`; `CoreInteractorBucketDetailTests.test_doneTask_leavesBucket` |
| AC-29 | `SprintPlacementPolicy`, `TaskRowDisplayMapper.badgeText` (`.myBuckets`) | `SprintPlacementPolicyTests`; `TaskRowDisplayMapperTests.test_thisSprint_badge` |
| AC-30 | `DefaultBucketPolicy` (nil), `createTask(newBucketName:)`, `TaskEditorViewModel` | `CoreInteractorTaskEditorTests.test_noBuckets_createsBucketThenTask`; `.test_inlineBucket_taskInsertFails_bucketRemoved`; `TaskEditorViewModelTests.test_noBucket_showsInlineField_prefilledInbox` |
| AC-31 | `BucketManager.seedInboxIfNeeded` (`inboxSeeded` flag) | `SwiftDataBucketManagerTests.test_seed_onlyOnce_evenAfterInboxDeleted`; `CoreInteractorAppLaunchTests.test_relaunchAfterInboxDeleted_noSeed`; `.test_loadFailed_noSeed_retryThenSeedsOnce` |
| AC-32 | `TransientBarTimingPolicy`, `DefaultTransientBarManager` | `TransientBarTimingPolicyTests` (undo, no AT = 6 s, not ending on change); `DefaultTransientBarManagerTests.test_undoBar_removedAfter6s_withFakeClock`; `.test_laterBar_doesNotEndEarlier`; `CoreInteractorTransientBarsTests.test_undoAfterExpiry_throwsNoLongerAvailable_deletionStays` |
| AC-33 | `UndoPayload.deletedBucket` holds tasks with `sprintMembership`; post-restore `evaluateDay` | `CoreInteractorTransientBarsTests.test_undoBucket_restoresSprintMembership`; `.test_undoBucketAfterRollover_membershipNormalized` |
| AC-34 | `BucketDeletionPolicy.doneInSprintCount`, deletion of all bucket task records | `CoreInteractorBucketDeletionTests.test_deleteBucket_removesDoneSectionTasks_undoRestoresThem`; `BucketListViewModelTests.test_prompt_mentionsDoneSection` |
| AC-35 | `TaskCompletionPolicy` (`offersUndo`), `UndoPayload.completedOutsideSprint` | `CoreInteractorTaskCommandsTests.test_markDone_noSprint_showsUndo_noDoneEntry`; `CoreInteractorTransientBarsTests.test_undoCompletion_restoresOpen` |
| AC-36 | `SprintPlacementPolicy` (.completed) filtered from every snapshot; `UndoError`; `markNotDone` rejects `.completed` | `SprintPlacementPolicyTests.doneWithoutMembership_isCompleted`; `CoreInteractorBucketListTests.test_completedTask_notCounted`; `CoreInteractorTransientBarsTests.test_undoAfterExpiry_throwsNoLongerAvailable` |
| AC-37 | `SprintPlacementPolicy`, `TaskRowDisplayMapper` (`.myBuckets`, no carried text) | `TaskRowDisplayMapperTests.test_badges_thisSprint_nextSprint_carriedOrNot` |
| AC-38 | `SprintSlot`, `BucketDetailViewModel.pullInChoice`, `TaskEditorViewModel.actions` | `BucketDetailViewModelTests.test_pullInChoice_offersExactlyTwo_forwardsSlot`; `TaskRowDisplayMapperTests.test_canAddToSprint_onlyWhenNone`; `TaskEditorViewModelTests.test_noSprintTask_addToSprintMenu_twoSlots` |
| AC-39 | `SprintOfferPolicy`, `CoreInteractor+TaskEditor`, `acceptSprintOffer` | `SprintOfferPolicyTests` (new task with today, last day, mid-sprint); `CoreInteractorTaskEditorTests.test_save_deadlineInSprint_showsOffer`; `CoreInteractorTransientBarsTests.test_acceptOffer_addsToThisSprint`; `.test_offerTimesOut_taskStaysInBucket` |
| AC-40 | `SprintOfferPolicy` (.noOffer) | `SprintOfferPolicyTests` rows: someday, after last day, placement this/next sprint, origin mySprint, no sprint, same date with Firm to Soft, expired task |
| AC-41 | `DefaultBucketPolicy`, `BucketCatalogStateRecord.lastUsedBucketID` | `DefaultBucketPolicyTests.lastUsedDeleted_fallsBackToFirstInCreationOrder`; `CoreInteractorTaskEditorTests.test_newTaskContext_afterLastUsedDeleted` |
| AC-42 | `TaskCompletionPolicy` (guard), `TaskRowDisplayMapper.canMarkDone`, `TaskEditorViewModel.actions` | `TaskCompletionPolicyTests.nextSprint_isRejected`; `TaskRowDisplayMapperTests.test_nextSprint_cannotMarkDone`; `TaskEditorViewModelTests.test_nextSprintTask_hasNoMarkDone`; becoming active: SP TSD `CoreInteractorDayEvaluationTests.test_rollover_nextSprintTask_becomesThisSprint_canMarkDone` |
| AC-43 | `TransientBarTimingPolicy`, `recordDataChange()`, `AccessibilityService` | `TransientBarTimingPolicyTests` (AT = no timeout, ends on change); `DefaultTransientBarManagerTests.test_withAT_barOutlives6s`; `CoreInteractorDataChangeTests.test_withAT_nextMutation_endsToasts`; `.test_undoWithAT_restores` |
| AC-44 | `SprintOfferPolicy` (`ignoredDays`, date-change rule), offer memory write | `SprintOfferPolicyTests.ignoredDay_noOffer`; `.movedAwayAndBack_noOffer`; `CoreInteractorTaskEditorTests.test_resaveSameDeadline_noSecondOffer` |
| AC-45 | `SprintOfferPolicy` (different day) | `SprintOfferPolicyTests.changedToOtherDayInSprint_offers`; `CoreInteractorTaskEditorTests.test_changeDeadlineAfterIgnore_offersAgain` |
| AC-46 | `TaskEditorInteractor.markNotDone` (behaviour SP TSD), `SprintPlacementPolicy` (.doneInThisSprint), editor actions | `SprintPlacementPolicyTests.doneInCurrentSprint`; `TaskEditorViewModelTests.test_doneSectionTask_markNotDoneAndDeleteOnly_noSendBack`; checkmark vs row tap: SP TSD `MySprintViewModelTests.test_doneCheckmark_callsMarkNotDone_rowTap_opensEditorOnly` |
| AC-47 | 5.2 data-change rule | `CoreInteractorDataChangeTests.test_withAT_readsAndSubscriptions_doNotEndToasts`; `.test_withAT_failedWrite_doesNotEndToasts`; `TransientBarsViewModelTests.test_toastStaysWhenOtherScreensSubscribe` |
| AC-48 | `TaskEditorViewModel` mode switch on `TaskEditorSnapshot.isExpired`; `updateTask` expired variant after `ensureDayEvaluated()` | `TaskEditorViewModelTests.test_taskExpiresWhileEditing_switchesInPlace_keepsTitleAndEffort`; `CoreInteractorTaskEditorTests.test_updateExpiredTask_appliesOnlyTitleAndEffort`; `.test_saveJustAfterMidnight_taskExpired_onlyTitleAndEffort` |
| AC-49 | `TaskDraftPolicy.validate` / `validateTitle` (trim) | `TaskDraftPolicyTests` rows "  Call bank  " -> "Call bank", "Call  bank" kept, "\nCall bank\n" -> "Call bank"; `CoreInteractorTaskEditorTests.test_createAndUpdate_titleSavedTrimmed`; `.test_updateExpiredTask_titleSavedTrimmed` |
| AC-50 | `BucketNamePolicy` (`excluding`), `renameBucket` | `BucketNamePolicyTests.rename_caseOnlyOfOwnName_accepted`; `.rename_otherBucketToSameNameAnyCase_duplicate`; `CoreInteractorBucketNameTests.test_rename_workToWork_saved_dataChange`; `.test_rename_identicalName_noWrite`; `BucketNameViewModelTests.test_caseOnlyRename_sentToInteractor` |
| AC-51 | `UndoInvalidationPolicy.barsEndedByBucketDeletion`, `deleteBucket` step 4, `UndoGuardPolicy` | `UndoInvalidationPolicyTests` (deleted task, completed outside sprint, accepted/skipped suggestion of a deleted task, other bucket untouched); `CoreInteractorBucketDeletionTests.test_deleteBucket_noAT_endsPendingTaskToasts_bucketToastShown`; `.test_deleteBucket_failedWrite_endsNothing`; `.test_doneOutsideSprintThenBucketDeleted_bucketUndoRestoresItCompleted`; `CoreInteractorTransientBarsTests.test_undoTask_bucketGone_throwsNoLongerAvailable_noWrite` |

---

## 12. Changes applied from other TSDs

Every change proposed to this TSD has been applied. The owners of those TSDs can drop the corresponding items from their "Changes to other TSDs" sections.

| Source | Item | Where here |
|---|---|---|
| SP 12.1 | `Sprint.length` | 2 |
| SP 12.2 | `CalendarDay.adding(days:)`, `days(to:)`, no `Calendar` | 2 |
| SP 12.3 | `SprintManager` additions | 4.2 (by reference) |
| SP 12.4 | `TaskManager.update(_ tasks:)`, `replaceIfUnchanged`, `TaskReplacement` | 4.2 |
| SP 12.5 | `DayManager`, `TimeChangeService` | 4.1, 4.2 (by reference) |
| SP 12.6 | `AppLaunchInteractor` additions | 7 (by reference) |
| SP 12.7 | `TaskActionError` cases | 9.1 |
| SP 12.8 | `carriedText`, `canMarkNotDone`, `TaskRowContext`, accessibility label | 8.0 |
| SP 12.9 | No "Marked done" toast in the active sprint | 2, 5.3 |
| SP 12.10 | `evaluateDay()`, `ensureDayEvaluated()` before sprint-dependent mutations | 5.3, 5.4.1 |
| PL 13.1 | `Task.planningMemory`, `TaskRecord` planning fields | 2, 3, 5.3 |
| PL 13.2 | `UndoPayload.acceptedSuggestion` and its dispatch | 2, 5.4 |
| PL 13.3 | "Added to next sprint" / "Added to this sprint" copy, nil announcement | 8.5 |
| SC 13.1 | `TaskOrderingPolicy.deadlineOrderFirmFirst` | 6.5 |
| SC 13.2 | `TaskRowContext.sprintCheck` | 8.0 |
| SC 13.3 | `carriedCount` comment | 2 |
| SC 13 SP 3 | Data-change rule reads "task, bucket or sprint data" | 5.2 |
| EX 13.1 | `TaskEditorSnapshot.overdue` | 2 |
| EX 13.2 | `expiredDetails`, `EditorAction.extend`, expired actions, `hasUnsavedChanges`, close on extend | 8.4 |
| EX 13.3 | `saveBeforeAction()`, `extendBuilder` | 7, 8.4 |
| EX 13.4 | `evaluateDay()` after every undo restore | 5.4.1 |
| EX 13.5 | `updateTask` calls `ensureDayEvaluated()` | 5.3 |
| EX 13.6 | `extendConfirmation` bar kind, tag and timing rows, `confirmation` display | 2, 6.10, 8.5 |
| EX 13.7 | Extend offer copy | 8.5 |
| EX 13.8 | `TaskRowContext.expired` | 8.0 |
| EX 13.9 | `BucketListBuilder.expiredListBuilder` | 7 |
| EX 13.10 | S-07 Expired row accessibility label; `isInExpired` for count and filter | 5.1, 8.1 |
| EX 13.11 | Someday with `expiredDayKey` maps to nil | 3 |
| EX 13.12 | Bucket deletion ends its tasks' undo toasts; undo refuses a bucket-less restore (now decided, AC-51) | 5.5, 6.11, 6.12 |

Added from the decisions, beyond those lists: `UndoPayload.skippedSuggestion` (PL: Skip shows an undo toast), title trimming (AC-49), case-only rename (AC-50), DP-1 / DP-2 / DP-3, no "Send back to bucket" on Done-section tasks, the launch load failure (5.6), and `PersistenceService` opening the store lazily.

Follow-ups for the owners of other TSDs (not edited here):
- PL TSD: define the `.skippedSuggestion` undo helper and the skip toast (PL AC-7, AC-45); remove `leavePlanning` and the S-03b `onFlowClosed` hook, since closing planning now leaves untouched suggestions alone (PL AC-8, AC-47). `undo(_:)` now calls `recordDataChange()` after the restore succeeds rather than before it (5.2, 5.4); the PL helper needs no change for this.
- SP TSD: the launch alert copy is "Can't open your tasks" (SP AC-66), not "Couldn't open your tasks"; its open point 1 is answered by the decision and by 5.6 here.

---

## 13. Fit with PATTERNS.md

- Layers, one feature protocol per screen, conformance in `CoreInteractor+<Feature>.swift`, CoreInteractor.swift holds only stored managers and `init`, shared logic in private helper extensions: as in PATTERNS 1 to 3.
- Three model kinds kept apart; no `@Query`; persistence CloudKit-compatible, including the two new planning fields (PATTERNS 4).
- No Manager calls another; cross-Manager steps are orchestrated in CoreInteractor (9.3). Which bars to end is a Policy decision in CoreInteractor; `TransientBarManager` only stores and times bars.
- Policies pure, time passed in, called only by CoreInteractor (PATTERNS 5). ViewModels read limits from entity constants, never from a Policy. The "Add to this sprint?" offer is produced by a Policy and surfaced through CoreInteractor, as PATTERNS 5 asks for V1 suggestions.
- The lazy store open in `PersistenceService` is a Service concern (framework wrapper), with no app logic.
- Services `AccessibilityService` and Manager `TransientBarManager` follow PATTERNS 2 and 9 naming; no third-party dependency; no sync; no notifications.
- Placement: the overlay sits in `Features/Suggestions/` because it hosts the O-2 suggestion; `AppLaunchInteractor` sits in `Features/App/` beside the root view. If the reviewer prefers different folders, this is a file move, not a design change.

Therefore no ADR.

---

## 14. Resolved and open points

Answered by the decisions of 2026-12-28 (previously listed as interpretations):
1. "Deadline newly set or changed" means the deadline date changed. Changing only Firm to Soft on the same date does not offer (6.6).
2. Titles are trimmed of leading and trailing spaces; a title of only spaces counts as empty (now BT 3.2, AC-7, AC-49; 6.2).
3. The last used bucket is the bucket of the most recently created task; moving a task does not change it (6.4).
4. The offer memory is per task and per date: a date offered and not accepted is never offered again for that task, even if the deadline moves away and back (6.6).
5. Renaming a bucket to a different letter case of its own name is accepted (AC-50; 6.1).
6. Deleting a bucket ends the pending undo toasts of its tasks (AC-51; 5.5). This also answers EX TSD open point 3.
7. Done-section tasks have no "Send back to bucket" (8.4).
8. The store failing to open at launch shows "Can't open your tasks" with "Try Again" and nothing about lost data (5.6).
9. DP-1 A (stay on S-07), DP-2 B (Firm footer), DP-3 B (live counter) are built (8.1, 8.3, 8.4).

Open, for the product owner (no FSD text changed):
1. **A deleted bucket's name taken while its undo toast is pending.** Without assistive technology, the user can delete "Work" and create (or rename another bucket to) "work" within 6 seconds. Undoing the deletion would then create two buckets with the same name, against AC-21. Options:
   - A (built, recommended): creating or renaming a bucket to that name ends the deletion's undo toast, as a bucket deletion ends its tasks' toasts (5.5 item 2).
   - B: keep the toast, and refuse the undo when tapped (it disappears without restoring).
   The guard (6.12) is built under both options. If B is chosen, only the call to `barsEndedByBucketName` is removed.
2. **The Firm footer and the bucket order.** DP-2's footer says Firm deadlines are "listed first on their date". That holds in the sprint check, planning and Expired (Firm first), but not in a bucket or My Sprint, which BT 3.2 and the decisions order by deadline then creation date only. Options:
   - A (recommended): keep the orders; reword the footer to "Firm deadlines are labelled, and listed first on their date when you wrap up a sprint." Copy change only.
   - B: add Firm-before-Soft to `bucketOrder` too. This changes approved FSD ordering (BT 3.2, AC-25; SP Next sprint order) and needs an FSD change.
   Built as the decided footer text until answered.
