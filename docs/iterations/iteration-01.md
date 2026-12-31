# Iteration 1: capture

Branch: `feature/i01-capture` (stubs `5d32478`, final merge `442b361`). Merged into `dev`.
Process: shared stubs by a developer agent, then two parallel tracks. Track 1: app shell, launch, day changes, buckets. Track 2: bucket detail and the task editor. Mid-iteration the owner asked to stop all test work and finish development only, so the test side is incomplete (see below).

## What it is
After iteration 0 (onboarding and an empty My Sprint), the app now has:
- A tab bar: My Sprint and My Buckets.
- The launch alert "Can't open your tasks" with "Try Again".
- Day changes: the My Sprint header and the onboarding rows follow midnight, clock changes and returning to the app.
- The Inbox, seeded once at first launch and never again.
- Buckets: list, create, rename (including a case-only rename), delete with a confirmation that shows the task count. Names are trimmed, unique ignoring case, "Expired" is reserved, 40 characters max, with a live counter.
- Bucket detail with tasks ordered by deadline then creation date and the empty state.
- The task editor (new and edit): focused title, effort chips (1 to 10, shown as hours), deadline type chips, a calendar with no day preselected and no past days, a bucket chip (a bucket can be created inline when none exists), the Firm footer, counters, and the discard confirmation (Cancel or swipe down).
- Test support: the `-ui-testing-today yyyy-MM-dd` launch argument (fixed clock), used together with `-ui-testing`.

Not in this iteration: undo toasts, delete task, mark done, anything sprint-related (pull in, board, rollover), the bucket detail More menu.

## Size
109 production files, about 5,000 lines (largest `TaskEditorViewModel.swift`, 200 lines). 76 test files.

## Try
1. Launch (simulator or device), choose a sprint length, Start.
2. Tab "My Buckets": the Inbox is there with an invitation to add a first task.
3. Create a bucket "Work" with "+", rename it by swiping, try "work" (duplicate), try "Expired" (reserved), try 41 characters.
4. Open a bucket, add a task: title only, then one with effort 3, Firm and a date. Try an empty title. Type text and swipe down or Cancel: the discard prompt appears.
5. Edit a task and move it to another bucket.
6. Delete a bucket with tasks: the confirmation shows the count.
7. Quit and relaunch: everything is still there.
8. Set the largest text size: titles never truncate.

## Review results
- Architect: CHANGES REQUESTED at `e57b6e7` (2 Blocking, 9 Should fix, 13 Nits). `docs/reviews/feature-i01-capture.md`.
- Flow: CHANGES REQUESTED at `e57b6e7` (3 Blocking, 8 Should fix, 7 Nits). `docs/reviews/feature-i01-capture-flow.md`.
- Addressed in code afterwards (not re-reviewed): one serialized stream merge (the old pair had an ordering race), the delete confirmation independent of handler order, the swipe-down discard prompt, the first-task invitation only for a lone empty Inbox, shared copy and counter helpers, `today` carried in the bucket detail snapshot, a VoiceOver announcement when a task moves bucket, the Rename swipe tint, the Keep Editing button on iOS 26, and a scaling onboarding footer.
- Not addressed (owner stopped test work): the test findings (below).

## Tests
- Run in the lead's session before the final fixes: 437 unit tests, 2 failures (wrong expectations, fixed) and a third wrong expectation found by review (fixed); UI tests: 13 run, 2 failed (the onboarding Dynamic Type audit and the Keep Editing button; both received production fixes afterwards, not re-run).
- Not re-run after the final fixes. Run `scripts/verify.sh` (or Cmd-U) on `dev`.
- Track 1's test-engineer was cancelled mid-run: the bucket, policy, CoreInteractor, ViewModel, bucket manager, launch, Inbox and day-manager tests exist; the Track 1 UI flow (rename, duplicate error, cancel delete, create flow) and a few missing tests do not.

## Known issues and decisions
1. **Bucket detail More menu** ("Rename bucket", "Delete bucket", APP-FLOW 1.2 and 1.4) is not built. Deferred; owner to confirm.
2. **First-task invitation edge:** deleting Inbox and creating a new bucket named "Inbox" shows the invitation again (the seeded bucket's id is not stored).
3. **`TaskEditorViewModel.swift` is 200 lines** (Swift's `private(set)` keeps its setters in one file). Getting under 150 needs wider setters or a state helper.
4. **Onboarding Dynamic Type audit:** a fix was made by inspection; unverified.
5. **A task whose date has passed** stays in its bucket until the Expired iteration, and editing it fails with "Pick today or a later date".
6. **Test findings still open:** accessibility audits for the new screens, tests for AC-24 (no past date), AC-16 (offline), renamed bucket in the editor chip, the weak UI check that matches the screen behind the sheet, duplicated fakes across tracks, tests that recompute expected values with production code, a stream-merge test, `SystemTimeChangeService` and DayFormatter invalid-day tests.
7. **Deployment target:** the project-level target is still 27.3 (targets use 26.0).
8. **Doc follow-ups for the architect:** BT TSD 7 builder signatures, `today` in `BucketDetailSnapshot`, SP TSD 5.1 stream merge note.

## Things to know
- The macro plugin fails intermittently inside the agent sandbox ("swift-plugin-server produced malformed response"); agents and the lead built with `'OTHER_SWIFT_FLAGS=$(inherited) -disable-sandbox'` on the command line only. It is not in any script or project file.
- An Xcode edit once added `opaque-folders` to the test target and silently stopped most iteration 0 tests compiling; it was removed. If Xcode adds it again, run the tests and check the count.
