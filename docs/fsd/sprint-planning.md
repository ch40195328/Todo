Status: Approved

# FSD: Sprint Planning

Sources: `docs/vision/VISION.md` (Approved), `docs/roadmap/V1.md` (Approved), `docs/DECISIONS.md` (entries of 2026-12-24 and 2026-12-28), `docs/PROPOSED_ANSWERS.md` (answers recorded on 2026-12-28 by delegation), `docs/fsd/buckets-and-tasks.md` and `docs/fsd/sprints.md` (Draft, for terms). V1 feature 3 of 5.

## 1. Purpose

Around the end of a sprint, help the user commit to the right tasks for the next one by suggesting tasks whose deadlines fall within it. The user can accept a suggestion, skip it, or add any other task. The whole step is optional: a user who skips it still has a working sprint. Planning is the second half of one flow that starts with the Sprint check, opened from the "Wrap up this sprint" card at the top of My Sprint (the card reads "Plan next sprint" when only planning has something to show). This is part of the "Stay on track" step of the vision idea.

Vision principles served:
- Principle 4, "Respect deadlines. Nothing with a deadline ends without being brought up, at planning or in the Expired bucket." (primary)
- Principle 1, "Suggest, don't command. Every prompt is optional." (primary)
- Principle 5, "The user picks what goes into a sprint. The app helps; it never decides."
- Principle 2, "Fewer, better prompts." Planning is one in-app card per sprint, and it shows nothing when there is nothing to suggest.

Terminology: "task" is the official term. "Bucket", "effort", "deadline type" (Firm, Soft, none/Someday), "deadline date", "sprint", "Next sprint" and "My Sprint" are used as in the Buckets and Tasks and Sprints FSDs. A task in a sprint keeps its bucket, effort and deadline.

Two modes: "next-sprint planning" (the default, plans the sprint after the active one) and "this-sprint planning" (days 1 and 2 of a sprint after the first, plans the now-active sprint, see 3.1).

## 2. User stories

- US-1: As a busy professional, I want the app to suggest tasks whose deadlines fall inside the coming sprint, so that I do not forget anything that is due.
- US-2: As a user, I want to accept a suggested task, so that it goes into my next sprint, and to undo it if I slip.
- US-3: As a user, I want to skip a suggested task, so that it stays in its bucket and I am not pushed into committing, and to undo the skip if I slip.
- US-4: As a user, I want to add any other task to the coming sprint, including tasks with no deadline, so that I choose what I commit to.
- US-5: As a user, I want to close planning without deciding, so that the app never blocks me.
- US-6: As a user, I want to see for each suggestion its deadline type and date and its bucket, so that I can decide quickly.
- US-7: As a user, I want to see the total effort of the planned sprint as I add tasks.

## 3. Behavior and edge cases

### 3.1 When planning is offered
- Planning and the Sprint check are one flow, started from the card at the top of My Sprint. The check comes first, then planning for the next sprint (see the Sprint check FSD). The check is skipped when nothing is unfinished; the flow then starts with planning, if it has something to show.
- The card appears on the check day when the check or planning has something to show. It reads "Wrap up this sprint" when the check has something to show, and "Plan next sprint" when only planning has suggestions.
- Card lifecycle after the check day began:
  - If something to show arrives after the check day began and no card exists yet for that sprint (for example a task is added to the sprint, or a deadline is edited into the next sprint), the card appears at that moment in its full state.
  - If everything has been decided and every suggestion handled (accepted or skipped), the card stays until the sprint ends, in its compact state, and opening it shows "Nothing left to decide."
- The check day is day min(ceil(0.9 x sprint length in days), sprint length - 1) of the sprint: day 6 of a 7-day sprint, day 13 of 14, day 19 of 21, day 26 of 28. Planning is available from that day.
- Planning for the now-active sprint ("this-sprint planning"): after the next sprint begins, planning for that sprint, which is then the active one, stays offered until the end of its second day, and tasks accepted go into it. The entry "Plan this sprint", reachable from My Sprint, is what offers it; no card is shown for it. It is not available in the first sprint of the app, and not after day 2. After day 2 planning is available on request only, for the next sprint.
- Planning can also be opened on request from a "Plan" action in My Sprint at any other time. On days 1 and 2 of a sprint after the first, that action reads "Plan this sprint" and opens this-sprint planning.
- Dismissing the card or the flow is remembered, so the user is not prompted again. The card stays reachable at the top of My Sprint until the sprint ends, and the user can reopen planning from it or from the "Plan" action. No summary is shown after planning.
- If nothing has a deadline inside the next sprint and nothing is unfinished, no card appears. Planning is still available on request, where it shows only the option to add tasks.
- There is no planning offer at the end of onboarding. A new user has no tasks yet, so there is nothing to suggest, and onboarding stays one tap.
- The prompt is in-app only: the card in My Sprint. No notification is sent and no device permission is needed.

### 3.2 What is suggested
- A task is suggested only when all of these hold: it is not done; it has a Firm or Soft deadline date that falls inside the planned sprint's period (the last day of the sprint counts as inside); it is not already in any sprint (so carried tasks, accepted tasks and tasks of the current sprint are not suggested); it is not in the Expired bucket; and the user has not skipped it for that sprint.
- In next-sprint planning the planned sprint is the next sprint. In this-sprint planning the planned sprint is the active one, and its period runs from today to its last day.
- Tasks with no deadline (Someday) are never suggested. The user can still add them (3.4).
- Tasks with a deadline just after the planned sprint ends are not suggested or shown.
- Unfinished tasks of the ending sprint are handled only by the Sprint check.
- In next-sprint planning, a task not in any sprint whose deadline falls inside the current sprint is not suggested. It is brought up when it is created or edited, through the optional "Add to this sprint?" offer (Buckets and Tasks FSD). In this-sprint planning, exactly those tasks, with deadlines inside the active sprint from today, are the suggestions.
- Both Firm and Soft tasks are suggested. Suggestions are ordered by deadline date; on the same date Firm tasks come before Soft tasks. Firm tasks carry a "Firm" label.
- Each suggestion shows the task's title, effort in hours, deadline type, deadline date and bucket name.
- Planning shows the total effort of the planned sprint as tasks are added ("Next sprint: 6h"). In next-sprint planning the total counts only the tasks already in the next sprint (added by the user, accepted, or carried). Unfinished tasks of the active sprint that have no decision yet are not counted, even though they will be carried at the end of the sprint, so the total can grow when the next sprint begins. In this-sprint planning the total counts all tasks in the active sprint, done tasks included, as the effort line of My Sprint does. There is no capacity limit and no warning.
- There is no limit on the number of suggestions.
- All dates are date-only and evaluated against today's date each time the app opens, which includes returning to the app from the background, and at local midnight while the app stays open. A clock or time zone change never returns a task from Expired.

### 3.3 Accept and skip
- Accept: the task is placed in the planned sprint (the next sprint, or the active sprint in this-sprint planning) and appears in the "Next sprint" or the sprint's own list in My Sprint accordingly. It keeps its bucket, effort and deadline, and in My Buckets it shows the badge of the sprint it is in. An undo toast follows an accept; undoing returns the task to the suggestions.
- Skip: the user chooses "Skip" on a suggestion. The task is not placed in the sprint and is not changed. It stays in its bucket. A skipped task is not suggested again for that sprint. An undo toast follows a skip; undoing returns the task to the suggestions.
- Skipping is not final. The user can still pull the task into a sprint through the normal ways defined in the Sprints FSD.
- There is no "accept all" action. Each suggestion is decided on its own.
- Leaving suggestions untouched is not a decision. Closing or dismissing planning leaves untouched suggestions as they are: they are not accepted, and they are not skipped. They are listed again when planning is reopened, for as long as they still qualify (3.2). Only an explicit Skip removes a suggestion. Nothing is accepted by default.

### 3.4 Adding anything else
- During planning the user can add any other open task from any bucket to the planned sprint, whether or not it has a deadline, using the same multi-select picker as in My Sprint (Sprints FSD). In next-sprint planning the tasks go to the next sprint; in this-sprint planning they go to the active sprint, not the next one. Tasks already in a sprint are not offered.
- Planning only adds existing tasks. New tasks are created in My Sprint or My Buckets, not inside planning.
- A task can be in at most one sprint at a time (Sprints FSD).

### 3.5 Optional by design
- Planning can be dismissed at any moment with no consequence: no task is added, changed or removed, and the sprint starts normally on schedule.
- Dismissing planning shows no error or warning.

### 3.6 Empty states
- No task has a deadline within the planned sprint: no planning card appears (unless the check has something to show). On request, planning shows an empty "nothing due" message and the option to add tasks.
- The user has no tasks at all: no suggestions, and nothing to add; the user can create tasks in My Sprint or My Buckets.
- All suggestions have been accepted or skipped: planning shows that it is complete and lets the user leave. If the card exists, it stays in its compact state and opening it shows "Nothing left to decide." (3.1).
- Every task with a deadline in the planned sprint is already in a sprint: same as "nothing to suggest".

### 3.7 Offline and permissions
- V1 stores data on one device. Suggesting, accepting, skipping and adding all work with no network connection and require no account.
- V1 has no notifications and asks for no device permissions, so nothing here can be blocked by a denied permission.
- Data is not synced across devices in V1 (iCloud sync is deferred to V2).
- Accepted tasks and the user's planning choices (including dismissals and skipped tasks) are still present after the app is closed and reopened.

### 3.8 Other edge cases
- The user does not open the app until after the next sprint has begun: this-sprint planning is still offered until the end of that sprint's second day, for the then-active sprint. After that it is available on request only.
- The user edits or deletes a task while planning is open: the suggestion list reflects the current data. A deleted task disappears (task deletion asks no confirmation and shows an undo toast, 6 seconds or until the next action that changes data with VoiceOver or Switch Control running, as defined in the Buckets and Tasks FSD; undoing brings it back). A task whose deadline is changed to fall outside the sprint stops being suggested if not yet accepted. A task accepted earlier whose deadline later moves outside the sprint stays in the sprint, because the user chose it.
- The undo toast after an accept or a skip follows the same timing rule: 6 seconds, or until the user's next action that changes data while VoiceOver or Switch Control is running. Moving VoiceOver focus or changing screens does not end the undo.
- A task accepted into the next sprint whose deadline passes before that sprint starts moves to the Expired bucket and leaves the sprint.
- If a change cannot be saved, the user is told and can retry; their accepted choices are not lost.

## 4. Acceptance criteria

- AC-1: Given unfinished tasks with a Firm or Soft deadline date inside the next sprint's period, not in any sprint and not in Expired, when next-sprint planning is shown, then those tasks are listed as suggestions.
- AC-2: Given a task with a deadline date outside the planned sprint's period, when planning is shown, then the task is not listed as a suggestion, including a task due just after the sprint ends.
- AC-3: Given a task with no deadline (Someday), when planning is shown, then it is not listed as a suggestion.
- AC-4: Given a done task whose deadline is inside the planned sprint, when planning is shown, then it is not listed as a suggestion.
- AC-5: Given a suggestion is listed, when the user views it, then it shows the task's title, effort in hours, deadline type, deadline date and bucket name, and a "Firm" label if it is Firm.
- AC-6: Given a suggested task in next-sprint planning, when the user accepts it, then it is placed in the next sprint, appears under "Next sprint" in My Sprint, and keeps its bucket, effort, deadline type and deadline date.
- AC-7: Given a suggested task, when the user chooses "Skip", then it is not placed in the sprint, none of its attributes change, and an undo toast is shown.
- AC-8: Given planning is shown with suggestions, when the user closes planning without acting on some of them, then no task is added to the sprint, and the untouched suggestions are neither accepted nor skipped: they are listed again when planning is reopened.
- AC-9: Given planning is shown, when the user adds a task of their own choosing from any bucket (with or without a deadline) through the picker, then it is placed in the planned sprint: the next sprint in next-sprint planning, the active sprint in this-sprint planning.
- AC-10: Given a task is already in a sprint (including carried tasks), when planning is shown, then it is not suggested, and adding it again does not duplicate it.
- AC-11: Given the user skips or dismisses planning, when the next sprint starts, then it starts on schedule and no task is added, changed or removed.
- AC-12: Given planning has been dismissed, when the user continues to use the app, then no error or warning about the dismissed planning is shown, the user is not prompted again for that sprint, and the card stays reachable at the top of My Sprint until the sprint ends.
- AC-13: Given the user never opens planning, when the next sprint starts, then My Sprint works normally and tasks can be pulled in as defined in the Sprints FSD.
- AC-14: Given no task has a deadline within the next sprint and nothing is unfinished, when My Sprint is shown, then no planning card appears; when the user opens planning on request, then no suggestions are listed and the option to add tasks is offered.
- AC-15: Given the user has no network connection, when they view suggestions, accept, skip or add tasks in planning, then everything works exactly as when online.
- AC-16: Given V1 asks for no device permission, when the user uses planning, then it is reachable and works inside the app.
- AC-17: Given the user accepted tasks during planning, when the app is closed and reopened, then the accepted tasks are still in the sprint they were accepted into.
- AC-18: Given a suggested task is deleted or its deadline is changed to fall outside the sprint before the user acts on it, when planning is viewed again, then the task is no longer listed.
- AC-19: Given a task was accepted in planning, when its deadline is later edited to a date outside the sprint, then it remains in the sprint.
- AC-20: Given a task was skipped in planning, when the user later pulls it into a sprint by the normal means, then it is added like any other task, and it is not suggested again for that sprint.
- AC-21: Given an accept or skip cannot be saved, when the user is told, then their other choices made in planning are kept and they can retry.
- AC-22: Given suggestions are listed, when the user views them, then they are ordered by deadline date, and on the same date Firm tasks come before Soft tasks.
- AC-23: Given the user accepted a suggestion, when the undo toast is used, then the task leaves the sprint it was accepted into and is listed as a suggestion again.
- AC-24: Given planning is shown, when the user views it, then there is no "accept all" action.
- AC-25: Given the user adds tasks to the next sprint, when next-sprint planning is shown, then it shows the total effort of the tasks already in the next sprint in hours, including carried tasks, with no capacity limit or warning, and not counting unfinished tasks of the active sprint that have no decision yet.
- AC-26: Given a task in the Expired bucket whose date was in the past, when planning is shown, then it is not suggested.
- AC-27: Given the next sprint has begun and it is a sprint after the first, when it is within the end of that sprint's second day, then "Plan this sprint" is available from My Sprint without a card, and tasks accepted go into the now-active sprint; after that, planning is available only on request, for the next sprint.
- AC-28: Given the user opens planning on request through the "Plan" action in My Sprint, when planning is shown, then it works as when offered from the card.
- AC-29: Given onboarding finishes, when My Sprint is first shown, then no planning offer, card or extra view appears, and the user is in My Sprint.
- AC-30: Given the user is in planning, when they look for a way to create a new task, then none is offered there; new tasks are created in My Sprint or My Buckets.
- AC-31: Given the last day of the planned sprint is a task's deadline date, when planning is shown, then the task counts as inside the sprint and is suggested.
- AC-32: Given every task in the sprint is done and planning has suggestions, when the check day begins, then the card reads "Plan next sprint" and opens planning directly; given something is unfinished, then the card reads "Wrap up this sprint" and opens the check first, then planning.
- AC-33: Given a 7-day sprint, when its check day begins, then planning is available from day 6, one day before the last day; for 14, 21 and 28 days it is from day 13, 19 and 26.
- AC-34: Given next-sprint planning, when a task has a deadline inside the current sprint (not the next) and is in no sprint, then it is not suggested there.
- AC-35: Given the card was dismissed, when the user opens My Sprint before the sprint ends, then the card is still reachable at the top and reopens the flow; given the sprint has ended, then the card for that sprint is gone.
- AC-36: Given it is day 1 or 2 of a sprint after the first, when the user opens "Plan this sprint", then the suggestions are the unfinished Firm or Soft tasks in no sprint and not in Expired with a deadline from today to the active sprint's last day, ordered by deadline with Firm first.
- AC-37: Given this-sprint planning is open, when the user adds other tasks through the picker, then they go to the active sprint, not to the next sprint.
- AC-38: Given it is day 3 or later of a sprint, or the first sprint of the app, when the user looks for planning, then "Plan this sprint" is not available and there is no card for it on any day.
- AC-39: Given undecided unfinished tasks exist in the active sprint, when next-sprint planning shows its total, then those tasks are not part of it; when the next sprint begins and they are carried, then the next sprint's total includes them.
- AC-40: Given the check day has begun and no card exists for the sprint, when something to show arrives (for example a task added to the sprint or a deadline edited into the next sprint), then the card appears in its full state.
- AC-41: Given the card exists and everything has been decided (accepted or skipped) and every suggestion handled, when the user views My Sprint, then the card stays in its compact state until the sprint ends, and opening it shows "Nothing left to decide."
- AC-42: Given the user accepts a suggestion and VoiceOver or Switch Control is running, when the undo toast appears, then it stays until the user's next action that changes data; given neither is running, then it stays for 6 seconds.
- AC-43: Given the app is in the background or stays open past local midnight, when the user returns to it or the day changes, then the suggestions, the check day and the planning window are evaluated against the new date.
- AC-44: Given VoiceOver or Switch Control is running and the undo toast of an accept is shown, when the user only moves VoiceOver focus or changes screens (for example leaves planning), then the toast stays and undo is still available; when the user then makes a change to data, then the toast ends.
- AC-45: Given the user chose "Skip" on a suggestion, when the user uses the undo toast, then the task is listed as a suggestion again; when the toast time passes without a tap, then the skip stays and the task is not suggested again for that sprint.
- AC-46: Given this-sprint planning is shown and the active sprint contains done tasks, when the total effort is shown, then it counts all tasks in the active sprint, done tasks included, matching the total in the effort line of My Sprint.
- AC-47: Given suggestions are untouched and the user closes planning, when the sprint ends or the user reopens planning while the tasks still qualify, then they are not treated as skipped; only a task the user explicitly skipped is removed from the suggestions.

## 5. Out of scope

- Sprint check at the check day and what happens to unfinished tasks (separate FSD, V1 feature 4), although both start from the same card.
- The Expired bucket and what happens to tasks whose deadline has passed, including extending or deleting them (separate FSD, V1 feature 5).
- Onboarding, sprint length, back-to-back sprints, My Sprint view and the normal ways of pulling tasks in (Sprints FSD).
- Bucket and task creation and editing details, including the optional "Add to this sprint?" offer (Buckets and Tasks FSD).
- A planning offer at the end of onboarding.
- Push notifications or any other out-of-app reminder (deferred to V2).
- Accept-all or any bulk action other than the multi-select picker.
- Creating new tasks inside planning.
- Day-level nudges, events, calendar integration, learning from habits.
- Priority, recurring tasks, automatic scheduling or auto-adding of tasks.
- Sprint history, reports and any summary after planning.
- Counting not-yet-decided unfinished tasks in the next-sprint planning total.
- Teams, sharing, sync across devices.

## 6. Open questions for the product owner

Decided: see `docs/DECISIONS.md` (entries of 2026-12-28). This covers no planning offer at the end of onboarding, the corrected check day min(ceil(0.9 x length in days), length - 1) with planning starting the same day, the "Wrap up this sprint" / "Plan next sprint" card that stays reachable after dismissal, the optional "Add to this sprint?" for tasks with a deadline inside the current sprint, "Plan this sprint" on days 1 and 2 without a card, this-sprint planning adding to the active sprint, the planning total counting only tasks already in the next sprint (and, in this-sprint planning, all tasks of the active sprint including done), the card lifecycle after the check day began, the undo timing with assistive technology (until the next action that changes data; moving focus or changing screens does not end it), the undo toast after Skip, and untouched suggestions staying listed with only an explicit Skip removing one.

Still open: None open.
