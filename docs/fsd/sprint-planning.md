Status: Draft

# FSD: Sprint Planning

Sources: `docs/vision/VISION.md` (Approved), `docs/roadmap/V1.md` (Approved), `docs/DECISIONS.md` (entries of 2026-12-24 and 2026-12-28), `docs/PROPOSED_ANSWERS.md` (answers recorded on 2026-12-28 by delegation), `docs/fsd/buckets-and-tasks.md` and `docs/fsd/sprints.md` (Draft, for terms). V1 feature 3 of 5.

## 1. Purpose

Around the end of a sprint, help the user commit to the right tasks for the next one by suggesting tasks whose deadlines fall within it. The user can accept a suggestion, ignore it, or add any other task. The whole step is optional: a user who skips it still has a working sprint. Planning is the second half of one flow that starts with the Sprint check, opened from the "Wrap up this sprint" card at the top of My Sprint. This is part of the "Stay on track" step of the vision idea.

Vision principles served:
- Principle 4, "Respect deadlines. Nothing with a deadline ends without being brought up, at planning or in the Expired bucket." (primary)
- Principle 1, "Suggest, don't command. Every prompt is optional." (primary)
- Principle 5, "The user picks what goes into a sprint. The app helps; it never decides."
- Principle 2, "Fewer, better prompts." Planning is one in-app card per sprint, and it shows nothing when there is nothing to suggest.

Terminology: "task" is the official term. "Bucket", "effort", "deadline type" (Firm, Soft, none/Someday), "deadline date", "sprint", "Next sprint" and "My Sprint" are used as in the Buckets and Tasks and Sprints FSDs. A task in a sprint keeps its bucket, effort and deadline.

## 2. User stories

- US-1: As a busy professional, I want the app to suggest tasks whose deadlines fall inside the coming sprint, so that I do not forget anything that is due.
- US-2: As a user, I want to accept a suggested task, so that it goes into my next sprint, and to undo it if I slip.
- US-3: As a user, I want to ignore a suggested task, so that it stays in its bucket and I am not pushed into committing.
- US-4: As a user, I want to add any other task to the coming sprint, including tasks with no deadline, so that I choose what I commit to.
- US-5: As a user, I want to skip planning entirely, so that the app never blocks me.
- US-6: As a user, I want to see for each suggestion its deadline type and date and its bucket, so that I can decide quickly.
- US-7: As a user, I want to see the total effort of the next sprint as I add tasks.

## 3. Behavior and edge cases

### 3.1 When planning is offered
- Planning and the Sprint check are one flow, started from the "Wrap up this sprint" card at the top of My Sprint. The check comes first, then planning for the next sprint (see the Sprint check FSD). The check is skipped when nothing is unfinished; the flow then starts with planning, if it has something to show.
- The flow becomes available on the check day (day ceil(0.9 x sprint length in days) of the sprint). Planning stays available until the end of the next sprint's second day. After the next sprint begins, planning applies to that sprint, which is then the active one, and tasks accepted go into it.
- Planning can also be opened on request from a "Plan" action in My Sprint at any other time.
- Dismissing the card or the flow is remembered, so the card does not return. The user can reopen planning from the "Plan" action. No summary is shown after planning.
- If nothing has a deadline inside the next sprint, no card appears for planning. Planning is still available on request, where it shows only the option to add tasks.
- At the end of onboarding, planning for the first sprint is offered once, with a clear "Skip".
- The prompt is in-app only: the card in My Sprint. No notification is sent and no device permission is needed.

### 3.2 What is suggested
- A task is suggested only when all of these hold: it is not done; it has a Firm or Soft deadline date that falls inside the next sprint's period (the last day of the sprint counts as inside); it is not already in any sprint (so carried tasks, accepted tasks and tasks of the current sprint are not suggested); and it is not in the Expired bucket.
- Tasks with no deadline (Someday) are never suggested. The user can still add them (3.4).
- Tasks with a deadline just after the next sprint ends are not suggested or shown.
- Unfinished tasks of the ending sprint are handled only by the Sprint check.
- Both Firm and Soft tasks are suggested. Suggestions are ordered by deadline date; on the same date Firm tasks come before Soft tasks. Firm tasks carry a "Firm" label.
- Each suggestion shows the task's title, effort in hours, deadline type, deadline date and bucket name.
- Planning shows the total effort of the next sprint as tasks are added ("Next sprint: 6h"). There is no capacity limit and no warning. Tasks carried into the next sprint are part of that total.
- There is no limit on the number of suggestions.
- All dates are date-only and evaluated against today's date each time the app opens. A clock or time zone change never returns a task from Expired.

### 3.3 Accept and ignore
- Accept: the task is placed in the next sprint and appears in the "Next sprint" section of My Sprint. It keeps its bucket, effort and deadline. An undo toast follows an accept; undoing returns the task to the suggestions.
- Ignore: the task is not placed in the sprint and is not changed. It stays in its bucket. An ignored task is not suggested again for that sprint.
- Ignoring is not final. The user can still pull the task into a sprint through the normal ways defined in the Sprints FSD.
- There is no "accept all" action. Each suggestion is decided on its own.
- Leaving suggestions untouched counts as ignoring them. Nothing is accepted by default.

### 3.4 Adding anything else
- During planning the user can add any other open task from any bucket to the next sprint, whether or not it has a deadline, using the same multi-select picker as in My Sprint (Sprints FSD). Tasks already in a sprint are not offered.
- Planning only adds existing tasks. New tasks are created in My Sprint or My Buckets, not inside planning.
- A task can be in at most one sprint at a time (Sprints FSD).

### 3.5 Optional by design
- Planning can be skipped or dismissed at any moment with no consequence: no task is added, changed or removed, and the sprint starts normally on schedule.
- Dismissing planning shows no error or warning.

### 3.6 Empty states
- No task has a deadline within the next sprint: no planning card appears. On request, planning shows an empty "nothing due" message and the option to add tasks.
- The user has no tasks at all: no suggestions, and nothing to add; the user can create tasks in My Sprint or My Buckets.
- All suggestions have been accepted or ignored: planning shows that it is complete and lets the user leave.
- Every task with a deadline in the next sprint is already in a sprint: same as "nothing to suggest".

### 3.7 Offline and permissions
- V1 stores data on one device. Suggesting, accepting, ignoring and adding all work with no network connection and require no account.
- V1 has no notifications and asks for no device permissions, so nothing here can be blocked by a denied permission.
- Data is not synced across devices in V1 (iCloud sync is deferred to V2).
- Accepted tasks and the user's planning choices (including dismissals and ignored tasks) are still present after the app is closed and reopened.

### 3.8 Other edge cases
- The user does not open the app until after the next sprint has begun: planning is still offered until the end of that sprint's second day, for the then-active sprint. After that it is available on request only.
- The user edits or deletes a task while planning is open: the suggestion list reflects the current data. A deleted task disappears. A task whose deadline is changed to fall outside the sprint stops being suggested if not yet accepted. A task accepted earlier whose deadline later moves outside the sprint stays in the sprint, because the user chose it.
- A task accepted into the next sprint whose deadline passes before that sprint starts moves to the Expired bucket and leaves the sprint.
- If a change cannot be saved, the user is told and can retry; their accepted choices are not lost.

## 4. Acceptance criteria

- AC-1: Given unfinished tasks with a Firm or Soft deadline date inside the next sprint's period, not in any sprint and not in Expired, when planning is shown, then those tasks are listed as suggestions.
- AC-2: Given a task with a deadline date outside the next sprint's period, when planning is shown, then the task is not listed as a suggestion, including a task due just after the sprint ends.
- AC-3: Given a task with no deadline (Someday), when planning is shown, then it is not listed as a suggestion.
- AC-4: Given a done task whose deadline is inside the next sprint, when planning is shown, then it is not listed as a suggestion.
- AC-5: Given a suggestion is listed, when the user views it, then it shows the task's title, effort in hours, deadline type, deadline date and bucket name, and a "Firm" label if it is Firm.
- AC-6: Given a suggested task, when the user accepts it, then it is placed in the next sprint, appears under "Next sprint" in My Sprint, and keeps its bucket, effort, deadline type and deadline date.
- AC-7: Given a suggested task, when the user ignores it, then it is not placed in the sprint and none of its attributes change.
- AC-8: Given planning is shown with suggestions, when the user leaves without acting on any of them, then no task is added to the sprint.
- AC-9: Given planning is shown, when the user adds a task of their own choosing from any bucket (with or without a deadline) through the picker, then it is placed in the next sprint.
- AC-10: Given a task is already in a sprint (including carried tasks), when planning is shown, then it is not suggested, and adding it again does not duplicate it.
- AC-11: Given the user skips or dismisses planning, when the next sprint starts, then it starts on schedule and no task is added, changed or removed.
- AC-12: Given planning has been dismissed, when the user continues to use the app, then no error or warning about the skipped planning is shown and the card does not return for that sprint.
- AC-13: Given the user never opens planning, when the next sprint starts, then My Sprint works normally and tasks can be pulled in as defined in the Sprints FSD.
- AC-14: Given no task has a deadline within the next sprint, when My Sprint is shown, then no planning card appears; when the user opens planning on request, then no suggestions are listed and the option to add tasks is offered.
- AC-15: Given the user has no network connection, when they view suggestions, accept, ignore or add tasks in planning, then everything works exactly as when online.
- AC-16: Given V1 asks for no device permission, when the user uses planning, then it is reachable and works inside the app.
- AC-17: Given the user accepted tasks during planning, when the app is closed and reopened, then the accepted tasks are still in the next sprint.
- AC-18: Given a suggested task is deleted or its deadline is changed to fall outside the sprint before the user acts on it, when planning is viewed again, then the task is no longer listed.
- AC-19: Given a task was accepted in planning, when its deadline is later edited to a date outside the sprint, then it remains in the sprint.
- AC-20: Given a task was ignored in planning, when the user later pulls it into a sprint by the normal means, then it is added like any other task, and it is not suggested again for that sprint.
- AC-21: Given an accept or ignore cannot be saved, when the user is told, then their other choices made in planning are kept and they can retry.
- AC-22: Given suggestions are listed, when the user views them, then they are ordered by deadline date, and on the same date Firm tasks come before Soft tasks.
- AC-23: Given the user accepted a suggestion, when the undo toast is used, then the task leaves the next sprint and is listed as a suggestion again.
- AC-24: Given planning is shown, when the user views it, then there is no "accept all" action.
- AC-25: Given the user adds tasks to the next sprint, when planning is shown, then it shows the total effort of the next sprint in hours, including carried tasks, with no capacity limit or warning.
- AC-26: Given a task in the Expired bucket whose date was in the past, when planning is shown, then it is not suggested.
- AC-27: Given the next sprint has begun, when it is within the end of that sprint's second day, then planning is still offered for it, and tasks accepted go into the now-active sprint; after that it is available only on request.
- AC-28: Given the user opens planning on request through the "Plan" action in My Sprint, when planning is shown, then it works as when offered from the card.
- AC-29: Given onboarding finishes, when the first sprint starts, then planning for it is offered once with a "Skip", and skipping leaves everything unchanged.
- AC-30: Given the user is in planning, when they look for a way to create a new task, then none is offered there; new tasks are created in My Sprint or My Buckets.
- AC-31: Given the last day of the next sprint is a task's deadline date, when planning is shown, then the task counts as inside the sprint and is suggested.

## 5. Out of scope

- Sprint check at 90% of the sprint and what happens to unfinished tasks (separate FSD, V1 feature 4), although both start from the same card.
- The Expired bucket and what happens to tasks whose deadline has passed, including extending or deleting them (separate FSD, V1 feature 5).
- Onboarding, sprint length, back-to-back sprints, My Sprint view and the normal ways of pulling tasks in (Sprints FSD).
- Bucket and task creation and editing details (Buckets and Tasks FSD).
- Push notifications or any other out-of-app reminder (deferred to V2).
- Accept-all or any bulk action other than the multi-select picker.
- Creating new tasks inside planning.
- Day-level nudges, events, calendar integration, learning from habits.
- Priority, recurring tasks, automatic scheduling or auto-adding of tasks.
- Sprint history, reports and any summary after planning.
- Teams, sharing, sync across devices.

## 6. Open questions for the product owner

Decided (see `docs/DECISIONS.md`, 2026-12-28, and `docs/PROPOSED_ANSWERS.md`):
- Prompt delivery: an in-app card at the top of My Sprint, no notifications ("V1 prompts are in-app only...").
- Firm and Soft both suggested, Firm first on the same date ("Firm and Soft tasks both expire...", "Planning suggests only unfinished Firm or Soft tasks...").
- One flow with the check, availability window, dismissals remembered and reopenable, no card when nothing to say ("Planning and the sprint check are one flow...").
- What is suggested, ordering, ignored tasks not suggested again, accepted tasks in "Next sprint", planning only adds existing tasks ("Planning suggests only...").
- Undo toast on accept, no accept-all ("Undo toast for deleting a task or bucket and for accepting a suggestion...").
- Effort total shown in planning ("My Sprint shows effort done versus total...").
- Date-only deadlines, evaluated on open ("Dates and time...").
- Pull-in at any time into the next sprint ("Tasks can be pulled into a sprint...").
- First-sprint planning offered once at end of onboarding with "Skip" (`docs/PROPOSED_ANSWERS.md`, Sprint planning Q5).

Still open (not covered by the decisions):
1. When the check is not offered (nothing unfinished) but planning has suggestions, does the "Wrap up this sprint" card still appear on the check day? This FSD only says the flow then starts with planning.
2. A task not in any sprint with a deadline inside the current sprint (not the next one) is neither suggested nor in the check, and is first brought up only when it expires. Is that acceptable against "nothing with a deadline ends without being brought up"?
3. The once-only planning offer at the end of onboarding adds a view after the one-tap start. Please confirm it is wanted (also raised in the Sprints FSD).
4. For a 1-week sprint the check day is the last day of the sprint (see the Sprint check FSD, Open questions 1). Planning "from the check day" therefore starts on that day too; is that acceptable?
