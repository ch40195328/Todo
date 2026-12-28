# Proposed Answers to Open Questions

Status: Superseded by DECISIONS.md where they differ (answers recorded in DECISIONS.md on 2026-12-28 by delegation from the product owner)

These are **proposals**, not decisions. Nothing here is recorded in `DECISIONS.md` until the product owner accepts it. They are written against the V1 cut line: single device, no sync, no push notifications, two core views (My Sprint, My Buckets), no priority, no history.

Question numbers refer to the "Open questions" section of each FSD in `docs/fsd/`. Where one answer covers several questions, they are grouped.

## Global rules (apply everywhere)

| # | Proposal | Reason |
|---|----------|--------|
| G1 | **Prompt delivery (Q5):** all prompts are in-app. A single card at the top of My Sprint ("Wrap up this sprint") and a count badge on the Expired bucket in My Buckets. No device permission is needed anywhere in V1. | Push is deferred; the card makes the prompt visible the moment the app opens, and nothing depends on permissions. |
| G2 | **Firm vs Soft (Q1):** both expire. The only difference is emphasis: Firm tasks carry a "Firm" label and are listed before Soft tasks on the same date in planning and the check. | The cheapest difference that is still visible, with no extra rules or notifications. |
| G3 | **Dates:** deadlines are date-only (no time of day), in the device's local time zone. A deadline passes at the end of the deadline day. | Removes time-of-day and daylight-saving edge cases. |
| G4 | **Clock and time-zone changes:** everything is evaluated against today's date each time the app opens. A task never returns from Expired because of a clock change. | Predictable and simple. |
| G5 | **Undo:** deletions (task, bucket) and accepting a suggestion show a short "Undo" toast. Extend, carry and send back have no undo; the user simply does the opposite action. | Cheap safety for the one destructive action. |
| G6 | **No bulk actions in V1** (no "accept all", "carry all", "delete all"). Exception: the task picker for pulling tasks into a sprint allows multi-select. | Principle 5: the user picks. Keeps flows simple. |
| G7 | **Effort display:** shown as hours ("2h"; 10 shows as "10h+"). | One point is about one hour; hours are what people think in. |
| G8 | **No manual reordering in V1.** Default order: tasks by deadline (soonest first, no-deadline last), then creation date; buckets in creation order. | Less UI; ordering is predictable. |
| G9 | **No limits** on the number of buckets, tasks or sprint effort. Names: bucket up to 40 characters, task title up to 120. | Limits would be a decision with no user problem behind it. |

## Buckets and tasks (`buckets-and-tasks.md`)

| Q | Proposal |
|---|----------|
| 1, 2, 14 | Deleting a bucket deletes its open tasks, including any in the sprint and any in Expired. The confirmation shows how many tasks will be deleted. Undo toast applies (G5). |
| 3 | The Expired bucket cannot be renamed or deleted. It is hidden when empty (see Expired Q4). |
| 4 | Duplicate bucket names are not allowed (case-insensitive). "Expired" is reserved. |
| 5 | See G9. |
| 6 | New task defaults: effort 1, deadline none (Someday), bucket = the bucket the user is in, or the last used bucket when created from My Sprint. |
| 7, 8 | Date only (G3). A past date cannot be entered; today is allowed. |
| 9 | Done tasks leave the bucket view. They show in My Sprint's "Done" section until the sprint ends. Tapping a done task un-does it while its sprint is active. |
| 10 | A bucket named "Inbox" is created at first launch. It can be renamed and deleted. Every task must have a bucket; if none exists, adding a task asks to create one inline. |
| 11 | See G8. |
| 12 | See G7. |
| 13 | See G6. |

## Sprints (`sprints.md`)

| Q | Proposal |
|---|----------|
| 1 | Sprint length is a whole number of weeks, 1 to 4. Default 2. |
| 2 | Onboarding cannot be skipped, but 2 weeks is preselected, so it is one tap. |
| 3 | The first sprint starts the day onboarding finishes, whatever weekday. Sprints start and end at local midnight and run back to back. |
| 4 | The length setting lives in a settings screen reached from My Sprint. Changes apply from the next sprint. |
| 5 | My Sprint header shows "Day 5 of 14 · ends Sat 12 Jan". |
| 6 | No backfill for sprints that passed unseen. On open, the current sprint is the one containing today. Undecided unfinished tasks from the missed sprints are carried into the current sprint once, marked "carried". Nothing else is shown about the missed sprints. |
| 7 | See G4. |
| 8 | A task in the active sprint shows a small sprint badge in My Buckets. |
| 9 | Pull-in works from both places: a "Add to sprint" action on a task in My Buckets, and an "Add tasks" picker in My Sprint (multi-select, G6). |
| 10 | Yes. Tasks can be added to the next sprint at any time, through the same actions, and appear under a "Next sprint" section in My Sprint while the current sprint runs. Planning is not the only way in. |
| 11 | No. An expired task must be extended first, then pulled in. |
| 12 | Silent. No message when pulling in a task whose deadline is after the sprint or already passed (it cannot be passed, see Buckets Q8). |
| 13 | A task can be removed from the sprint at any time. The action is called "Send back to bucket", the same as in the check. |
| 14 | Deleting a task or its bucket removes it from the sprint. |
| 15 | See Buckets Q9. |
| 16 | Order: not done before done, then G8. |
| 17 | My Sprint shows "9 of 18h done". No capacity, no warnings. Planning shows the total effort of the sprint as tasks are added. This answers open Q2: yes. |
| 18 | Preselected bucket is the last used one (Inbox at first). If none exists, the user is asked to create one. |
| 19 | No ending early, restarting or pausing sprints in V1. |
| 20 | See G9. |
| 21 | See G7. |
| 22 | No sprint history in V1. |

## Sprint planning (`sprint-planning.md`)

| Q | Proposal |
|---|----------|
| 1, 3, 18 | Planning shares one flow with the check: the "Wrap up this sprint" card opens the check first, then planning for the next sprint. Planning is available from the check day until the end of the next sprint's second day, and from a "Plan" action in My Sprint at any other time. Dismissing is remembered; the user can reopen it. No summary is shown afterwards. |
| 2 | See G1. |
| 4 | If nothing has a deadline in the next sprint, no card appears for planning. It is still available on request. |
| 5 | At the end of onboarding, planning for the first sprint is offered once, with a clear "Skip". |
| 6 | See G2. |
| 7 | Expired tasks are not suggested. Tasks due just after the sprint ends are not shown. |
| 8 | A task already in the current sprint is not suggested. Unfinished tasks of the ending sprint are handled only by the check. |
| 9 | Suggestions are ordered by deadline date; Firm before Soft on the same date. |
| 10 | See Sprints Q17. |
| 11 | Accepted tasks live in the "Next sprint" section of My Sprint. |
| 12 | Accepting can be undone (G5). Ignored tasks are not suggested again for the same sprint. |
| 13 | See G6: no "accept all". |
| 14 | Planning can only add existing tasks. New tasks are created in My Sprint or My Buckets. |
| 15, 16 | See G3, G4. A deadline on the last day of the sprint counts as within it. |
| 17 | See G9. |

## Sprint check (`sprint-check.md`)

| Q | Proposal |
|---|----------|
| 1 | See G1. |
| 2 | Day-based. The check opens at the start of day `ceil(0.9 × length in days)`: day 13 of a 14-day sprint, day 7 of a 7-day sprint. |
| 3 | A dismissed check can be reopened until the sprint ends. After the sprint ends, see Q17. |
| 4 | Carried tasks appear in the "Next sprint" section of My Sprint, marked "carried". They show the sprint badge in My Buckets. |
| 5 | Planning follows the check as one flow (see Planning Q1). Carried tasks are already included in the next sprint. |
| 6 | If every task is done or the sprint is empty, the check is not offered and nothing is shown. |
| 7 | No early start. The check is offered from the 90% day. |
| 8 | No extra summary beyond the effort line in My Sprint (Sprints Q17). |
| 9 | Order by deadline, Firm first on the same date (G8, G2). |
| 10 | Done in the check behaves like done anywhere else (Buckets Q9). |
| 11, 12 | A carried task shows "carried" and how many times. No limit and no message about repeated carries. |
| 13 | Same action, same name: "Send back to bucket" (Sprints Q13). |
| 14 | See G6. |
| 15 | A choice applies immediately. It can be changed by taking the opposite action, with the undo toast available. |
| 16 | The three choices are shown equally, with none emphasised. |
| 17 | **Most important.** Unfinished tasks with no decision when the sprint ends are carried into the next sprint, marked "carried". Nothing is lost or deleted, nothing is silently dropped, and the user can send any of them back. |
| 18 | See Sprints Q6: carried once into the current sprint. |
| 19 | A task whose deadline passes mid-sprint moves to Expired and leaves the sprint. It is not listed in the check. |
| 20 | Firm tasks are labelled and listed first (G2). Tasks due just after the sprint are not highlighted. |
| 21 | Tasks added after the check began appear in the check only if the sprint is still active and they are unfinished. No new prompt. |
| 22 | No outcome summary. |
| 23 | See G4. |
| 24 | Minimum sprint length is 1 week (Sprints Q1), so the 90% day is always before the last day. |
| 25 | No effort warnings. |
| 26 | The check offers only the three outcomes. Editing a task is done elsewhere. |

## Expired bucket (`expired-bucket.md`)

| Q | Proposal |
|---|----------|
| 1 | Cannot be renamed. Hidden only when empty. No direct pull into a sprint; extend first. |
| 2 | Both Firm and Soft tasks expire (G2). |
| 3 | A deadline passes at the end of its day (G3). The expiry date is recorded and shown. |
| 4 | Visible in My Buckets only when it holds at least one task. |
| 5 | Tasks cannot be created in or moved into Expired by hand. Past deadlines cannot be entered (Buckets Q8). |
| 6 | An expired task shows its original bucket's name and appears only in Expired, not in both places. |
| 7 | A count badge on the Expired bucket in My Buckets (G1). |
| 8 | An expired task leaves the sprint and moves to Expired. It is not in the check. |
| 9, 10 | Text label "Overdue 3 days" plus a colour change, so it does not rely on colour alone. |
| 11 | Most overdue first. |
| 12 | The new date must be today or later. No maximum. |
| 13 | While extending, the user can also change the deadline type, including to none (Someday). That makes a separate "Dismiss" or "Move to Someday" action unnecessary (Q22). |
| 14 | If the bucket was deleted, its expired tasks were deleted with it (Buckets Q1), so this cannot happen. |
| 15 | Quick options (+1 day, +1 week) and a date picker. The app never suggests a date. |
| 16 | See G6. |
| 17 | Delete has an undo toast; extend does not (G5). |
| 18 | No limit and no message on repeated expiry. |
| 19 | A task can be marked done directly from Expired. Late-completed tasks are treated like any other done task. |
| 20 | See G4. |
| 21 | No limits or grouping. |
| 22 | Not added. Converting to none (Q13) covers it. |

## Roadmap Q5: the cut line
Keep the cut as proposed: iCloud sync and push notifications deferred to V2. The in-app card (G1) is the mitigation. If you find that "nothing ends without you noticing" is too weak without push, local notifications for the sprint check are the first thing to pull back into V1.
