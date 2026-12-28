Status: Draft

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
- US-5: As a user, I want to pull any task from any bucket into a sprint, so that I decide what I am committing to.
- US-6: As a user, I want to open My Sprint and see everything I have committed to in one place, so that I know what I am doing now.
- US-7: As a user, I want to see which day of the sprint it is and when it ends.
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
- At the end of onboarding, planning for the first sprint is offered once, with a clear "Skip" (see the Sprint planning FSD).

### 3.2 Changing the sprint length later
- The sprint length is changed in a settings screen reached from My Sprint. It uses the same 1 to 4 weeks range.
- A change applies from the next sprint. The current sprint keeps its original length and end date. The app tells the user this when they make the change, including when the new length will take effect.
- If the user changes the length more than once during a sprint, the most recent choice applies to the next sprint.

### 3.3 Back-to-back sprints and time
- Sprints run back to back: when one ends, the next begins immediately, with no gap. Sprints start and end at local midnight.
- Exactly one sprint is active at any time. There is no ending, pausing or restarting of sprints, and there is no sprint history in V1.
- My Sprint shows the sprint's position and end, for example "Day 5 of 14, ends Sat 12 Jan".
- Everything is evaluated against today's date each time the app opens. A manual clock change or time zone change never returns a task from the Expired bucket.
- Sprints that pass unseen are not backfilled. The current sprint is the one containing today. Unfinished tasks of earlier sprints that had no decision are carried into the current sprint once, marked "carried". Nothing else is shown about the missed sprints. Tasks whose deadline passed in the meantime are in the Expired bucket instead (see the Expired bucket FSD).
- What happens to unfinished tasks when a sprint ends: those with no decision are carried into the next sprint, marked "carried" (defined in the Sprint check FSD).

### 3.4 Pulling tasks into a sprint and sending them back
- The user can pull any open task from any bucket into a sprint. Bucket does not restrict this.
- There are two ways, both always available:
  - "Add to sprint" on a task in My Buckets.
  - An "Add tasks" picker in My Sprint, where several tasks can be selected at once. This is the only multi-select in V1.
- Tasks can be added to the next sprint at any time, through the same actions. While the current sprint runs, they appear in a "Next sprint" section of My Sprint. Planning is not the only way in. How the user chooses between the current and the next sprint is an open question (Open questions 1).
- A task pulled in keeps its bucket, effort, deadline type and deadline date. It is shown in My Sprint, and in My Buckets it shows a sprint badge.
- A task can be in at most one sprint at a time. A task already in a sprint is not duplicated by pulling it again.
- Done tasks cannot be pulled in.
- A task in the Expired bucket cannot be pulled into a sprint directly. Its deadline must be extended first (see the Expired bucket FSD).
- The app is silent when a task is pulled in whose deadline is after the sprint ends. A task with a deadline already passed cannot be pulled in, because it is in Expired.
- The app never adds a task to a sprint on its own. Suggestions belong to the Sprint planning FSD, and there the user decides.
- A task can be removed from a sprint at any time with the action "Send back to bucket" (the same name as in the Sprint check). The task stays in its bucket with its attributes unchanged.
- Deleting a task, or deleting a bucket whose tasks are in the sprint, removes those tasks from the sprint.
- A task whose deadline passes while it is in a sprint leaves the sprint and moves to the Expired bucket.
- Editing a task in the sprint (title, effort, deadline, bucket) is allowed and saved. The task stays in the sprint, and My Sprint reflects the change.

### 3.5 My Sprint view
My Sprint is one of the two core views. It shows:
- The header: "Day 5 of 14, ends Sat 12 Jan" and the effort line "9 of 18h done" (effort of done tasks versus total effort in the sprint). There is no capacity limit and no warning that the total is too large.
- The tasks of the active sprint, each with title, effort in hours, deadline type (Firm carries a "Firm" label) and date if any, and bucket name. Carried tasks show "carried" and the number of times carried.
- Not-done tasks before done tasks; within each group, by deadline (soonest first, none last), then creation date. No manual reordering, no limit on the number of tasks.
- A "Done" section with tasks marked done in this sprint. Done tasks stay there until the sprint ends. Tapping a done task un-does it while its sprint is active.
- A "Next sprint" section with tasks already placed in the next sprint (added by the user, accepted in planning, or carried). It is shown only when it has tasks.
- A way to create a task and a way to pull existing tasks in ("Add tasks").
- The "Wrap up this sprint" card when it applies (see the Sprint check and Sprint planning FSDs), and access to the length setting.

Other behavior:
- Tasks can be marked done from My Sprint. The effect is the same as marking done anywhere else.
- Tapping a task opens the same task details and editing as in My Buckets.

### 3.6 Task creation from within My Sprint
- The user can create a task from My Sprint using the same fields and defaults as in My Buckets: only a title is required; effort 1, deadline none, bucket = the last used bucket (Inbox at first). The user can change the bucket before saving.
- A task created in My Sprint is automatically placed in the active sprint when saved.
- If no bucket exists, the user is asked to create one inline.
- Creating the task works with no network connection. If saving fails, the user is told and the entered text is not lost.

### 3.7 Empty states
- First launch before onboarding completes: onboarding is shown, not My Sprint.
- Active sprint with no tasks: My Sprint shows an empty state that explains a sprint is where the user commits to tasks, and offers both creating a new task and pulling an existing one. If there are no open tasks to pull, that option is not offered.
- All tasks in the sprint are done: My Sprint still shows them in the "Done" section and does not end the sprint early.
- Pulling when no open task is available shows an empty state saying there is nothing to pull.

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
- AC-5: Given onboarding is completed, when the user opens My Sprint, then it shows the position and end of the active sprint in the form "Day 5 of 14, ends Sat 12 Jan".
- AC-6: Given a sprint is active, when the user changes the sprint length in the settings reached from My Sprint, then the active sprint keeps its original length and end date.
- AC-7: Given the user changed the sprint length during a sprint, when that sprint ends, then the next sprint has the new length.
- AC-8: Given the user changes the sprint length, when they confirm the change, then the app tells them that it applies from the next sprint.
- AC-9: Given the user changed the sprint length more than once in the same sprint, when the next sprint starts, then it has the length from the most recent change.
- AC-10: Given a sprint reaches its end, when the next period begins, then a new sprint is active immediately, starting at local midnight, with no gap between the two.
- AC-11: Given the app is in use at any time after onboarding, when the sprints are examined, then exactly one sprint is active.
- AC-12: Given open tasks exist in several different buckets, when the user opens the "Add tasks" picker, then every open task that is not in a sprint and not in Expired can be chosen regardless of its bucket, and several can be selected at once.
- AC-13: Given a task is pulled into the sprint, when the user views My Sprint, then the task appears there with its title, effort in hours, deadline type, deadline date (if any) and bucket name.
- AC-14: Given a task is pulled into the sprint, when the user views its bucket, then the task still belongs to that bucket, shows a sprint badge, and its effort and deadline are unchanged.
- AC-15: Given the user has not pulled or created any task, when the sprint is active, then no task is in the sprint (the app never adds tasks on its own).
- AC-16: Given a task is already in a sprint, when the user tries to pull it in again, then it is not duplicated and it is in one sprint only.
- AC-17: Given a done task, when the user looks for tasks to pull into a sprint, then the done task is not offered.
- AC-18: Given the active sprint has no tasks, when the user opens My Sprint, then an empty state is shown that offers creating a new task and, if open tasks exist, pulling an existing one.
- AC-19: Given the user is in My Sprint, when they create a task with only a title and save, then the task is saved with effort 1, deadline none and the last used bucket, and appears in My Sprint.
- AC-20: Given the user is in My Sprint creating a task, when they save with an empty title, then the task is not created and the user is told a title is required.
- AC-21: Given a task was created from My Sprint, when the user opens its bucket in My Buckets, then the task is there and its bucket is the one chosen at creation.
- AC-22: Given the user is creating a task in My Sprint, when they change the bucket before saving, then the task is saved in the chosen bucket and is in the sprint.
- AC-23: Given a task in the sprint, when the user edits its title, effort, deadline type, deadline date or bucket and saves, then the change is shown in My Sprint and the task remains in the sprint.
- AC-24: Given a task in the sprint, when the user marks it done from My Sprint, then it moves to the "Done" section of My Sprint and no longer shows in its bucket.
- AC-25: Given a task in the sprint or in the "Next sprint" section, when the user chooses "Send back to bucket", then it is no longer in My Sprint and remains in its bucket with its attributes unchanged.
- AC-26: Given the user has no network connection, when they complete onboarding, change the sprint length, pull a task, send a task back, or create a task from My Sprint, then each action works exactly as when online.
- AC-27: Given V1 never asks for any device permission, when the user uses any part of this feature, then everything works.
- AC-28: Given onboarding is complete and tasks are in the sprint, when the app is closed and reopened within the sprint, then the same sprint, its end date, its tasks and the chosen sprint length are still present.
- AC-29: Given a task creation from My Sprint fails to save, when the user is told of the failure, then the text they entered is still available to retry.
- AC-30: Given the user is in My Sprint or My Buckets, when they look for a way to create a task, then it is available in both views.
- AC-31: Given a task in the "Done" section of the active sprint, when the user taps it, then it is un-done and returns to the not-done tasks of the sprint.
- AC-32: Given the sprint has ended, when the new sprint begins, then done tasks of the ended sprint no longer appear in My Sprint.
- AC-33: Given a task is placed in the next sprint (by "Add to sprint", the picker, planning or a carry), when the user views My Sprint while the current sprint runs, then the task appears under "Next sprint" and not among the current sprint's tasks.
- AC-34: Given a task is pulled into a sprint, when its deadline is after the sprint ends, then the app shows no message about it.
- AC-35: Given a task is in a sprint, when the user deletes it or deletes its bucket, then the task is removed from the sprint.
- AC-36: Given a task is in the sprint, when its deadline passes, then it leaves the sprint and is in the Expired bucket.
- AC-37: Given a task is in the Expired bucket, when the user looks for tasks to pull into a sprint, then it is not offered, and no "Add to sprint" action is available on it until its deadline is extended.
- AC-38: Given the sprint has tasks, when the user views My Sprint, then the effort line shows effort done versus total in hours (for example "9 of 18h done") with no capacity limit and no warning.
- AC-39: Given the sprint has tasks, when the user views them, then not-done tasks come before done tasks, each group ordered by deadline (soonest first, none last), then creation date.
- AC-40: Given a task was carried, when the user views it in My Sprint, then it shows "carried" and the number of times carried.
- AC-41: Given the app was not opened for one or more whole sprints, when the user opens it, then the current sprint is the one containing today, unfinished tasks of the passed sprints without a decision are carried into it once and marked "carried", and no screen about the missed sprints is shown.
- AC-42: Given the device clock or time zone changes, when the app is opened, then sprint and deadline status are evaluated against today's date, and no task returns from the Expired bucket because of the change.

## 5. Out of scope

- Sprint planning (suggesting tasks whose deadlines fall within the next sprint): separate FSD (V1 feature 3).
- Sprint check at 90% of the sprint, and what happens to unfinished tasks at the end of a sprint: separate FSD (V1 feature 4).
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

## 6. Open questions for the product owner

Decided (see `docs/DECISIONS.md`, 2026-12-28, and `docs/PROPOSED_ANSWERS.md`):
- Sprint length 1 to 4 whole weeks, default 2 ("Sprint length is a whole number of weeks...").
- Onboarding cannot be skipped, first sprint starts the same day, length setting lives in settings reached from My Sprint, header "Day 5 of 14, ends Sat 12 Jan" ("Onboarding cannot be skipped...").
- Sprints start and end at local midnight; clock changes do not return tasks from Expired ("Dates and time...").
- Unseen sprints are not backfilled ("Sprints that pass unseen are not backfilled...").
- Pull-in from My Buckets and My Sprint, next sprint at any time, "Send back to bucket", deletion removes from sprint ("Tasks can be pulled into a sprint...").
- Expired tasks cannot be pulled in directly ("A task cannot be pulled into a sprint directly from the Expired bucket...").
- Effort total "9 of 18h done", no capacity, no ending or history ("My Sprint shows effort done versus total...").
- Effort shown in hours, ordering, no limits ("Effort is shown as hours...", "No manual reordering...").
- Done section, un-do while active ("Done tasks leave the bucket view...").
- Multi-select only in the picker ("Undo toast for deleting...").
- Carried tasks marked "carried" ("Unfinished sprint tasks with no decision... are carried").
- No device permissions in V1 ("V1 prompts are in-app only...").

Still open (not covered by the decisions):
1. When the user pulls a task in (through "Add to sprint" or the picker), how do they choose between the current sprint and the next sprint? The decisions say both are possible but not how the choice is made. Can a task already in the current sprint be moved to the next sprint outside the sprint check?
2. Does "ends Sat 12 Jan" in the header name the last day of the sprint (which then still counts as part of it) or the first day of the next sprint? Sprints end at local midnight, so the two readings differ by one day.
3. My Buckets shows a sprint badge for tasks in the active sprint. Is the same badge shown for tasks in the "Next sprint" section that are not carried?
4. The planning offer at the end of onboarding (one extra view before My Sprint) sits next to the "one tap to start; no extra views" rationale. Please confirm the once-only offer with "Skip" is wanted (also raised in the Sprint planning FSD).
