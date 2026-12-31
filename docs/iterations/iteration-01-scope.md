# Iteration 1: capture (scope and ownership)

Goal: after this iteration the user can create, rename and delete buckets, create and edit tasks in them, and the app has its tab shell, launch alert and day-change handling. No undo toasts, no delete or mark done for tasks, nothing sprint-related.

Branch: `feature/i01-capture`. Two parallel tracks, each with a developer and a test-engineer. Sources: `docs/tsd/buckets-and-tasks.md` ("BT TSD"), `docs/tsd/sprints.md` ("SP TSD"), the UX specs `docs/design/ux/buckets-and-tasks.md` and `sprints.md`, `docs/design/ux/APP-FLOW.md`, FSDs, `docs/DECISIONS.md` (wins), `docs/arch/PATTERNS.md` (law). Deviations from earlier iterations are recorded in `docs/iterations/iteration-00.md`.

## Part A: carry-over fixes (Track 1)
1. `RootBuilder(interactor:onboarding:mySprint:...)` takes destination closures; `AppComposer` or `MyApp` builds the child builders from `core` (architect B1, iteration 0).
2. A UI test launched with `-AppleLocale en_US` proving production dates follow the device locale.
3. `DayFormatter`: set `locale` before `calendar`; never return `""` for an invalid day; reuse the `DateFormatter`.
4. Doc comment on builders: closures run inside `body`, they must not do real work.
5. Project-level deployment target 27.3 is left (do not edit the project file; report it).

## Part B: app shell, launch, day (Track 1)
- Tab bar with My Sprint and My Buckets (APP-FLOW 1.1). My Sprint keeps its iteration 0 content.
- Launch alert "Can't open your tasks" with "Try Again" (SP AC-66; RootViewModel route `.loadFailed`, launchAlert; AppLaunchInteractor retry).
- Day changes: `DayManager.dayUpdates()` and `appDidBecomeActive()`, a midnight timer and `TimeChangeService`; the onboarding rows and the My Sprint header update (SP AC-41 header part, AC-42, AC-54, AC-55). No rollover (no tasks in sprints yet).
- Inbox seeded once at first launch, never again (BT AC-17, AC-31).

## Part C: buckets (Track 1)
My Buckets list (S-07), bucket name sheet (S-09, create and rename), delete with confirmation showing the task count (no undo this iteration). ACs: BT AC-1 to AC-5, AC-16, AC-17, AC-19, AC-21, AC-22, AC-23 (bucket name part), AC-30, AC-31, plus the S-07 states in the UX spec. Owns: `BucketManager`, `BucketNamePolicy`, `DefaultBucketPolicy`, bucket persistence record, the live counter (DP-3).

## Part D: tasks (Track 2)
Bucket detail (S-08, tasks list ordered by deadline then creation date, Firm label, empty state) and the task editor (S-05: new and edit, from My Buckets): focused title, effort chips (1 to 10, shown as hours, "10h+"), deadline type chips (Firm, Soft, Someday), date picker with no day preselected and no past dates, bucket chip, Firm footer, counters, discard confirmation, save errors keeping typed text. ACs: BT AC-6 to AC-14, AC-18, AC-20, AC-23 (title part), AC-24, AC-25, AC-26. Owns: `TaskManager`, `TaskDraftPolicy`, `EffortPolicy`, `TaskOrderingPolicy`, task persistence record. Not in scope: delete task, mark done, undo, sprint badge, "Add to sprint", the "Add to this sprint?" bar.

## Ownership (no agent edits another track's files; shared files are lead-only)
| Area | Files | Owner |
|---|---|---|
| Shared (stubs by lead, changes only by lead) | `Domain/CoreInteractor/CoreInteractor.swift`, `App/AppComposer.swift`, `MyApp.swift` wiring of cross-track closures, `Data/Persistence/PersistenceSchema.swift`, `Domain/Entities/*` (Bucket, Task, Effort, Deadline, errors), Manager and feature protocols, `ToDoSprintTests/Fakes/` base fakes | Lead |
| Track 1 | `Features/App/*`, `Features/Buckets/BucketList*`, `Features/Buckets/BucketName*`, tab shell, `CoreInteractor+AppLaunch/+BucketList/+BucketName`, `Data/Managers/SwiftDataBucketManager`, `DayManager`, `TimeChangeService`, `BucketNamePolicy`, `DefaultBucketPolicy`, onboarding day-change, matching tests | Track 1 |
| Track 2 | `Features/Tasks/*`, `Features/Buckets/BucketDetail*`, `CoreInteractor+BucketDetail/+TaskEditor`, `Data/Managers/SwiftDataTaskManager`, `TaskDraftPolicy`, `EffortPolicy`, `TaskOrderingPolicy`, matching tests | Track 2 |

Cross-track navigation is by closures fixed in the stubs: `BucketListBuilder` takes a closure that builds Bucket detail; `BucketDetailBuilder` takes a closure that builds the task editor sheet. The lead wires them in `AppComposer` after merging. Each track tests its side with a fake closure.

If a track needs a change in a shared file, it stops and reports; the lead makes it.
