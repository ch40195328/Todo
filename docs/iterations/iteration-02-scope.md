# Iteration 2: the sprint board and task actions (scope and ownership)

Goal: the daily loop works. Pull tasks into this or the next sprint, see them in My Sprint, mark them done and undone, send them back, create tasks from My Sprint, delete tasks, and undo mistakes with the toast.

Branch: `feature/i02-sprint-board`. Development only: no new tests are written and no test runs are part of the agents' work (owner's instruction); agents keep existing tests compiling with the smallest edits and say so. Two parallel tracks, one developer each. Sources: `docs/tsd/buckets-and-tasks.md` (BT TSD), `docs/tsd/sprints.md` (SP TSD), UX specs `docs/design/ux/buckets-and-tasks.md` and `sprints.md`, `docs/design/ux/APP-FLOW.md`, FSDs, `docs/DECISIONS.md` (wins), `docs/arch/PATTERNS.md` (law), `docs/iterations/iteration-01.md` (what exists and its known issues).

## Track 1: task actions, undo toasts, sprint badge
- Undo infrastructure (BT TSD 5.2, 5.4, 5.5, 6.10 to 6.12, 8.5): `TransientBarManager`, `AccessibilityService`, `TransientBarTimingPolicy` (6 seconds, or until the next data change with VoiceOver or Switch Control), `UndoInvalidationPolicy`, `UndoGuardPolicy`, `TransientBarsViewModel` and the overlay (glass toast, stacked up to three, "2 more"), toast copy (APP-FLOW O-1), `recordDataChange()` on every data-changing method.
- Task commands in `CoreInteractor+TaskCommands`: `deleteTask` (no confirmation, undo toast), `markDone` (in the active sprint: moves to the Done section, no toast; in no sprint: leaves the view, toast with undo), the undo restore rules (BT 5.4.2), bucket-delete undo restoring tasks and sprint membership, bucket deletion ending the undo toasts of its tasks (BT AC-51).
- The "Add to this sprint?" offer bar after save (D-4 A, BT AC-39, AC-40, AC-44, AC-45; `SprintOfferPolicy`): it calls Track 2's `addToSprint`.
- Bucket detail rows: done button, swipe and context actions (done, delete, "Add to sprint" menu item that calls the interactor), the sprint badge ("This sprint" / "Next sprint", BT AC-29, AC-37, AC-42), `TaskRowDisplayMapper` contexts.
- ACs (BT): AC-15, AC-27, AC-28, AC-29, AC-32 to AC-37, AC-39, AC-40, AC-42 to AC-45, AC-47, AC-51; (SP): AC-53 (toast timing), AC-35 (delete removes from the sprint), AC-64 toast part.

## Track 2: the sprint board
- Sprint membership on the task (`SprintMembership`, placement, carried count field present but rollover not built), `SprintManager` unchanged except what the board needs, `TaskManager` methods for batch updates (`update([Task])`).
- Policies: `SprintPlacementPolicy`, `SprintMembershipPolicy` (pull, sendBack, markNotDone), `SprintBoardPolicy`, `SprintEffortPolicy` (with the "+" rule), `PullCandidatePolicy`.
- CoreInteractor: `+SprintCommands` (`addToSprint(_:slot:)`, `sendBackToBucket`, `markNotDone`, `placeInActiveSprint`), `+MySprintSnapshot`, `+AddTasksPicker`.
- My Sprint (S-02): header, effort line, This sprint, Next sprint and Done sections, the task rows and row actions (done, un-done by the checkmark, send back, delete, edit), empty states, "New task" and "Add existing tasks", the toolbar ("+", "Add existing tasks"), `MySprintViewModel`/`MySprintView` extended, `MySprintInteractor` completed.
- Add tasks picker (S-04): the sheet with the "This sprint / Next sprint" control, multi-select, one save.
- Create a task from My Sprint (task editor origin `.mySprint`, placed in the active sprint, AC-19 to AC-22); `Add to sprint` two-choice dialog (O-3) used from My Buckets rows (the menu item is owned by Track 1's row UI; the dialog and the interactor call are Track 2's).
- ACs (SP): AC-12 to AC-25, AC-31, AC-33, AC-34, AC-38, AC-39, AC-43, AC-44, AC-47 (done tasks leave with the bucket), AC-48, AC-52, AC-56, AC-63, AC-65; (BT): AC-38, AC-46.

## Not in this iteration
Carried marks and counts, rollover at the sprint end, the Expired bucket, expiry, the wrap-up card, sprint check and planning, stacked-toast refinements beyond the basic stack, Sprint settings (S-06), the bucket detail More menu, any test work.

## Ownership
| Area | Owner |
|---|---|
| Shared stubs (entities, protocols, Manager protocols, `CoreInteractor.swift`, `AppComposer`, `PersistenceSchema`, `MyApp` wiring, existing tests and fakes compile fixes) | Stub step, then lead only |
| Track 1 | `Features/Shared/TransientBars*`, `Data/Managers/TransientBarManager*`, `Data/Services/AccessibilityService*`, `CoreInteractor+TaskCommands`, `+Undo*`, `+SprintOffer*`, `TransientBarTimingPolicy`, `UndoInvalidationPolicy`, `UndoGuardPolicy`, `SprintOfferPolicy`, `Features/Buckets/BucketDetail*` row UI, `TaskRowDisplayMapper` contexts |
| Track 2 | `Features/Sprint/*` (My Sprint, picker), `CoreInteractor+SprintCommands`, `+MySprintSnapshot`, `+AddTasksPicker`, sprint policies, `SwiftDataTaskManager` sprint fields, task editor origin `.mySprint` in `Features/Tasks/` (only the origin-specific parts) |

Cross-track calls are fixed in the stubs. If a track needs a change to a shared file or the other track's files, it stops and reports.

## Ownership decisions after the stubs (binding)
- `CoreInteractor+TaskEditor.swift`, `Features/Tasks/TaskEditor*` (ViewModel, View, display, `.mySprint` caption, the editor action list of BT 8.4: done, delete, add to sprint, send back, mark not done), the "Add to this sprint?" offer: **Track 1**. For origin `.mySprint`, Track 1 calls `placeInActiveSprint(_:)` (Track 2 implements it in `+SprintCommands`).
- `CoreInteractor+BucketDetail.swift` (placement, open and done filter), `TaskRecordMapper`, `SwiftDataTaskManager` including `update([Task])` and `restore([Task])`, `SprintRowDisplayMapper` (`.mySprint` and `.picker` rows, new file): **Track 2**.
- `CoreInteractor+BucketList.swift` (open counts, `doneInSprintCount`, bucket-delete undo, ending bars), `TaskRowDisplayMapper` for `.myBuckets`, `TaskRowView`, `BucketDetail*` View and ViewModel: **Track 1**.
- Accepting the sprint offer is ONE write (BT TSD 5.3): Track 1 calls `SprintMembershipPolicy.pull` (Track 2) and then `taskManager.update([task])` once, with the ignored day removed in the same update.
- My Sprint VoiceOver announcements ("<title>, marked done" etc., SP UX 3.3 to 3.5): Track 2 adds properties to `MySprintViewModel`.
- Track 2 must call `recordDataChange()` (from `+UndoDataChange`, Track 1) after every successful write in `+SprintCommands`.
- Shared files remain lead-only; stubs exist for all cross-track calls.
