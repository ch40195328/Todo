# Iteration 3: time (rollover, expiry, the Expired bucket)

Branch: `feature/i03-time` (stubs `5059dff`, four tracks merged, one small fix). Merged into `dev`.
Process: shared stubs, then four agents in parallel (a developer and a test-engineer per track). Tests were functional only (owner's instruction): no accessibility, layout or copy-only tests.

## What it is
- **Rollover:** a new sprint starts at local midnight with the next sprint length. Unfinished tasks are carried into it with their count +1 ("Carried once", "Carried 2 times" on My Sprint rows), once however many sprints passed. A task that sat in a passed Next sprint section moves in with its count kept. Done tasks leave the Done section. Away for several sprints: you land in the sprint that contains today. The sprint never moves back when the clock is set back (the header shows Day 1).
- **Day evaluation:** advance the schedule, then expire tasks, then carry. It runs at launch, when the app returns to the foreground, at midnight, and before every sprint or task command (an action just after midnight lands in the new sprint). It is idempotent, never ends an undo toast, and never overwrites an edit you made while it ran (compare-and-set writes). My Sprint and the picker are not published before it has run for today.
- **Retry alert:** if a write that includes an expiry fails, a "Couldn't save" alert ("Some tasks couldn't be updated for today. Try again.") with "Try Again" and "OK" shows from a window above sheets.
- **Expiry:** an open Firm or Soft task whose deadline day is before today leaves its sprint and goes to Expired (not Someday, not done; today is not expired).
- **Expired bucket:** first row in My Buckets with a count badge, only when it has tasks; it can't be renamed or deleted. The list is ordered most overdue first (then Firm, then oldest created), rows read "Due 3 days ago" (a date after a clock set back). Actions: Mark done, Delete (undo toast), Extend.
- **Extend:** +1 day, +1 week (from today), or a chosen date (today or later), the deadline type may change including to Someday. The task returns to its original bucket, never to a sprint. After it, either the short confirmation bar or, if the new date is inside the current sprint, the "Add to this sprint?" offer, never both.
- **Task details for an expired task (S-12):** title and effort are editable, the deadline only through Extend. An edit sheet open on a task that expires switches in place and keeps what you typed.
- Deleting a bucket also removes its expired tasks; the confirmation counts them.
- Accepting the sprint offer evaluates the day first.

## Not in this iteration
The wrap-up card, sprint check, planning, Sprint settings, the bucket detail More menu, `planningEntry` (AC-60 is only the day rule).

## Try
1. Easiest way to see rollover and expiry: create a task with a Firm date a day or two ahead, change the simulator's date forward (or leave the app and set the device date), and reopen: it is in Expired, "Due 1 day ago". Move the date past the sprint's last day: the new sprint starts, unfinished sprint tasks show "Carried once".
2. Expired list: Mark done, Delete (then Undo), Extend (+1 day, +1 week, a date, Someday).
3. Open a task's edit sheet, then let its date pass (date change while open): it switches to the expired details.
4. Delete a bucket that has expired tasks.

## Verified
- 707 unit tests, 0 failures (the 453 earlier ones plus about 255 new ones, Track A and Track B), run on the merged code.
- UI tests: 8 run, 0 failures, with the accessibility audit class excluded.
- Build: zero warnings, app and both test targets.

## Known issues
1. **The onboarding accessibility audit test fails** (`OnboardingAccessibilityUITests`; the audit now says "Hit area is too small"; before it said Dynamic Type). The owner cut accessibility tests; the test and the underlying issue are still there. Decision needed: delete the accessibility UI tests or fix the issues.
2. No UI test reaches expiry or rollover (a fixed test clock cannot cross midnight in one launch and the UI store is in memory). Those flows are covered at unit level only. Try them by hand (see above).
3. AC-60 only as the day rule; `planningEntry` comes with planning.
4. `TaskEditorViewModel.swift` is 303 lines (Swift keeps its `private(set)` setters in one file); `SwiftDataTaskManager.swift` 177.
5. No review (architect or flow) was run for iterations 2 and 3. Some iteration 1 and 2 review findings are still open.
6. VoiceOver focus after a row leaves, the bucket detail More menu, and Sprint settings are not built.
7. Project-level deployment target is still 27.3.

## Decisions taken
- Done tasks stay as they are at rollover and simply stop counting as the new sprint's (TSD 6.2), they do not "lose membership".
- A failed compare-and-set three times in a row stops the evaluation quietly; the next trigger retries.
- `retryDayEvaluation` clears the issue first so a failing retry shows the alert again.
