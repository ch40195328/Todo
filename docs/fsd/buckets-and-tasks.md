Status: Draft

# FSD: Buckets and Tasks

Sources: `docs/vision/VISION.md` (Approved), `docs/roadmap/V1.md` (Approved), `docs/DECISIONS.md` (entries of 2026-12-24 and 2026-12-28), `docs/PROPOSED_ANSWERS.md` (answers recorded on 2026-12-28 by delegation). V1 feature 1 of 5.

## 1. Purpose

Let the user capture every todo as a task and keep it in a bucket, so nothing is lost and the list stays organised. This is the "Capture" step of the vision idea. It includes creating, renaming and deleting buckets, creating and editing tasks, and creating tasks from within My Buckets.

Vision principles served:
- Principle 3, "Adding a task takes seconds. Sensible defaults, easy to change." (primary)
- Principle 4, "Respect deadlines." The deadline type is recorded here so later features can use it.
- Principle 1, "Suggest, don't command." Nothing here forces the user to fill in optional details.

Terminology: "task" is the official term (a "ticket" means the same thing). Buckets are logical separations only; tasks are the main unit. Only tasks expire, never buckets.

## 2. User stories

- US-1: As a busy professional, I want to create a bucket, so that I can group my tasks my own way.
- US-2: As a user, I want to rename a bucket, so that its name keeps matching its purpose.
- US-3: As a user, I want to delete a bucket at any time, even with open tasks in it, and to undo it if I slip.
- US-4: As a user, I want to add a task in a few seconds, so that capturing never feels like a chore.
- US-5: As a user, I want to give a task an effort, shown in hours, so that I can see how big it is.
- US-6: As a user, I want to set a task's deadline type (Firm, Soft or none/Someday) and, where it applies, a date.
- US-7: As a user, I want to choose which bucket a task belongs to and move it to another later.
- US-8: As a user, I want to add a task directly from My Buckets.
- US-9: As a user, I want to edit, complete and delete a task, and to undo a deletion.
- US-10: As a user, I want to send a task from a bucket to my sprint with one action ("Add to sprint").

## 3. Behavior and edge cases

### 3.1 Buckets
- A bucket is a container for tasks of any kind. It is for organisation only and has no effect on scheduling.
- My Buckets lists all buckets in creation order. Each shows its name and its open tasks. There is no manual reordering and no limit on the number of buckets.
- An "Inbox" bucket is created at first launch. It can be renamed and deleted like any other user-created bucket.
- Create: the user supplies a name. Leading and trailing spaces are ignored. An empty or whitespace-only name is not accepted. A name can be at most 40 characters.
- Duplicate names are not allowed, compared without regard to upper or lower case. "Expired" is a reserved name and cannot be used for a user-created bucket.
- Rename: the user can change the name of any user-created bucket at any time, under the same name rules. The tasks in it are unaffected.
- Delete: allowed at any time, including with open tasks. Deleting a bucket deletes its open tasks, including tasks that are in the sprint and tasks that are in the Expired bucket (they show their original bucket there). The confirmation states how many tasks will be deleted. After deleting, an undo toast is shown.
- The system Expired bucket is covered by its own FSD. It cannot be created, renamed or deleted from this feature, and appears in My Buckets only when it holds tasks.
- A task in the active sprint, or in the "Next sprint" section, shows a small sprint badge in its bucket in My Buckets.

### 3.2 Tasks
A task has:
- A title (required, at most 120 characters).
- An effort, a whole number from 1 to 10, where 1 point is about 1 hour. It is shown as hours: "2h"; 10 is shown as "10h+".
- A deadline type: Firm, Soft, or none (Someday). If Firm or Soft, the task also has a deadline date. A Firm task carries a "Firm" label wherever it is listed.
- A bucket.
- No priority in V1.

Defaults and fast capture:
- The only thing required to save a task is a title. Defaults: effort 1, deadline none (Someday), bucket = the bucket the user is in, or the last used bucket when created from My Sprint or from the My Buckets overview.
- A task whose deadline type is none has no deadline date.
- Changing a task from Firm or Soft to none removes its date. Changing from none to Firm or Soft requires a date.
- Deadlines are date-only (no time of day), in the device's local time zone.
- A date in the past cannot be entered. Today is allowed.

Ordering: tasks in a bucket are ordered by deadline (soonest first, tasks with no deadline last), then by creation date. There is no manual reordering.

Editing, moving and removing:
- The user can edit a task's title, effort, deadline type, deadline date and bucket at any time (for expired tasks, see the Expired bucket FSD).
- Moving a task to another bucket does not change its other attributes.
- The user can mark a task done. A done task leaves the bucket view. If it was in a sprint, it shows in the "Done" section of My Sprint until that sprint ends, and tapping it there un-does it while the sprint is active (see the Sprints FSD).
- The user can delete a task. A short undo toast follows; undoing restores the task. Deleting a task also removes it from any sprint.
- "Add to sprint" is available on a task in My Buckets (see the Sprints FSD for what it does). No bulk actions exist in this feature.
- Behavior of edits to a task that is in a sprint is defined by the Sprints FSD. This feature only guarantees that the edits are saved.

### 3.3 Empty states and no-bucket case
- First launch: the "Inbox" bucket exists, so My Buckets shows it, empty, with an invitation to add a task.
- A bucket with no tasks shows an empty state inviting the user to add a task.
- If the user has deleted every bucket, My Buckets shows an empty state explaining what a bucket is and offering to create one. Adding a task when no bucket exists asks the user to create a bucket inline first. A task cannot exist without a bucket.

### 3.4 Offline and permissions
- V1 stores data on one device. Everything in this feature works with no network connection and requires no account.
- This feature requires no device permissions. Nothing here can be blocked by a denied permission.
- Data is not synced across devices in V1 (iCloud sync is deferred to V2).

### 3.5 Errors
- If a task or bucket cannot be saved, the user is told, and the text they typed is not lost.

## 4. Acceptance criteria

- AC-1: Given the user is in My Buckets, when they create a bucket with a valid name, then the bucket appears in My Buckets after the existing buckets (creation order) with that name and no tasks.
- AC-2: Given the user is creating a bucket, when the name is empty or only spaces, then the bucket is not created and the user is told a name is required.
- AC-3: Given an existing user-created bucket, when the user renames it to a valid name, then the new name is shown everywhere the bucket appears and its tasks are unchanged.
- AC-4: Given a bucket containing open tasks, some of them in the active sprint or in the Expired bucket, when the user chooses delete and confirms, then the bucket and all its open tasks are removed, including from the sprint and from Expired, and an undo toast is shown.
- AC-5: Given the user chooses delete on a bucket, when they cancel the confirmation, then the bucket and its tasks are unchanged.
- AC-6: Given the user is creating a task, when they enter only a title and save, then the task is saved with effort 1, deadline none (Someday) and the current or last used bucket.
- AC-7: Given the user is creating a task, when they save with an empty title, then the task is not created and the user is told a title is required.
- AC-8: Given the user is creating a task, when they set the effort, then only whole values from 1 to 10 can be chosen, shown as hours (for example "2h", and "10h+" for 10).
- AC-9: Given the user is creating or editing a task, when they set the deadline type to Firm or Soft, then they must provide a deadline date before saving.
- AC-10: Given the user is creating or editing a task, when they set the deadline type to none (Someday), then no deadline date is stored or shown.
- AC-11: Given an existing task with a Firm or Soft deadline, when the user changes the type to none and saves, then the deadline date is removed.
- AC-12: Given the user is viewing a bucket in My Buckets, when they start creating a task from there, then that bucket is preselected and can be changed before saving.
- AC-13: Given an existing task, when the user changes its bucket, then it appears in the new bucket, not the old one, and its title, effort and deadline are unchanged.
- AC-14: Given an existing task, when the user edits its title, effort, deadline type or deadline date and saves, then the changes are shown and remain after the app is closed and reopened.
- AC-15: Given an existing task, when the user deletes it, then it is removed from its bucket and from any sprint, and an undo toast is shown.
- AC-16: Given the user has no network connection, when they create, rename or delete a bucket or create, edit or delete a task, then the action succeeds exactly as when online.
- AC-17: Given the user has just installed and opened the app for the first time, when they open My Buckets, then an "Inbox" bucket is shown, with an empty state inviting a first task.
- AC-18: Given a bucket with no tasks, when the user opens it, then an empty state offering to add a task is shown.
- AC-19: Given buckets and tasks have been created, when the app is closed and reopened, then all buckets and tasks are still present.
- AC-20: Given a save fails, when the user is told of the failure, then the text they entered is still available to retry.
- AC-21: Given an existing bucket named "Work", when the user creates or renames another bucket to "work" or " WORK ", then it is not accepted and the user is told the name is already used.
- AC-22: Given the user is creating or renaming a bucket, when the name is "Expired" in any letter case, then it is not accepted and the user is told the name is reserved.
- AC-23: Given the user enters a bucket name longer than 40 characters or a task title longer than 120 characters, when they try to save, then it is not accepted and the user is told the limit.
- AC-24: Given a deadline date is being entered, when the user picks a date before today, then it cannot be entered; when they pick today, then it is accepted.
- AC-25: Given a bucket has several tasks, when the user views it, then they are ordered by deadline (soonest first, no deadline last), then by creation date.
- AC-26: Given a Firm task is listed anywhere, when the user views it, then it carries a "Firm" label.
- AC-27: Given the user just deleted a task or bucket, when they use the undo toast, then the task, or the bucket with its deleted tasks, is restored.
- AC-28: Given an open task in a bucket, when the user marks it done, then it no longer appears in its bucket in My Buckets.
- AC-29: Given a task is in the active sprint, when the user views its bucket, then the task shows a sprint badge.
- AC-30: Given the user has deleted every bucket, when they add a task, then they are asked to create a bucket first, inline, and the task is saved in it.
- AC-31: Given the user has deleted the Inbox bucket, when they restart the app, then the Inbox bucket is not created again.

## 5. Out of scope

- Priority.
- Recurring tasks.
- Sub-tasks, notes, attachments, tags (not in V1 scope; none are defined).
- Sharing, teams, shared buckets.
- Sync across devices (V2).
- Notifications of any kind.
- Manual reordering of buckets or tasks.
- Bulk actions (moving, completing or deleting several tasks at once).
- Moving tasks between buckets in bulk, or transferring tasks of a deleted bucket to others (deferred beyond V1).
- Sprints, pulling tasks into a sprint, sprint planning, sprint check (separate FSDs).
- The Expired bucket's behavior, including extending deadlines (separate FSD).
- Task creation from within My Sprint (belongs to the Sprints FSD).
- Calendar integration, events, learning from habits.

## 6. Open questions for the product owner

Decided (see `docs/DECISIONS.md`, 2026-12-28, and `docs/PROPOSED_ANSWERS.md`):
- Firm vs Soft: both expire; Firm carries a "Firm" label ("Firm and Soft tasks both expire").
- Deleting a bucket: deletes open tasks, count in the confirmation, undo toast ("Deleting a bucket deletes its open tasks...").
- Expired bucket cannot be renamed or deleted and is shown only when it holds tasks ("Only tasks expire, not buckets...").
- Duplicate names, "Expired" reserved, Inbox, defaults, past dates ("New task defaults...").
- Date-only deadlines in local time ("Dates and time...").
- Undo toast, no bulk actions ("Undo toast for deleting...").
- Effort shown as hours ("Effort is shown as hours...").
- Ordering and limits ("No manual reordering...").
- Done tasks leave the bucket view ("Done tasks leave the bucket view...").
- Add to sprint from My Buckets ("Tasks can be pulled into a sprint from My Buckets...").
- V1 cut line: push notifications deferred ("V1 prompts are in-app only...").

Still open (not covered by the decisions):
1. Deleting a single task: the decisions give an undo toast but do not say whether a confirmation question also comes first. The earlier draft had a confirmation. Which applies, for a task and for a bucket (the bucket keeps its confirmation with the count)?
2. How long does the undo toast stay visible? When a deleted bucket is restored by undo, are its tasks' sprint memberships restored too?
3. A task marked done while it is not in any sprint leaves the bucket view and has no "Done" section to appear in, so the user can no longer see it or un-do it. Is that intended?
4. When a bucket is deleted, what happens to done tasks from that bucket that are still shown in the sprint's "Done" section? The decision covers open tasks only.
5. Is the sprint badge also shown for tasks in the "Next sprint" section (not only the active sprint and carried tasks)?
