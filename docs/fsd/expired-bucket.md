Status: Approved

# FSD: Expired Bucket

Sources: `docs/vision/VISION.md` (Approved), `docs/roadmap/V1.md` (Approved), `docs/DECISIONS.md` (entries of 2026-12-24 and 2026-12-28), `docs/PROPOSED_ANSWERS.md` (answers recorded on 2026-12-28 by delegation), `docs/fsd/buckets-and-tasks.md`, `docs/fsd/sprints.md`, `docs/fsd/sprint-planning.md` and `docs/fsd/sprint-check.md` (Draft, for terms). V1 feature 5 of 5.

## 1. Purpose

Collect, in one place, every task whose deadline has passed without the task being done, so that nothing with a deadline ends unnoticed. Only tasks expire, never buckets: the Expired bucket is a system label that gathers expired tasks. The app fills it automatically and tasks in it are visually marked. From there the user can extend a task's deadline, edit its title or effort, mark it done, or delete it. This is the last part of the "Stay on track" step of the vision idea ("Tasks past their deadline are collected in one place to extend or delete"). V1 sends no notifications about expired tasks; a count badge on the bucket in My Buckets tells the user, and the bucket sits first in My Buckets so it is seen first.

Vision principles served:
- Principle 4, "Respect deadlines. Nothing with a deadline ends without being brought up, at planning or in the Expired bucket." (primary)
- Principle 1, "Suggest, don't command." The app moves a task here and marks it, but never extends, completes or deletes it on its own. Acting on expired tasks is optional.
- Principle 2, "Fewer, better prompts." No notification is sent in V1; the bucket is a place the user visits, with a quiet count badge.
- Principle 5, "The user picks what goes into a sprint. The app helps; it never decides." The Expired bucket never places a task in a sprint on its own.

Terminology: "task" is the official term. "Bucket", "effort", "deadline type" (Firm, Soft, none/Someday), "deadline date", "sprint", "My Buckets" and "My Sprint" are used as in the other FSDs. "Expired task" means a task that is not done and whose deadline has passed.

## 2. User stories

- US-1: As a busy professional, I want tasks whose deadline passed to be collected automatically in one place, so that I do not have to hunt for what I missed.
- US-2: As a user, I want expired tasks to look different from other tasks, and to see how long they are overdue.
- US-3: As a user, I want to extend the deadline of an expired task, counting from today, so that I can keep working on it with a new date that is never in the past.
- US-4: As a user, I want to delete an expired task at once, and to undo the deletion if I slip.
- US-5: As a user, I want the app not to nag me about expired tasks, so that the app stays calm, while still seeing a count when I look.
- US-6: As a user, I want to see the title, effort, deadline and original bucket of an expired task, so that I can decide quickly, and to correct its title or effort.
- US-7: As a user, I want to mark an expired task done if I finished it late.
- US-8: As a user, I want to turn an expired task into one with no deadline, so that I do not have to delete a task I still want.

## 3. Behavior and edge cases

### 3.1 The bucket
- The Expired bucket is a system label that the app generates; the user does not create it. It gathers expired tasks.
- It cannot be renamed or deleted. The name "Expired" is reserved, so no user-created bucket can use it.
- It appears in My Buckets only when it holds at least one task. It is not shown when empty. When shown, it sits first in My Buckets, before the user-created buckets (which stay in creation order).
- A count badge on the Expired bucket in My Buckets shows how many expired tasks it holds. This is the in-app signal that tasks have expired; no notification is sent.
- Tasks cannot be created in it or moved into it by hand. Past deadlines cannot be entered, so a task never starts here.
- Like any bucket it is organisation only. In V1 its tasks can be extended, edited (title and effort), marked done or deleted; moving them to other buckets is deferred.

### 3.2 When a task moves in
- A task moves to the Expired bucket when its deadline passes and the task is not done. Both Firm and Soft tasks expire.
- A task with no deadline (none/Someday) never expires. A done task never moves here.
- Deadlines are date-only, in the device's local time zone. A deadline passes at the end of its day: a task due today is not expired today, and is expired from the start of the next day.
- The move is automatic. Everything is evaluated against today's date each time the app opens, which includes returning to the app from the background. So if the app was not open when the deadline passed, the task shows as expired the next time it opens.
- While the app stays open, the day change at local midnight is also evaluated: a task whose deadline day has just ended moves to Expired at that moment, and an open My Buckets, My Sprint or Expired view updates without the user having to leave the app.
- If the task's edit sheet is open when it expires (for example at midnight), the sheet switches in place to the Expired task details, and any text the user had typed is kept and not lost. From then on the task's deadline can change only by extending (see 3.6).
- A manual clock change or time zone change never returns a task from Expired. Only extending, completing or deleting takes a task out.
- The task keeps its title, effort, deadline type, deadline date and original bucket. It shows its original bucket's name and appears only in Expired, not also in the original bucket. The date it expired is the deadline date shown.
- No notification is sent when a task expires.

### 3.3 Tasks in a sprint that expire
- A task in the active sprint (or in the "Next sprint" section) whose deadline passes moves out of the sprint into Expired. It is no longer in My Sprint and is not listed in the Sprint check or suggested in planning.
- It is not carried at the end of a sprint, because it is no longer in the sprint. If it had been carried, its carried count is reset to zero when it expires (Sprint check FSD).

### 3.4 Visual marking
- Each expired task is marked with a neutral plain-text label such as "Due 3 days ago". There is no colour change, no red and no banner, so the marking never relies on colour.
- The label counts whole days since the deadline date.
- If the device clock has been set back so that the day count would be zero or negative (the task would not yet be overdue by the clock), the label shows the deadline date instead, for example "Due Mon 7 Jan". The task stays in Expired (3.2).
- Firm tasks also carry their "Firm" label.

### 3.5 What the user sees for each task
- Title, effort in hours, deadline type, the deadline date that passed, the overdue label, and the original bucket's name.
- Order: most overdue first. Tasks with the same deadline date are ordered Firm first, then oldest created first. No grouping, no limit on how many tasks are shown, even if many expire at once. No manual reordering.

### 3.6 Editing and extending the deadline
- While a task is in the Expired bucket, the user can edit its title and effort (same rules as elsewhere: title at most 120 characters and not empty, trimmed of leading and trailing spaces, a title of only spaces counts as empty; effort 1 to 10). The task stays in Expired after such an edit. Its deadline changes only by extending, and its bucket cannot be changed here. This also holds for a task that expired while its edit sheet was open (see 3.2): the deadline of an expired task can be changed only by extending.
- From the Expired bucket the user can extend a task's deadline. Options: "+1 day", "+1 week", or a date picker. "+1 day" and "+1 week" count from today, not from the old deadline, so the new date is always in the future or today. The app never suggests a date on its own.
- With the date picker, the new date must be today or later. There is no maximum. A date before today cannot be chosen; if it is attempted, the task is unchanged and the user is told why.
- While extending, the user can also change the deadline type (Firm, Soft, or none/Someday). Changing it to none removes the date, so the task stops being overdue. There is no separate "Dismiss" or "Move to Someday" action.
- Extending does not change the task's title, effort or bucket. There is no undo toast for extending; the user can edit the deadline again.
- After a successful extension the task leaves the Expired bucket and returns to its original bucket with the new deadline (or none). It does not return to a sprint. The original bucket always exists, because deleting a bucket deletes its expired tasks too.
- The extended task is a normal task again. It can be pulled into a sprint, or suggested by planning, under the normal rules. Because extending sets a new deadline, when the new deadline is inside the current sprint the optional "Add to this sprint?" offer applies as for any task whose deadline is newly set or changed (Buckets and Tasks FSD); if it is ignored, it is not repeated for the same task and deadline.
- If the extended deadline passes again undone, the task moves to Expired again. There is no limit and no message on repeated expiry.
- A task cannot be pulled into a sprint directly from the Expired bucket; its deadline must be extended first.
- No bulk actions: extending is per task.

### 3.7 Marking done and deleting
- From the Expired bucket the user can mark a task done. The task is completed and leaves the view. It is in no sprint, so it has no entry in a "Done" section and cannot be un-done by tapping. The only way back is the undo toast shown right after marking it done, which restores it to the Expired bucket unchanged.
- From the Expired bucket the user can delete a task. No confirmation is asked: the task is deleted at once and an undo toast is shown. Undoing restores the task into the Expired bucket with its marking.
- Undo toast timing is as defined in the Buckets and Tasks FSD ("Undo toasts"): 6 seconds, or until the user's next action that changes data while VoiceOver or Switch Control is running. Moving VoiceOver focus or changing screens does not end the undo.
- There is no "delete all" or other bulk action.

### 3.8 Deleting buckets
- Deleting a user-created bucket also deletes its expired tasks (Buckets and Tasks FSD). The count in the confirmation includes them. Undoing the deletion restores them to the Expired bucket. The Expired bucket itself cannot be deleted.
- Deleting a bucket ends any undo toast still pending for one of its tasks (for example an expired task just deleted or marked done): that undo is no longer offered, and only the bucket deletion's own undo applies.

### 3.9 Empty states
- With no expired tasks, the Expired bucket is not shown in My Buckets, so there is no empty state to show.
- When the user deals with the last expired task while viewing the bucket, the bucket disappears from My Buckets and the user is returned to the My Buckets list. If the user then undoes the action within the toast, the task and the bucket return.
- First launch, no tasks: no Expired bucket.

### 3.10 Offline and permissions
- V1 stores data on one device. Moving tasks to Expired, extending, editing, completing and deleting all work with no network connection and require no account.
- V1 has no notifications and asks for no device permissions. Nothing here can be blocked by a denied permission.
- Data is not synced across devices in V1 (iCloud sync is deferred to V2).
- Expired status and the user's actions on it are still present after the app is closed and reopened.

### 3.11 Errors
- If an extension, edit, completion or deletion cannot be saved, the user is told, the task stays as it was, and the user can retry. A date the user entered is not lost.
- If the automatic move of tasks into Expired cannot be saved, the app shows an alert with a retry option. The alert is worded about saving (for example that changes could not be saved), not about expiry, and nothing is lost.

## 4. Acceptance criteria

- AC-1: Given a task with a Firm or Soft deadline date that is not done, when its deadline day has ended, then the task is in the Expired bucket.
- AC-2: Given a task with deadline type none (Someday), when any amount of time passes, then it does not move to the Expired bucket.
- AC-3: Given a task that is done, when its deadline date passes, then it does not move to the Expired bucket.
- AC-4: Given a task has a deadline of today or later, when the user views the Expired bucket, then that task is not in it.
- AC-5: Given a task has moved to the Expired bucket, when the user views it there, then it shows a plain-text label such as "Due 3 days ago", distinct from tasks that have not expired, with no colour change.
- AC-6: Given a task in the Expired bucket, when the user views it, then its title, effort in hours, deadline type, the deadline date that passed and its original bucket's name are shown and unchanged.
- AC-7: Given the app was closed or in the background when a task's deadline passed, when the user next opens the app or returns to it, then the task is in the Expired bucket.
- AC-8: Given a task moves to the Expired bucket, when it does, then no notification is sent to the user.
- AC-9: Given an expired task, when the user extends its deadline to today or a later date, then the task leaves the Expired bucket, returns to its original bucket with the new deadline date, and its title, effort and bucket are unchanged.
- AC-10: Given an expired task, when the user tries to extend its deadline to a date before today, then the task is unchanged and the user is told the date must be today or later.
- AC-11: Given an expired task, when the user deletes it, then the task is removed from the Expired bucket at once, with no confirmation question, and an undo toast is shown.
- AC-12: Given the user just deleted an expired task, when they use the undo toast within its window (6 seconds, or until the next action that changes data while VoiceOver or Switch Control is running), then the task is back in the Expired bucket, unchanged.
- AC-13: Given tasks in the Expired bucket, when the user does not act on them, then the app does not extend, delete, complete or move them on its own.
- AC-14: Given the user acts on one expired task, when the action completes, then no other task is changed.
- AC-15: Given an extended task whose new deadline passes while it is still not done, when its deadline day ends, then the task moves to the Expired bucket again.
- AC-16: Given no tasks have expired, when the user opens My Buckets, then the Expired bucket is not shown.
- AC-17: Given the user has no network connection, when tasks expire and the user extends, completes or deletes an expired task, then each works exactly as when online.
- AC-18: Given V1 asks for no device permission, when tasks expire, then the Expired bucket is still filled and usable.
- AC-19: Given the user extended or deleted expired tasks, when the app is closed and reopened, then those changes are still applied and the remaining tasks are still in the Expired bucket.
- AC-20: Given an extension or deletion cannot be saved, when the user is told of the failure, then the task is unchanged and the user can retry without re-entering the date.
- AC-21: Given the Expired bucket is shown in My Buckets, when the user tries to rename or delete the bucket itself, then this is not possible.
- AC-22: Given an expired task, when the user views it, then it is marked by the text label alone, so no information depends on colour.
- AC-23: Given a task in the active sprint passes its deadline undone, when its deadline day ends, then it leaves the sprint and is in the Expired bucket, is not listed in the Sprint check, and is not marked done.
- AC-24: Given the Expired bucket holds tasks, when the user opens My Buckets, then a count badge on the bucket shows the number of expired tasks.
- AC-25: Given an expired task, when the user extends it, then they can choose "+1 day", "+1 week" or a date from a date picker, and the app does not suggest a date on its own.
- AC-26: Given an expired task, when the user extends it and also changes the deadline type to none (Someday), then the task leaves Expired with no deadline date and returns to its original bucket.
- AC-27: Given an expired task, when the user extends it and changes the type between Firm and Soft, then the new type is saved with the new date.
- AC-28: Given an expired task, when the user marks it done, then it leaves the Expired bucket and the view, no "Done" entry is shown for it, and an undo toast is shown; when the toast has gone, then it cannot be un-done.
- AC-29: Given several expired tasks, when the user views the bucket, then they are listed most overdue first, with no limit on the number shown; tasks with the same deadline date are listed Firm first, then oldest created first.
- AC-30: Given an expired task, when the user looks for a way to pull it into a sprint, then none is offered until its deadline is extended.
- AC-31: Given an expired task shows its original bucket's name, when the user views its original bucket in My Buckets, then the task is not listed there as well.
- AC-32: Given a user-created bucket holds expired tasks, when the user deletes that bucket and confirms, then its expired tasks are deleted with it and are counted in the confirmation.
- AC-33: Given the device clock or time zone changes, when the app is opened, then no task returns from the Expired bucket because of the change.
- AC-34: Given the user acts on the last expired task, when the action completes, then the Expired bucket is no longer shown in My Buckets.
- AC-35: Given the user creates or edits a task, when they enter a deadline in the past, then it cannot be entered, so a task never starts in the Expired bucket.
- AC-36: Given a task whose deadline is today, when today has not ended, then it is not expired; when the next day begins, then it is expired and labelled with how long ago it was due.
- AC-37: Given today is Wed 9 Jan and an expired task was due Mon 7 Jan, when the user chooses "+1 day", then the new deadline is Thu 10 Jan; when the user chooses "+1 week", then it is Wed 16 Jan (counted from today, not from the old deadline).
- AC-38: Given the Expired bucket is shown in My Buckets together with user-created buckets, when the user views the list, then the Expired bucket is the first entry and the user-created buckets follow in creation order.
- AC-39: Given an expired task, when the user edits its title or effort and saves, then the new values are shown, the task stays in Expired with its deadline unchanged, and an empty title (or one of only spaces) or an effort outside 1 to 10 is not accepted.
- AC-40: Given an expired task, when the user looks for a way to change its bucket or its deadline other than by extending, then none is offered in the Expired bucket.
- AC-41: Given the user just marked an expired task done, when they use the undo toast, then the task is back in the Expired bucket, unchanged and not done.
- AC-42: Given a user-created bucket holding expired tasks was deleted, when the user undoes the deletion within the undo window (6 seconds, or until the next action that changes data while VoiceOver or Switch Control is running), then the bucket is restored and its expired tasks are back in the Expired bucket.
- AC-43: Given VoiceOver or Switch Control is running, when an undo toast appears after deleting an expired task or marking it done, then it stays until the user's next action that changes data instead of timing out; given neither is running, then it stays for 6 seconds.
- AC-44: Given the app stays open in the foreground, when local midnight ends a task's deadline day, then the task moves to the Expired bucket at that moment and open screens (My Buckets, My Sprint, the Expired bucket) show it, without the user leaving the app.
- AC-45: Given the app was in the background across one or more midnights, when the user returns to it, then tasks whose deadline day has ended are in the Expired bucket, as if the app had just opened.
- AC-46: Given an expired task is extended to a date inside the current sprint, when the extension is saved, then the optional "Add to this sprint?" offer is shown; when it was ignored for that task and date, then it is not shown again for the same task and date.
- AC-47: Given VoiceOver or Switch Control is running and an undo toast for an expired task is shown, when the user only moves VoiceOver focus or changes screens, then the toast stays and undo is still available; when the user then makes a change to data, then the toast ends.
- AC-48: Given a task's edit sheet is open with text the user has typed, when the task expires (for example at local midnight), then the sheet switches in place to the Expired task details and the typed text is kept, not lost.
- AC-49: Given the edit sheet of a task switched in place to the Expired task details because the task expired, when the user looks for a way to change its deadline, then the deadline can be changed only by extending (+1 day, +1 week or a date from today onward).
- AC-50: Given an expired task was just deleted or marked done and its undo toast is still showing, when the user deletes the task's original bucket, then that task's undo toast ends and is not offered; the bucket deletion's own undo toast applies instead.
- AC-51: Given the device clock was set back so that an expired task's day count would be zero or negative, when the user views the task in the Expired bucket, then its label shows the date, for example "Due Mon 7 Jan", and the task stays in Expired.
- AC-52: Given the automatic move of tasks into Expired cannot be saved, when the user is told, then an alert with a retry option is shown, worded about saving rather than expiry, and the tasks are not lost.

## 5. Out of scope

- Notifications about expired tasks of any kind (push, app icon badge, reminders). Deferred; vision "Later" list. The in-app count badge on the bucket is in scope.
- Sprint planning (suggesting tasks whose deadlines fall within the next sprint): separate FSD (V1 feature 3). Expired tasks are not suggested there.
- Sprint check (what to do with unfinished tasks at the check day of a sprint): separate FSD (V1 feature 4). Expired tasks are not listed there.
- Sprints, onboarding, My Sprint and pulling tasks into a sprint: Sprints FSD.
- Creating, renaming and deleting user buckets, and creating and editing tasks in general: Buckets and Tasks FSD.
- Moving expired tasks to other buckets (deferred beyond V1).
- Bulk actions (extend all, delete all) and limits.
- A separate "Dismiss" or "Move to Someday" action (converting to none while extending covers it).
- A list of completed tasks, or un-doing a done task other than by the undo toast.
- Priority, recurring tasks, automatic rescheduling or auto-extension of deadlines, suggesting new dates.
- History or statistics of missed deadlines.
- Calendar integration, events, day-level nudges.
- Teams, sharing, sync across devices (V2).

## 6. Open questions for the product owner

Decided: see `docs/DECISIONS.md` (entries of 2026-12-28). This covers the Expired bucket sitting first in My Buckets, editable title and effort, extending from today, deleting an expired task without confirmation (undo toast: 6 seconds, or until the next action that changes data with VoiceOver or Switch Control; moving focus or changing screens does not end it), an edit sheet switching in place to the Expired task details when its task expires while open (typed text kept), done tasks outside a sprint, returning to the foreground counting as the app opening, dates being re-evaluated at local midnight while the app is open, the same-date ordering (Firm first, then oldest created first), undo toasts ending when their bucket is deleted, the date label when the clock is set back, and the retry alert about saving when a move into Expired fails.

Still open: None open.
