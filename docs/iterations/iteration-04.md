# Iteration 4: the wrap-up (card, sprint check, planning)

Branch: `feature/i04-wrapup` (stubs `d0c0a4c`, four tracks merged). Merged into `dev`.
Process: shared stubs, then four agents in parallel (a developer and a test-engineer per track). Tests were functional only (owner's instruction): no accessibility, layout or copy-only tests.

## What it is
- **The card:** on the check day, My Sprint shows a "Wrap up this sprint" card (or "Plan next sprint" when only suggestions are left). The check day is `min(ceil(0.9 x days), days - 1)`: day 6 of 7, 13 of 14, 19 of 21, 26 of 28. "Not now" makes it a compact row; it never returns to full for that sprint. It appears later in the check period if something arrives after the day began, shows "Nothing left to decide." when everything is handled, and stays visible until the sprint ends (also after a clock set back, where an open check closes). It is recorded even if My Sprint is never opened.
- **Sprint check (S-03a):** for each unfinished task of the sprint: Done, Carry to next sprint (count +1, the task goes to the Next sprint section), or Send back to bucket (count reset). Choices apply at once, no toast, each evaluates the day first. Order: date, Firm first, oldest created.
- **Container (S-03):** one navigation stack; the card opens the check when something is unfinished, else planning; Close on every step; closes by itself when the sprint ends.
- **Planning (S-03b):** suggestions are unfinished Firm or Soft tasks with a deadline inside the next sprint (last day included) that are in no sprint, not expired, not skipped; Add pulls into the next sprint (one write, toast "Added to next sprint" with Undo), Skip hides it for that sprint (one write, toast "Skipped “…”" with Undo). Closing planning decides nothing: untouched suggestions stay listed. The total counts only tasks already in the Next sprint section. "Add other tasks" opens the picker with the next sprint fixed (Back acts as Cancel). Empty states: Nothing due, All suggestions handled., No tasks yet.
- **This-sprint planning:** days 1 and 2 of a sprint after the first, from the More menu ("Plan this sprint"); never in sprint 1; the total counts done tasks.
- **More menu in My Sprint** with "Plan next sprint" or "Plan this sprint".

## Not in this iteration
Sprint settings (S-06), the bucket detail More menu, VoiceOver focus work, accessibility tests.

## Try
1. Easiest: in the simulator, onboard with a 1-week sprint, add a few tasks (some Firm with a deadline in 8 to 14 days from now), pull two into the sprint. Move the device date forward to day 6 of the sprint: the card appears on My Sprint.
2. Open the card: check each task (Done, Carry, Send back). After the last one: "Nothing left to decide.".
3. Plan next sprint: Add one suggestion (toast, Undo it), Skip another (toast, Undo), tap "Add other tasks", pick a task.
4. Close planning without touching a suggestion, reopen the card: it is still listed.
5. Move the date to the next sprint's day 1: the More menu says "Plan this sprint".
6. Move the date back before day 6: the card stays, tapping it closes at once.

## Verified
- 1,067 unit tests, 0 failures (earlier 707 plus the new Track A and B tests and the developers' own), run on the merged code.
- UI tests: 8 ran, 0 failures, with the accessibility class excluded (as in iteration 3).
- Build: zero warnings, app and both test targets.

## Known issues
1. **The accessibility UI audit test (onboarding) still fails** ("Hit area is too small"). Decision pending: delete the accessibility tests or fix what they found.
2. **No UI test reaches the check day, planning or rollover** (a fixed test clock cannot cross days in one launch; the UI store is in memory). Those flows are covered at unit level only; please try them by hand.
3. A choice made after the sprint ended throws `checkNotAvailable` (SC TSD 6.5), `noLongerUndecided` when the task itself was decided or expired meanwhile.
4. After a clock set back, tapping the still-visible card opens a sheet that closes immediately (the check is not available outside its period).
5. Open files over the 150-line target: `TaskEditorViewModel.swift` (about 300 lines, Swift keeps its `private(set)` setters in one file), `PlanningViewModel.swift` (168), `SwiftDataTaskManager.swift` (177).
6. No architect or flow review has run since iteration 1.
7. Project-level deployment target is still 27.3.

## Decisions taken
- Clock set back before the check day: the card stays in its current state until the sprint ends; an open check closes (DECISIONS 2026-12-28, over SC TSD 7.4).
- Accepting a suggestion and skipping are one write each; undo targets the planned sprint even after a rollover.
- Planning's this-sprint range starts today even when the clock is set back before the sprint start.
