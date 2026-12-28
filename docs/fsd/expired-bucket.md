Status: Draft

# FSD: Expired Bucket

Sources: `docs/vision/VISION.md` (Approved), `docs/roadmap/V1.md` (Approved), `docs/DECISIONS.md` (entries of 2026-12-24 and 2026-12-28), `docs/PROPOSED_ANSWERS.md` (answers recorded on 2026-12-28 by delegation), `docs/fsd/buckets-and-tasks.md`, `docs/fsd/sprints.md`, `docs/fsd/sprint-planning.md` and `docs/fsd/sprint-check.md` (Draft, for terms). V1 feature 5 of 5.

## 1. Purpose

Collect, in one place, every task whose deadline has passed without the task being done, so that nothing with a deadline ends unnoticed. Only tasks expire, never buckets: the Expired bucket is a system label that gathers expired tasks. The app fills it automatically and tasks in it are visually marked. From there the user can extend a task's deadline, mark it done, or delete it. This is the last part of the "Stay on track" step of the vision idea ("Tasks past their deadline are collected in one place to extend or delete"). V1 sends no notifications about expired tasks; a count badge on the bucket in My Buckets tells the user.

Vision principles served:
- Principle 4, "Respect deadlines. Nothing with a deadline ends without being brought up, at planning or in the Expired bucket." (primary)
- Principle 1, "Suggest, don't command." The app moves a task here and marks it, but never extends, completes or deletes it on its own. Acting on expired tasks is optional.
- Principle 2, "Fewer, better prompts." No notification is sent in V1; the bucket is a place the user visits, with a quiet count badge.
- Principle 5, "The user picks what goes into a sprint. The app helps; it never decides." The Expired bucket never places a task in a sprint on its own.

Terminology: "task" is the official term. "Bucket", "effort", "deadline type" (Firm, Soft, none/Someday), "deadline date", "sprint", "My Buckets" and "My Sprint" are used as in the other FSDs. "Expired task" means a task that is not done and whose deadline has passed.

## 2. User stories

- US-1: As a busy professional, I want tasks whose deadline passed to be collected automatically in one place, so that I do not have to hunt for what I missed.
- US-2: As a user, I want expired tasks to look different from other tasks, and to see how long they are overdue.
- US-3: As a user, I want to extend the deadline of an expired task, so that I can keep working on it with a new date.
- US-4: As a user, I want to delete an expired task, and to undo the deletion if I slip.
- US-5: As a user, I want the app not to nag me about expired tasks, so that the app stays calm, while still seeing a count when I look.
- US-6: As a user, I want to see the title, effort, deadline and original bucket of an expired task, so that I can decide quickly.
- US-7: As a user, I want to mark an expired task done if I finished it late.
- US-8: As a user, I want to turn an expired task into one with no deadline, so that I do not have to delete a task I still want.

## 3. Behavior and edge cases

### 3.1 The bucket
- The Expired bucket is a system label that the app generates; the user does not create it. It gathers expired tasks.
- It cannot be renamed or deleted. The name "Expired" is reserved, so no user-created bucket can use it.
- It appears in My Buckets only when it holds at least one task. It is not shown when empty.
- A count badge on the Expired bucket in My Buckets shows how many expired tasks it holds. This is the in-app signal that tasks have expired; no notification is sent.
- Tasks cannot be created in it or moved into it by hand. Past deadlines cannot be entered, so a task never starts here.
- Like any bucket it is organisation only. In V1 its tasks can be extended, marked done or deleted; moving them to other buckets is deferred.

### 3.2 When a task moves in
- A task moves to the Expired bucket when its deadline passes and the task is not done. Both Firm and Soft tasks expire.
- A task with no deadline (none/Someday) never expires. A done task never moves here.
- Deadlines are date-only, in the device's local time zone. A deadline passes at the end of its day: a task due today is not expired today, and is expired from the start of the next day.
- The move is automatic. Everything is evaluated against today's date when the app opens, so if the app was not open when the deadline passed, the task shows as expired the next time it opens.
- A manual clock change or time zone change never returns a task from Expired. Only extending, completing or deleting takes a task out.
- The task keeps its title, effort, deadline type, deadline date and original bucket. It shows its original bucket's name and appears only in Expired, not also in the original bucket. The date it expired is the deadline date shown.
- No notification is sent when a task expires.

### 3.3 Tasks in a sprint that expire
- A task in the active sprint (or in the "Next sprint" section) whose deadline passes moves out of the sprint into Expired. It is no longer in My Sprint and is not listed in the Sprint check or suggested in planning.
- It is not carried at the end of a sprint, because it is no longer in the sprint.

### 3.4 Visual marking
- Each expired task is marked with a text label such as "Overdue 3 days" plus a colour change, so the marking does not rely on colour alone.
- The label counts whole days since the deadline date.
- Firm tasks also carry their "Firm" label.

### 3.5 What the user sees for each task
- Title, effort in hours, deadline type, the deadline date that passed, the overdue label, and the original bucket's name.
- Order: most overdue first. No grouping, no limit on how many tasks are shown, even if many expire at once. No manual reordering.

### 3.6 Extending the deadline
- From the Expired bucket the user can extend a task's deadline. Options: "+1 day", "+1 week", or a date picker. The app never suggests a date on its own.
- The new date must be today or later. There is no maximum. A date before today cannot be chosen; if it is attempted, the task is unchanged and the user is told why.
- While extending, the user can also change the deadline type (Firm, Soft, or none/Someday). Changing it to none removes the date, so the task stops being overdue. There is no separate "Dismiss" or "Move to Someday" action.
- Extending does not change the task's title, effort or bucket. There is no undo toast for extending; the user can edit the deadline again.
- After a successful extension the task leaves the Expired bucket and returns to its original bucket with the new deadline (or none). It does not return to a sprint. The original bucket always exists, because deleting a bucket deletes its expired tasks too.
- The extended task is a normal task again. It can be pulled into a sprint, or suggested by planning, under the normal rules.
- If the extended deadline passes again undone, the task moves to Expired again. There is no limit and no message on repeated expiry.
- A task cannot be pulled into a sprint directly from the Expired bucket; its deadline must be extended first.
- No bulk actions: extending is per task.

### 3.7 Marking done and deleting
- From the Expired bucket the user can mark a task done. Late-completed tasks are treated like any other done task.
- From the Expired bucket the user can delete a task. An undo toast follows; undoing restores the task into the Expired bucket with its marking.
- There is no "delete all" or other bulk action.

### 3.8 Deleting buckets
- Deleting a user-created bucket also deletes its expired tasks (Buckets and Tasks FSD). The count in the confirmation includes them. The Expired bucket itself cannot be deleted.

### 3.9 Empty states
- With no expired tasks, the Expired bucket is not shown in My Buckets, so there is no empty state to show.
- When the user deals with the last expired task while viewing the bucket, the bucket disappears from My Buckets and the user is returned to the My Buckets list.
- First launch, no tasks: no Expired bucket.

### 3.10 Offline and permissions
- V1 stores data on one device. Moving tasks to Expired, extending, completing and deleting all work with no network connection and require no account.
- V1 has no notifications and asks for no device permissions. Nothing here can be blocked by a denied permission.
- Data is not synced across devices in V1 (iCloud sync is deferred to V2).
- Expired status and the user's actions on it are still present after the app is closed and reopened.

### 3.11 Errors
- If a move, extension, completion or deletion cannot be saved, the user is told, the task stays as it was, and the user can retry. A date the user entered is not lost.

## 4. Acceptance criteria

- AC-1: Given a task with a Firm or Soft deadline date that is not done, when its deadline day has ended, then the task is in the Expired bucket.
- AC-2: Given a task with deadline type none (Someday), when any amount of time passes, then it does not move to the Expired bucket.
- AC-3: Given a task that is done, when its deadline date passes, then it does not move to the Expired bucket.
- AC-4: Given a task has a deadline of today or later, when the user views the Expired bucket, then that task is not in it.
- AC-5: Given a task has moved to the Expired bucket, when the user views it there, then it shows a text label such as "Overdue 3 days" and a colour change, distinct from tasks that have not expired.
- AC-6: Given a task in the Expired bucket, when the user views it, then its title, effort in hours, deadline type, the deadline date that passed and its original bucket's name are shown and unchanged.
- AC-7: Given the app was closed when a task's deadline passed, when the user next opens the app, then the task is in the Expired bucket.
- AC-8: Given a task moves to the Expired bucket, when it does, then no notification is sent to the user.
- AC-9: Given an expired task, when the user extends its deadline to today or a later date, then the task leaves the Expired bucket, returns to its original bucket with the new deadline date, and its title, effort and bucket are unchanged.
- AC-10: Given an expired task, when the user tries to extend its deadline to a date before today, then the task is unchanged and the user is told the date must be today or later.
- AC-11: Given an expired task, when the user deletes it, then the task is removed from the Expired bucket and an undo toast is shown.
- AC-12: Given the user just deleted an expired task, when they use the undo toast, then the task is back in the Expired bucket, unchanged.
- AC-13: Given tasks in the Expired bucket, when the user does not act on them, then the app does not extend, delete, complete or move them on its own.
- AC-14: Given the user acts on one expired task, when the action completes, then no other task is changed.
- AC-15: Given an extended task whose new deadline passes while it is still not done, when its deadline day ends, then the task moves to the Expired bucket again.
- AC-16: Given no tasks have expired, when the user opens My Buckets, then the Expired bucket is not shown.
- AC-17: Given the user has no network connection, when tasks expire and the user extends, completes or deletes an expired task, then each works exactly as when online.
- AC-18: Given V1 asks for no device permission, when tasks expire, then the Expired bucket is still filled and usable.
- AC-19: Given the user extended or deleted expired tasks, when the app is closed and reopened, then those changes are still applied and the remaining tasks are still in the Expired bucket.
- AC-20: Given an extension or deletion cannot be saved, when the user is told of the failure, then the task is unchanged and the user can retry without re-entering the date.
- AC-21: Given the Expired bucket is shown in My Buckets, when the user tries to rename or delete the bucket itself, then this is not possible.
- AC-22: Given an expired task is marked by a colour change, when the user views it, then the same information is also conveyed by the text label, so colour alone is never the only signal.
- AC-23: Given a task in the active sprint passes its deadline undone, when its deadline day ends, then it leaves the sprint and is in the Expired bucket, is not listed in the Sprint check, and is not marked done.
- AC-24: Given the Expired bucket holds tasks, when the user opens My Buckets, then a count badge on the bucket shows the number of expired tasks.
- AC-25: Given an expired task, when the user extends it, then they can choose "+1 day", "+1 week" or a date from a date picker, and the app does not suggest a date on its own.
- AC-26: Given an expired task, when the user extends it and also changes the deadline type to none (Someday), then the task leaves Expired with no deadline date and returns to its original bucket.
- AC-27: Given an expired task, when the user extends it and changes the type between Firm and Soft, then the new type is saved with the new date.
- AC-28: Given an expired task, when the user marks it done, then it leaves the Expired bucket and is treated like any other done task.
- AC-29: Given several expired tasks, when the user views the bucket, then they are listed most overdue first, with no limit on the number shown.
- AC-30: Given an expired task, when the user looks for a way to pull it into a sprint, then none is offered until its deadline is extended.
- AC-31: Given an expired task shows its original bucket's name, when the user views its original bucket in My Buckets, then the task is not listed there as well.
- AC-32: Given a user-created bucket holds expired tasks, when the user deletes that bucket and confirms, then its expired tasks are deleted with it and are counted in the confirmation.
- AC-33: Given the device clock or time zone changes, when the app is opened, then no task returns from the Expired bucket because of the change.
- AC-34: Given the user acts on the last expired task, when the action completes, then the Expired bucket is no longer shown in My Buckets.
- AC-35: Given the user creates or edits a task, when they enter a deadline in the past, then it cannot be entered, so a task never starts in the Expired bucket.
- AC-36: Given a task whose deadline is today, when today has not ended, then it is not expired; when the next day begins, then it is expired and labelled as overdue.

## 5. Out of scope

- Notifications about expired tasks of any kind (push, app icon badge, reminders). Deferred; vision "Later" list. The in-app count badge on the bucket is in scope.
- Sprint planning (suggesting tasks whose deadlines fall within the next sprint): separate FSD (V1 feature 3). Expired tasks are not suggested there.
- Sprint check (what to do with unfinished tasks at the check day of a sprint): separate FSD (V1 feature 4). Expired tasks are not listed there.
- Sprints, onboarding, My Sprint and pulling tasks into a sprint: Sprints FSD.
- Creating, renaming and deleting user buckets, and creating and editing tasks in general: Buckets and Tasks FSD.
- Moving expired tasks to other buckets (deferred beyond V1).
- Bulk actions (extend all, delete all) and limits.
- A separate "Dismiss" or "Move to Someday" action (converting to none while extending covers it).
- Priority, recurring tasks, automatic rescheduling or auto-extension of deadlines, suggesting new dates.
- History or statistics of missed deadlines.
- Calendar integration, events, day-level nudges.
- Teams, sharing, sync across devices (V2).

## 6. Open questions for the product owner

Decided (see `docs/DECISIONS.md`, 2026-12-28, and `docs/PROPOSED_ANSWERS.md`):
- Firm and Soft both expire ("Firm and Soft tasks both expire...").
- Only tasks expire; the Expired bucket cannot be renamed or deleted and is shown only when it holds tasks; move to other buckets deferred ("Only tasks expire, not buckets...").
- No direct pull into a sprint ("A task cannot be pulled into a sprint directly from the Expired bucket...").
- Date-only, end of day, evaluated on open, no return from Expired on clock change ("Dates and time...").
- In-app count badge, no notifications, no permissions ("V1 prompts are in-app only...").
- Original bucket shown, "Overdue 3 days" label plus colour, most overdue first, extend options and rules, change type including to none, mark done, delete with undo, no bulk actions, no limits ("A task whose deadline passes moves out of any sprint into Expired...").
- Deleting a bucket deletes its expired tasks ("Deleting a bucket deletes its open tasks...").
- Past dates cannot be entered ("New task defaults...").
- Undo toast for deletion; no undo for extending (`docs/PROPOSED_ANSWERS.md` G5, Expired Q17).

Still open (not covered by the decisions):
1. Are "+1 day" and "+1 week" counted from today or from the old deadline date? Counting from the old date can leave the new date before today.
2. Where in My Buckets does the Expired bucket sit among the user's buckets (for example first, last)? Buckets are otherwise in creation order.
3. Can the title or effort of an expired task be edited while it is in Expired, or only the deadline (via extending)?
4. A task marked done from Expired is not in any sprint, so no "Done" section shows it and it cannot be un-done (same gap as the Buckets and Tasks FSD, Open questions 3). Is that intended?
5. Does deleting an expired task need a confirmation question before the undo toast, as for other tasks (Buckets and Tasks FSD, Open questions 1)?
