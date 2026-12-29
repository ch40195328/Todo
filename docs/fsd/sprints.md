Status: Approved

# FSD: Sprints

Sources: `docs/vision/VISION.md` (Approved), `docs/roadmap/V1.md` (Approved), `docs/DECISIONS.md` (entries of 2026-12-24 and 2026-12-28), `docs/PROPOSED_ANSWERS.md` (answers recorded on 2026-12-28 by delegation), `docs/fsd/buckets-and-tasks.md` (Draft, for terms). V1 feature 2 of 5.

## 1. Purpose

Give the user a clear sense of "now" versus "later". The user chooses a sprint length once, then works in back-to-back sprints of that length. In each sprint the user pulls any task from any bucket into the sprint and sees them together in My Sprint. This is the "Commit" step of the vision idea and answers the core problem: the list grows endlessly, with no sense of what is now and what can wait.

This feature covers:
- Onboarding, where the user sets the sprint length (2 weeks preselected).
- Changing the sprint length later (applies from the next sprint).
- Back-to-back sprints, one active at a time, including what happens when sprints pass unseen.
- Pulling any task from any bucket into the current or the next sprint, and sending tasks back.
- The My Sprint view, including the "Next sprint" and "Done" sections.
- Creating a task from within My Sprint.
- The launch state when the app's data cannot be opened.

Vision principles served:
- Principle 5, "The user picks what goes into a sprint. The app helps; it never decides." (primary)
- Principle 1, "Suggest, don't command." The 2-week length is preselected; the user can choose another.
- Principle 3, "Adding a task takes seconds." Tasks can be created directly inside My Sprint.
- Principle 2, "Fewer, better prompts." Onboarding asks one question only.

Terminology: "task" is the official term. "Bucket", "effort", "deadline type" are as in the Buckets and Tasks FSD. A sprint is a view across buckets; a task in a sprint keeps its bucket and its deadline.

## 2. User stories

- US-1: As a busy professional who understands sprints, I want to choose my sprint length when I first open the app, so that sprints fit the way I work.
- US-2: As a user, I want 2 weeks preselected, so that I can start with one tap.
- US-3: As a user, I want to change the sprint length later, without disturbing the sprint I am in.
- US-4: As a user, I want sprints to follow one another automatically, so that there is always a clear "current" sprint.
- US-5: As a user, I want to pull any task from any bucket into the current or the next sprint, so that I decide what I am committing to.
- US-6: As a user, I want to open My Sprint and see everything I have committed to in one place, so that I know what I am doing now.
- US-7: As a user, I want to see which day of the sprint it is and which day is the last.
- US-8: As a user, I want to add a new task directly from My Sprint.
- US-9: As a user, I want to mark a task done from My Sprint, and undo it if I tapped by mistake.
- US-10: As a user, I want to send a task back to its bucket at any time.
- US-11: As a user, I want to prepare the next sprint at any time, so that planning is not my only chance.
- US-12: As a user, I want to see how much effort I have done versus committed.

## 3. Behavior and edge cases

### 3.1 Onboarding and sprint length
- On first launch the app asks the user to choose a sprint length. This is the only setup question. It cannot be skipped, but 2 weeks is preselected, so accepting it takes one action.
- The sprint length is a whole number of weeks, from 1 to 4. Default 2.
- The first sprint starts the day onboarding finishes, whatever the weekday.
- Onboarding works with no network connection and requires no account or device permission.
- If the user leaves the app during onboarding before confirming, the next launch resumes onboarding. Nothing is assumed chosen.
- Onboarding ends in My Sprint. No planning is offered at the end of onboarding: a new user has no tasks yet, so there is nothing to suggest, and onboarding stays at one tap.

### 3.2 Changing the sprint length later
- The sprint length is changed in a settings screen reached from My Sprint. It uses the same 1 to 4 weeks range.
- A change applies from the next sprint. The current sprint keeps its original length and end date. The app tells the user this when they make the change, including when the new length will take effect.
- If the user changes the length more than once during a sprint, the most recent choice applies to the next sprint.

### 3.3 Back-to-back sprints and time
- Sprints run back to back: when one ends, the next begins immediately, with no gap. Sprints start and end at local midnight.
- Exactly one sprint is active at any time. There is no ending, pausing or restarting of sprints, and there is no sprint history in V1.
- My Sprint shows the sprint's position and last day, for example "Day 5 of 14, last day Sat 12 Jan". The last day counts as part of the sprint; the next sprint begins at the local midnight after it.
- "When the app opens" means both a launch and returning to the app from the background. Everything is evaluated against today's date each time the app opens in that sense. A manual clock change or time zone change never returns a task from the Expired bucket. If the clock is set back, the sprint never moves back to an earlier sprint, and if today then falls before the sprint's first day, the header shows "Day 1".
- While the app stays open, the day change at local midnight is also evaluated: the sprint position, sprint rollover, carrying and expiry take effect at local midnight and the open screens update, without the user having to leave and return. If a task expires while its edit sheet is open, the sheet switches in place to the Expired task details and typed text is kept (Buckets and Tasks FSD, Expired bucket FSD).
- Sprints that pass unseen are not backfilled. The current sprint is the one containing today. Unfinished tasks of earlier sprints that had no decision are carried into the current sprint once, marked "carried". Tasks that were in the "Next sprint" section of a sprint that has passed move into the current sprint without a "carried" mark, as at a normal rollover (a task that was already carried keeps its carried count, see the Sprint check FSD). Nothing else is shown about the missed sprints. Tasks whose deadline passed in the meantime are in the Expired bucket instead (see the Expired bucket FSD).
- What happens to unfinished tasks when a sprint ends: those with no decision are carried into the next sprint, marked "carried" (defined in the Sprint check FSD).

### 3.4 Pulling tasks into a sprint and sending them back
- The user can pull any open task from any bucket into a sprint. Bucket does not restrict this.
- There are two ways, both always available:
  - "Add to sprint" on a task in My Buckets.
  - An "Add tasks" picker in My Sprint, where several tasks can be selected at once. This is the only multi-select in V1.
- Pulling a task in offers two choices: "Add to this sprint" and "Add to next sprint". Planning is not the only way in. Tasks added to the next sprint appear in a "Next sprint" section of My Sprint while the current sprint runs.
- A task already in the current sprint cannot be moved to the next sprint outside the sprint check. To do so, the user sends it back to its bucket and adds it again.
- When a task that is in no sprint is saved with a deadline inside the current sprint that is newly set or changed by the save, the app also offers an optional, one-tap "Add to this sprint?" (defined in the Buckets and Tasks FSD, including that it is not repeated for the same task and deadline once ignored). Accepting it has the same effect as "Add to this sprint".
- A task pulled in keeps its bucket, effort, deadline type and deadline date. It is shown in My Sprint, and in My Buckets it shows a sprint badge: "This sprint" for a task in the active sprint, "Next sprint" for a task in the Next sprint section, carried or not.
- A task can be in at most one sprint at a time. A task already in a sprint is not duplicated by pulling it again.
- Done tasks cannot be pulled in.
- A task in the Expired bucket cannot be pulled into a sprint directly. Its deadline must be extended first (see the Expired bucket FSD).
- The app is silent when a task is pulled in whose deadline is after the sprint ends. A task with a deadline already passed cannot be pulled in, because it is in Expired.
- The app never adds a task to a sprint on its own. Suggestions belong to the Sprint planning FSD, and there the user decides. The "Add to this sprint?" offer is only a suggestion; ignoring it changes nothing.
- A not-done task in the current sprint or in the "Next sprint" section can be removed from the sprint at any time with the action "Send back to bucket" (the same name as in the Sprint check). The task stays in its bucket with its attributes unchanged. If the task was carried, its carried count is reset to zero. No undo toast is shown after "Send back to bucket"; the user can add the task to a sprint again. Tasks in the "Done" section have no "Send back to bucket".
- Deleting a task (no confirmation; undo toast), or deleting a bucket whose tasks are in the sprint, removes those tasks from the sprint. Deleting a bucket also removes its done tasks from the "Done" section. Undoing restores the sprint membership and the "Done" entries. Undo toast timing is as defined in the Buckets and Tasks FSD ("Undo toasts"): 6 seconds, or until the user's next action that changes data while VoiceOver or Switch Control is running; moving VoiceOver focus or changing screens does not end the undo. It applies to every undo toast and to the "Marked done" and "Added to next sprint" toasts alike. Deleting a bucket ends the pending undo toasts of its tasks.
- A task whose deadline passes while it is in a sprint leaves the sprint and moves to the Expired bucket.
- Editing a task in the sprint (title, effort, deadline, bucket) is allowed and saved. The task stays in the sprint, and My Sprint reflects the change.

### 3.5 My Sprint view
My Sprint is one of the two core views. It shows:
- The header: "Day 5 of 14, last day Sat 12 Jan" and the effort line "9 of 18h done" (effort of done tasks versus total effort in the sprint). There is no capacity limit and no warning that the total is too large.
- At the top, the "Wrap up this sprint" card (or "Plan next sprint" when only planning has something to show) on the check day and after, when there is something to show (see the Sprint check and Sprint planning FSDs). If something to show arrives after the check day has begun (for example a task added to the sprint, or a deadline edited into the next sprint) and no card exists yet for that sprint, the card appears then. After a dismissal the card stays reachable at the top until the sprint ends. When everything has been decided and every suggestion handled, the card stays until the sprint ends in its compact state, and opening it shows "Nothing left to decide." Also access to the length setting.
- On days 1 and 2 of a sprint after the first, planning for the now-active sprint can be opened on request from My Sprint ("Plan this sprint", defined in the Sprint planning FSD). No card is shown for it. It is never offered in the first sprint.
- The tasks of the active sprint, each with title, effort in hours, deadline type (Firm carries a "Firm" label) and date if any, and bucket name. Carried tasks show "carried" and the number of times carried.
- Not-done tasks before done tasks; within each group, by deadline (soonest first, none last), then creation date. No manual reordering, no limit on the number of tasks.
- A "Done" section with tasks marked done in this sprint. Done tasks stay there until the sprint ends. Tapping a done task's checkmark un-does it while its sprint is active; tapping the row opens the task's details and changes nothing.
- A "Next sprint" section with tasks already placed in the next sprint (added by the user, accepted in planning, or carried). It is shown only when it has tasks. Its tasks are ordered by deadline (soonest first, none last), then creation date. A task in this section cannot be marked done until that sprint starts: no way to mark it done is offered on its row, in My Buckets, or in its details. It can still be edited and sent back to its bucket.
- A way to create a task and a way to pull existing tasks in ("Add tasks").

Other behavior:
- Tasks can be marked done from My Sprint. A task in the active sprint goes to the "Done" section. A task marked done while in no sprint (for example from the Expired bucket) is completed and leaves the view; only the undo toast brings it back. Tapping to un-do applies only to tasks in the "Done" section.
- Tapping a task opens the same task details and editing as in My Buckets.

### 3.6 Task creation from within My Sprint
- The user can create a task from My Sprint using the same fields and defaults as in My Buckets: only a title is required; effort 1, deadline none, bucket = the last used bucket (Inbox at first). If the last used bucket has been deleted, the default is the first remaining bucket in creation order. The user can change the bucket before saving.
- A task created in My Sprint is automatically placed in the active sprint when saved.
- If no bucket exists, the user is asked to create one inline.
- Creating the task works with no network connection. If saving fails, the user is told and the entered text is not lost.

### 3.7 Empty states and launch state
- First launch before onboarding completes: onboarding is shown, not My Sprint.
- Active sprint with no tasks: My Sprint shows an empty state that explains a sprint is where the user commits to tasks, and offers both creating a new task and pulling an existing one. If there are no open tasks to pull, that option is not offered.
- All tasks in the sprint are done: My Sprint still shows them in the "Done" section and does not end the sprint early.
- Pulling when no open task is available shows an empty state saying there is nothing to pull.
- Launch state, data cannot be opened: if the app's stored data cannot be opened at launch, the app shows a plain alert, "Can't open your tasks", with a "Try Again" button. The alert says nothing about lost data. Choosing "Try Again" tries to open the data again.

### 3.8 Offline and permissions
- V1 stores data on one device. Everything in this feature works with no network connection and requires no account.
- This feature requires no device permissions. V1 has no notifications and no device permissions at all, so nothing here can be blocked by a denied permission.
- Sprint data is not synced across devices in V1 (iCloud sync is deferred to V2).
- Sprints, their tasks and the chosen sprint length are still present after the app is closed and reopened.

## 4. Acceptance criteria

- AC-1: Given the app is launched for the first time, when it opens, then the user is asked to choose a sprint length of 1 to 4 weeks, with 2 weeks preselected, and onboarding cannot be skipped.
- AC-2: Given the onboarding length question, when the user accepts the preselected 2 weeks, then the sprint length is 2 weeks and the first sprint becomes active starting that day.
- AC-3: Given the onboarding length question, when the user selects a different length between 1 and 4 weeks and confirms, then the sprint length is set to that length and the first sprint becomes active with that length, starting the day onboarding finishes.
- AC-4: Given the user has not finished onboarding, when they close and reopen the app, then onboarding is shown again and no sprint length is assumed.
- AC-5: Given onboarding is completed, when the user opens My Sprint, then it shows the position and last day of the active sprint in the form "Day 5 of 14, last day Sat 12 Jan".
- AC-6: Given a sprint is active, when the user changes the sprint length in the settings reached from My Sprint, then the active sprint keeps its original length and end date.
- AC-7: Given the user changed the sprint length during a sprint, when that sprint ends, then the next sprint has the new length.
- AC-8: Given the user changes the sprint length, when they confirm the change, then the app tells them that it applies from the next sprint.
- AC-9: Given the user changed the sprint length more than once in the same sprint, when the next sprint starts, then it has the length from the most recent change.
- AC-10: Given a sprint reaches its end, when the next period begins, then a new sprint is active immediately, starting at local midnight, with no gap between the two.
- AC-11: Given the app is in use at any time after onboarding, when the sprints are examined, then exactly one sprint is active.
- AC-12: Given open tasks exist in several different buckets, when the user opens the "Add tasks" picker, then every open task that is not in a sprint and not in Expired can be chosen regardless of its bucket, and several can be selected at once.
- AC-13: Given a task is pulled into the sprint, when the user views My Sprint, then the task appears there with its title, effort in hours, deadline type, deadline date (if any) and bucket name.
- AC-14: Given a task is pulled into the current sprint or the next sprint, when the user views its bucket, then the task still belongs to that bucket, shows a sprint badge ("This sprint" or "Next sprint"), and its effort and deadline are unchanged.
- AC-15: Given the user has not pulled or created any task, when the sprint is active, then no task is in the sprint (the app never adds tasks on its own).
- AC-16: Given a task is already in a sprint, when the user tries to pull it in again, then it is not duplicated and it is in one sprint only.
- AC-17: Given a done task, when the user looks for tasks to pull into a sprint, then the done task is not offered.
- AC-18: Given the active sprint has no tasks, when the user opens My Sprint, then an empty state is shown that offers creating a new task and, if open tasks exist, pulling an existing one.
- AC-19: Given the user is in My Sprint, when they create a task with only a title and save, then the task is saved with effort 1, deadline none and the last used bucket, and appears in My Sprint.
- AC-20: Given the user is in My Sprint creating a task, when they save with an empty title or a title of only spaces, then the task is not created and the user is told a title is required.
- AC-21: Given a task was created from My Sprint, when the user opens its bucket in My Buckets, then the task is there and its bucket is the one chosen at creation.
- AC-22: Given the user is creating a task in My Sprint, when they change the bucket before saving, then the task is saved in the chosen bucket and is in the sprint.
- AC-23: Given a task in the sprint, when the user edits its title, effort, deadline type, deadline date or bucket and saves, then the change is shown in My Sprint and the task remains in the sprint.
- AC-24: Given a task in the active sprint, when the user marks it done from My Sprint, then it moves to the "Done" section of My Sprint and no longer shows in its bucket.
- AC-25: Given a not-done task in the sprint or in the "Next sprint" section, when the user chooses "Send back to bucket", then it is no longer in My Sprint and remains in its bucket with its attributes unchanged, and no undo toast is shown.
- AC-26: Given the user has no network connection, when they complete onboarding, change the sprint length, pull a task, send a task back, or create a task from My Sprint, then each action works exactly as when online.
- AC-27: Given V1 never asks for any device permission, when the user uses any part of this feature, then everything works.
- AC-28: Given onboarding is complete and tasks are in the sprint, when the app is closed and reopened within the sprint, then the same sprint, its end date, its tasks and the chosen sprint length are still present.
- AC-29: Given a task creation from My Sprint fails to save, when the user is told of the failure, then the text they entered is still available to retry.
- AC-30: Given the user is in My Sprint or My Buckets, when they look for a way to create a task, then it is available in both views.
- AC-31: Given a task in the "Done" section of the active sprint, when the user taps its checkmark, then it is un-done and returns to the not-done tasks of the sprint; when the user taps the row elsewhere, then its details open and it stays done.
- AC-32: Given the sprint has ended, when the new sprint begins, then done tasks of the ended sprint no longer appear in My Sprint.
- AC-33: Given a task is placed in the next sprint (by "Add to sprint", the picker, planning or a carry), when the user views My Sprint while the current sprint runs, then the task appears under "Next sprint" and not among the current sprint's tasks.
- AC-34: Given a task is pulled into a sprint, when its deadline is after the sprint ends, then the app shows no message about it.
- AC-35: Given a task is in a sprint, when the user deletes it (with no confirmation question) or deletes its bucket, then the task is removed from the sprint.
- AC-36: Given a task is in the sprint, when its deadline passes, then it leaves the sprint and is in the Expired bucket.
- AC-37: Given a task is in the Expired bucket, when the user looks for tasks to pull into a sprint, then it is not offered, and no "Add to sprint" action is available on it until its deadline is extended.
- AC-38: Given the sprint has tasks, when the user views My Sprint, then the effort line shows effort done versus total in hours (for example "9 of 18h done") with no capacity limit and no warning.
- AC-39: Given the sprint has tasks, when the user views them, then not-done tasks come before done tasks, each group ordered by deadline (soonest first, none last), then creation date.
- AC-40: Given a task was carried, when the user views it in My Sprint, then it shows "carried" and the number of times carried.
- AC-41: Given the app was not opened for one or more whole sprints, when the user opens it, then the current sprint is the one containing today, unfinished tasks of the passed sprints without a decision are carried into it once and marked "carried", and no screen about the missed sprints is shown.
- AC-42: Given the device clock or time zone changes, when the app is opened, then sprint and deadline status are evaluated against today's date, and no task returns from the Expired bucket because of the change.
- AC-43: Given the user pulls a task in from My Buckets or the picker, when the choice is shown, then exactly two choices are offered, "Add to this sprint" and "Add to next sprint", and the task goes to the chosen sprint.
- AC-44: Given a task is in the current sprint, when the user looks for a way to move it to the next sprint outside the sprint check, then none exists; when the user sends it back to its bucket and adds it again with "Add to next sprint", then it is in the Next sprint section.
- AC-45: Given the active sprint's last day is Sat 12 Jan, when the user views the header on that day, then it reads "Day 14 of 14, last day Sat 12 Jan" and the sprint is still active; when the next local midnight passes, then the next sprint is active.
- AC-46: Given the user finishes onboarding, when My Sprint is first shown, then no planning offer or extra view appears between onboarding and My Sprint.
- AC-47: Given a done task in the "Done" section, when the user deletes its bucket and confirms, then the task is removed from the "Done" section; when the user taps undo within the undo window (6 seconds, or until the next action that changes data while VoiceOver or Switch Control is running), then it is back in the "Done" section.
- AC-48: Given a task is marked done while in no sprint, when it is marked, then it does not appear in the "Done" section, it leaves the view, and an undo toast is shown; when the toast has gone, then tapping cannot un-do it.
- AC-49: Given a carried task with a count of 2 in the sprint, when the user sends it back to its bucket and later adds it to a sprint again, then it is not marked "carried" and its count starts at zero.
- AC-50: Given a task in no sprint is saved (new or edited) so that a Firm or Soft deadline inside the current sprint is newly set or changed, when saving completes, then an optional "Add to this sprint?" is offered; accepting puts it in the current sprint, ignoring it leaves it in its bucket, and it is not offered again for the same task and deadline.
- AC-51: Given the "Wrap up this sprint" card was dismissed, when the user opens My Sprint before the sprint ends, then the card is still reachable at the top.
- AC-52: Given a task is in the "Next sprint" section, when the user views its row in My Sprint, its badge row in My Buckets, or its details, then no way to mark it done is offered; when that sprint starts and the task is in the active sprint, then it can be marked done.
- AC-53: Given VoiceOver or Switch Control is running, when any undo toast appears, or the "Marked done" or "Added to next sprint" toast appears, then it stays until the user's next action that changes data; given neither is running, then each of these toasts stays for 6 seconds.
- AC-54: Given the app is in the background across one or more midnights, when the user returns to it, then the sprint position, rollover, carrying and expiry are evaluated as if the app had just opened.
- AC-55: Given the app stays open in the foreground, when local midnight passes, then the open screens show the new day's state (sprint position, rollover, carried tasks, expired tasks) without the user leaving the app.
- AC-56: Given the last used bucket has been deleted and other buckets remain, when the user creates a task in My Sprint, then the default bucket is the first remaining bucket in creation order.
- AC-57: Given a task was in the "Next sprint" section of a sprint that has passed unseen, when the user opens the app in a later sprint, then the task is in the current sprint and is not marked "carried" (unless it was already carried, in which case it keeps its carried count).
- AC-58: Given the check day has begun and no "Wrap up this sprint" or "Plan next sprint" card exists for the sprint, when something to show arrives (for example a task added to the sprint or a deadline edited into the next sprint), then the card appears at the top of My Sprint.
- AC-59: Given the card exists and everything has been decided and every suggestion handled, when the user views My Sprint, then the card remains in its compact state until the sprint ends, and opening it shows "Nothing left to decide."
- AC-60: Given it is day 1 or 2 of a sprint other than the first, when the user looks in My Sprint, then "Plan this sprint" can be opened on request and no card is shown for it; given it is the first sprint or day 3 or later, then "Plan this sprint" is not available.
- AC-61: Given VoiceOver or Switch Control is running and an undo toast (or the "Marked done" or "Added to next sprint" toast) is shown, when the user only moves VoiceOver focus or changes screens (for example switches between My Sprint and My Buckets), then the toast stays and undo is still available; when the user then makes a change to data, then the toast ends.
- AC-62: Given the app stays open past local midnight while the edit sheet of a task in the sprint is open with typed text, when the task's deadline day ends and it expires, then it leaves the sprint, the sheet switches in place to the Expired task details, and the typed text is kept, not lost.
- AC-63: Given the "Next sprint" section has several tasks, when the user views it, then they are ordered by deadline (soonest first, none last), then creation date.
- AC-64: Given the user sends a task back to its bucket, when the action completes, then no undo toast is shown.
- AC-65: Given a task in the "Done" section, when the user looks for actions on it, then "Send back to bucket" is not offered.
- AC-66: Given the app's data cannot be opened at launch, when the app starts, then an alert "Can't open your tasks" is shown with a "Try Again" button and no mention of lost data; when the user chooses "Try Again", then the app tries to open the data again.
- AC-67: Given the device clock is set back to before the active sprint's first day, when the app is opened, then the sprint is not moved back and the header shows "Day 1".

## 5. Out of scope

- Sprint planning (suggesting tasks whose deadlines fall within the next sprint): separate FSD (V1 feature 3).
- Sprint check and what happens to unfinished tasks at the end of a sprint: separate FSD (V1 feature 4).
- The Expired bucket and what happens to tasks whose deadline passes: separate FSD (V1 feature 5).
- Creating, renaming, deleting buckets and the details of creating or editing tasks outside My Sprint: Buckets and Tasks FSD.
- Notifications of any kind, including sprint start or end reminders (push notifications are V2).
- Sync across devices (V2).
- Ending, pausing or restarting sprints; sprint history, reports, velocity or statistics.
- Capacity limits and warnings about total effort.
- Transferring tasks between buckets in bulk (later, not V1).
- Day-level planning inside a sprint, events, calendar integration, learning from habits.
- Priority, recurring tasks, sub-tasks.
- Teams, sharing, shared sprints.
- Having more than one sprint active, or custom sprints of different length from the chosen setting.
- Manual reordering of tasks; bulk actions other than the multi-select picker.
- A list of completed tasks outside the sprint's "Done" section.

## 6. Open questions for the product owner

Decided: see `docs/DECISIONS.md` (entries of 2026-12-28). This covers sprint length, onboarding without a planning offer, the header naming the last day, the pull-in choices, the sprint badge, the optional "Add to this sprint?", the carried count reset, task deletion without confirmation, done tasks outside a sprint, the corrected check day, no Done on Next sprint tasks, the undo duration with assistive technology (until the next action that changes data; moving focus or changing screens does not end it), an edit sheet switching in place to the Expired task details when its task expires while open, returning to the foreground and midnight counting as the app opening, the card lifecycle after the check day began, the default bucket after deletion, Next sprint tasks of passed sprints, Next sprint ordering by deadline then creation date, no undo toast after "Send back to bucket", no "Send back to bucket" on Done tasks, the sprint never moving back when the clock is set back (header shows Day 1), and the "Can't open your tasks" alert at launch.

Still open: None open.
