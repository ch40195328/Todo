# Iteration 3: time (rollover, expiry, the Expired bucket) (scope and ownership)

Goal: the sprint moves forward on its own and missed deadlines have a calm home. After this iteration, going to bed on the last day of a sprint and opening the app the next morning shows a new sprint with unfinished tasks carried, and tasks past their deadline sit in Expired, where they can be extended, finished or deleted.

Branch: `feature/i03-time`. Two parallel tracks, each with a developer and a test-engineer. Tests are back in this iteration, **functional only** (owner's instruction): rules, state changes, data integrity, flows. No accessibility, VoiceOver, Dynamic Type, audit, layout, or copy-only tests. Test-engineers write from the FSD ACs and TSDs, never from the implementation. At most one UI test per track.

Sources: `docs/tsd/sprints.md` ("SP TSD") sections 4.2, 5.3, 5.4, 6.1, 6.2, 9.3; `docs/tsd/expired-bucket.md` ("EX TSD"); `docs/tsd/buckets-and-tasks.md` ("BT TSD") 5.5 and the Expired parts; UX specs `docs/design/ux/expired-bucket.md`, `sprints.md`; `docs/design/ux/APP-FLOW.md` (S-07 Expired row, S-10, S-11, S-12, O-5 evaluation variant, O-6, 4.4, 4.5, Global states); FSDs; `docs/DECISIONS.md` (wins); `docs/arch/PATTERNS.md` (law); `docs/iterations/iteration-02.md` (what exists, known issues).

## Track A: day evaluation and rollover
- `SprintWindowPolicy.advance(_:today:)` (the sprint containing today, previous start recorded, never moves back, AC-41, AC-42, AC-67), `SprintRolloverPolicy.normalize` (carry once with count +1; a task that sat in a passed Next sprint section moves in with its count kept, AC-57; done tasks leave, AC-32; no-sprint tasks untouched, AC-15).
- `CoreInteractor+DayEvaluation`: `runDayEvaluation()`, `evaluateDay()` (never throws, sets the evaluation issue when a write that includes an expiry fails), `ensureDayEvaluated()`, `currentSchedule()`. Order: advance the schedule, expire tasks (Track B's `ExpiryPolicy`), then carry. Compare-and-set writes through `SprintManager.replaceSchedule(expected:with:)` and `TaskManager.replaceIfUnchanged`, so a user edit during evaluation is never overwritten. Idempotent, never ends a toast. Triggers: launch, foreground, midnight (AC-54, AC-55). Call `ensureDayEvaluated()` before every sprint or task command and `updateTask`/`createTask` (files `+SprintCommands`, `+TaskCommands`, `+TaskEditor`, `+Undo`: Track A edits only the calls).
- Snapshot gating on `evaluatedThrough >= today` for My Sprint and the picker (SP TSD 5.4), the header after rollover, the "Carried once" / "Carried 2 times" text on rows in My Sprint (SP AC-40, `SprintRowDisplayMapper`), the "Done" section clearing.
- `DayManager` evaluation issue plumbing (`setEvaluationIssue`, `evaluationIssueUpdates`), `AppLaunchInteractor` additions (`dayEvaluationIssueUpdates`, `retryDayEvaluation`, `dismissDayEvaluationIssue`), `RootViewModel.issueAlert` (O-5 evaluation variant: "Couldn't save" / "Some tasks couldn't be updated for today. Try again.", Try Again and OK).
- ACs: SP AC-10, AC-11, AC-15, AC-32, AC-33, AC-36 (expiry leaves the sprint, together with Track B), AC-40, AC-41, AC-42, AC-45, AC-49, AC-54, AC-55, AC-57, AC-60 (no card; only the day rule), AC-67; BT AC-36 (done outside a sprint never reappears).

## Track B: the Expired bucket
- `ExpiryPolicy` (`expire(_:today:)`: open Firm or Soft task whose deadline day is before today, sets `expiredOn`, clears sprint membership and carried count, idempotent, never marks done), `TaskRecord.expiredOn` mapping in `TaskRecordMapper`, `Task.expiredOn`, queries (is expired, days overdue, quick-option dates).
- Expired list (S-10): most overdue first, then Firm before Soft, then oldest created; rows "Due 3 days ago" (date when the day count is zero or less); actions mark done, delete (undo toast), extend; the count badge and the Expired row first in My Buckets, shown only when non-empty (S-07); the bucket cannot be renamed or deleted.
- Extend (S-11): +1 day, +1 week (from today), a date picker (no day preselected, today or later), the deadline type may change including to Someday; the task returns to its original bucket, not to a sprint; the confirmation bar after extending (O-6, `TransientBar.Kind.extendConfirmation`) or the "Add to this sprint?" offer when the new date is inside the current sprint; the extend sheet names the task except when opened from inside the edit sheet.
- Expired task details (S-12): edit title and effort only; deadline only through Extend; an open task edit sheet switches in place to S-12 when its task expires (EX AC-48, BT AC-48); typed text kept.
- Expired tasks in `+BucketList` deletion summary (counts of tasks in Expired), bucket deletion removes them too.
- ACs: EX AC-1 to AC-52 (all those not about the wrap-up card, sprint check or planning), BT AC-47, AC-48.

## Not in this iteration
The wrap-up card, sprint check, planning, Sprint settings, the bucket detail More menu, accessibility test work.

## Ownership
| Area | Owner |
|---|---|
| Shared stubs, `CoreInteractor.swift`, `AppComposer`, `PersistenceSchema`, `MyApp` wiring, entities, protocols | Stub step, then lead only |
| Track A | `CoreInteractor+DayEvaluation`, `SprintRolloverPolicy`, `SprintWindowPolicy.advance`, `SwiftDataSprintManager` (CAS), `TaskManager.replaceIfUnchanged`, `DayManager` issue plumbing, `AppLaunchInteractor` and `RootViewModel`/`RootView` alert, `SprintRowDisplayMapper` carried text, `+MySprintSnapshot` gating, the `ensureDayEvaluated()` call sites in `+SprintCommands`, `+TaskCommands`, `+TaskEditor`, `+Undo`, tests for these |
| Track B | `ExpiryPolicy`, `Features/Expired/*`, `CoreInteractor+Expired*`, `TaskRecordMapper` `expiredOn`, `BucketListDisplayMapper` and `BucketListView` Expired row, `TaskEditorViewModel` expired mode (switch in place), `TransientBarsDisplayMapper` extend confirmation, `SprintOfferPolicy` extend context, tests for these |

Cross-track calls are fixed in the stubs. A track needing a shared file or the other's file stops and reports.

## Ownership decisions after the stubs (binding)
- The expired guard in `SprintMembershipPolicy.pull` (SP AC-37: an expired task cannot be pulled, `expiredCannotBePulled`): **Track B**, together with `PullCandidatePolicy` excluding expired tasks.
- `CoreInteractor+TaskEditor.swift` and `TaskEditorViewModel*`: **Track B** (expired mode, the snapshot's `isExpired` and `overdue`, the switch in place), including the `ensureDayEvaluated()` calls inside `createTask` and `updateTask`. Track A does not edit these two.
- `ensureDayEvaluated()` call sites in `+SprintCommands`, `+TaskCommands`, `+Undo`: **Track A**.
- Test fakes: Track A's test-engineer owns and extends the shared fakes `FakeSprintManager`, `FakeDayManager`, `FakeTaskManager` (real compare-and-set behavior for `replaceSchedule` and `replaceIfUnchanged`), `FakeAppLaunchInteractor`. Track B's test-engineer must not edit those; it creates its own fakes with unique names (`FakeTaskManagerForExpired`, `FakeExpiredListInteractor`, `FakeExtendInteractor`, etc.).
- `IterationThreeCompat.swift` (default no-op members for fakes) stays; a fake that declares a member itself overrides it.
