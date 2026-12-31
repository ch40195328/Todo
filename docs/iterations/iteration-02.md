# Iteration 2: the sprint board and task actions

Branch: `feature/i02-sprint-board` (stubs `103c672`, merged tracks `6c7c556`, gap fixes after). Merged into `dev`.
Process: shared stubs by a developer agent, then two parallel developer tracks. Development only, by the owner's instruction: no test-engineer work was merged, no tests were run by the agents, and the last test agent (critical tests only) was stopped before delivering.

## What it is
The daily loop works.
- **Pull tasks into a sprint:** "Add to sprint" on a task in a bucket opens a two-choice dialog (this sprint or next). The Add tasks picker in My Sprint adds several at once, to this or the next sprint, grouped by bucket.
- **My Sprint:** header with the effort line ("9 of 18h done", with "+" when a 10h+ task is included), the sections This sprint, Next sprint and Done, empty states, a toolbar with "+" and "Add existing tasks".
- **Task actions:** mark done (the checkmark), un-done (the checkmark in Done), send back to bucket, delete, edit. Tasks created from My Sprint go into the active sprint.
- **Undo:** a toast for deleting a task, deleting a bucket (restores its tasks and sprint membership), and marking a task done outside a sprint. Six seconds, or until the next data change with VoiceOver or Switch Control. Up to three stack, with an "N more" line. The toast overlay sits above sheets.
- **"Add to this sprint?" bar** after saving a task whose Firm or Soft date falls in the current sprint (one write, never repeated for the same date).
- **My Buckets rows:** done button, swipe and context actions, the sprint badge ("This sprint", "Next sprint"); the task editor has the action list (done, delete, add to sprint, send back, mark not done).
- Bucket create and rename record a data change and end the undo of a deleted bucket with the same name.

## Not in this iteration
Rollover at sprint end and carried counts, the Expired bucket and expiry, the wrap-up card, sprint check, planning, Sprint settings, the bucket detail More menu, VoiceOver focus moving to the next row after a row leaves.

## Try
1. Add a few tasks in Inbox with different efforts and dates (one Firm inside this sprint: the "Add to this sprint?" bar appears).
2. In a bucket, swipe a task: Add to sprint, choose "This sprint". Open My Sprint: it is there, the effort line shows.
3. In My Sprint: "Add existing tasks", pick several, choose Next sprint: they appear under Next sprint (no done button there).
4. Tap a task's checkmark: it moves to Done at once; tap it again: back.
5. Swipe a task: Send back to bucket (no toast); Delete (toast with Undo).
6. Delete a bucket with tasks, confirm, tap Undo within 6 seconds.
7. Mark a task that is in no sprint done (from its bucket): it leaves, with an Undo toast.
8. Relaunch: everything persists.

## Verified and not verified
- Builds with zero warnings (the app and both test targets); the app launches in the simulator (checked on the onboarding screen with the fixed test clock).
- Existing unit tests, run once on the merged code before the final fixes: 437 ran; one iteration 1 test needed updating (a saved task now also records the day the sprint offer was decided), now updated. Not re-run after that edit.
- No iteration 2 behavior has been run or tested: not by agents, not by the lead. The code paths in this report are implemented but unproven.
- UI tests were not run this iteration.

## Known issues
1. Because nothing was run, expect bugs in the new flows; the most likely spots are the toast overlay window (a separate window above the app, tap pass-through, a fixed 64pt gap above the tab bar), the multi-select picker, and the undo restore of a deleted bucket.
2. No day evaluation yet: My Sprint snapshots are not gated on a day check, and a task whose membership names a past sprint shows as "in no sprint" until the rollover iteration.
3. `TaskEditorViewModel.swift` is 241 lines, `SwiftDataTaskManager.swift` 177, `BucketDetailViewModel.swift` 167 (over the 150 target).
4. VoiceOver focus is not moved after a row leaves.
5. The review findings of iteration 1 that were test-only are still open; no review was run for iteration 2.
6. A branch `feature/i02-tests` exists with an unfinished, unmerged critical-tests run (stopped).
7. Project-level deployment target is still 27.3.

## Decisions taken
- Accepting the sprint offer is one write (BT TSD 5.3).
- File ownership split between the tracks; `TaskRowDisplayMapper` hands My Sprint and picker rows to `SprintRowDisplayMapper` (Track 2).
