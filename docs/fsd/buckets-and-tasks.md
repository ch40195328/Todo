Status: Approved

# FSD: Buckets and Tasks

Sources: `docs/vision/VISION.md` (Approved), `docs/roadmap/V1.md` (Approved), `docs/DECISIONS.md` (entries of 2026-12-24 and 2026-12-28), `docs/PROPOSED_ANSWERS.md` (answers recorded on 2026-12-28 by delegation). V1 feature 1 of 5.

## 1. Purpose

Let the user capture every todo as a task and keep it in a bucket, so nothing is lost and the list stays organised. This is the "Capture" step of the vision idea. It includes creating, renaming and deleting buckets, creating and editing tasks, and creating tasks from within My Buckets.

Vision principles served:
- Principle 3, "Adding a task takes seconds. Sensible defaults, easy to change." (primary)
- Principle 4, "Respect deadlines." The deadline type is recorded here so later features can use it, and a task with a deadline inside the current sprint is offered a place in that sprint.
- Principle 1, "Suggest, don't command." Nothing here forces the user to fill in optional details, and the sprint offer is optional.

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
- US-9: As a user, I want to edit, complete and delete a task, and to undo a deletion, without being asked to confirm.
- US-10: As a user, I want to send a task from a bucket to my sprint with one action ("Add to sprint"), choosing the current or the next sprint.
- US-11: As a user, when I set or change a task's deadline to a date inside the current sprint, I want a one-tap, optional offer to add it to this sprint.

## 3. Behavior and edge cases

### 3.1 Buckets
- A bucket is a container for tasks of any kind. It is for organisation only and has no effect on scheduling.
- My Buckets lists the user-created buckets in creation order. Each shows its name and its open tasks. There is no manual reordering and no limit on the number of buckets. The system Expired bucket, when it is shown, sits first in the list (see the Expired bucket FSD).
- An "Inbox" bucket is created at first launch. It can be renamed and deleted like any other user-created bucket.
- Create: the user supplies a name. Leading and trailing spaces are ignored. An empty or whitespace-only name is not accepted. A name can be at most 40 characters.
- Duplicate names are not allowed, compared without regard to upper or lower case. "Expired" is a reserved name and cannot be used for a user-created bucket.
- Rename: the user can change the name of any user-created bucket at any time, under the same name rules. The tasks in it are unaffected. Renaming a bucket to a different letter case of its own current name (for example "work" to "Work") is allowed; it is not a duplicate of itself.
- Delete: allowed at any time, including with open tasks. Deleting a bucket deletes its open tasks, including tasks that are in the sprint and tasks that are in the Expired bucket (they show their original bucket there). It also removes the bucket's done tasks from the "Done" section of My Sprint. The confirmation states how many tasks will be deleted. After deleting, an undo toast is shown (see 3.2, "Undo toasts"). Undoing restores the bucket and its tasks, including their sprint membership and their entries in the "Done" section. Deleting a bucket also ends any undo toast still pending for one of its tasks (for example a task just deleted or marked done from that bucket): that undo is no longer offered, so a task can never be restored into a bucket that no longer exists.
- The system Expired bucket is covered by its own FSD. It cannot be created, renamed or deleted from this feature, and appears in My Buckets only when it holds tasks.
- A task in the active sprint shows a small "This sprint" badge, and a task in the "Next sprint" section shows a "Next sprint" badge, in its bucket in My Buckets. Carried tasks show the badge of the sprint they are in, like any other task.

### 3.2 Tasks
A task has:
- A title (required, at most 120 characters).
- An effort, a whole number from 1 to 10, where 1 point is about 1 hour. It is shown as hours: "2h"; 10 is shown as "10h+".
- A deadline type: Firm, Soft, or none (Someday). If Firm or Soft, the task also has a deadline date. A Firm task carries a "Firm" label wherever it is listed.
- A bucket.
- No priority in V1.

Defaults and fast capture:
- The only thing required to save a task is a title. Leading and trailing spaces in the title are ignored (the title is saved trimmed), and a title of only spaces counts as empty. Defaults: effort 1, deadline none (Someday), bucket = the bucket the user is in, or the last used bucket when created from My Sprint or from the My Buckets overview. The last used bucket is the bucket of the most recently created task.
- If the last used bucket no longer exists (it was deleted), the default bucket is the first remaining bucket in creation order. If no bucket remains, see 3.3.
- A task whose deadline type is none has no deadline date.
- Changing a task from Firm or Soft to none removes its date. Changing from none to Firm or Soft requires a date.
- Deadlines are date-only (no time of day), in the device's local time zone.
- A date in the past cannot be entered. Today is allowed.

Ordering: tasks in a bucket are ordered by deadline (soonest first, tasks with no deadline last), then by creation date. There is no manual reordering.

Offer to add to the current sprint:
- When a task that is in no sprint is saved with a Firm or Soft deadline that falls inside the current sprint, and that deadline date is newly set or changed by this save, the app offers "Add to this sprint?". A task created with such a deadline counts as newly set. The sprint includes its last day and today.
- The offer is one tap and optional. Ignoring or dismissing it leaves the task where it is, with no further consequence.
- Once the offer for a task and a given deadline date has been ignored, it is not repeated for that same task and date, even if the task is edited and saved again. If the deadline date is later changed, the offer can appear again.
- The offer is not shown for a task with no deadline, a deadline outside the current sprint, a task already in a sprint, or a save that does not set or change the deadline date.
- Accepting follows the same rules as "Add to this sprint" in the Sprints FSD.

Editing, moving and removing:
- The user can edit a task's title, effort, deadline type, deadline date and bucket at any time (for expired tasks, see the Expired bucket FSD).
- If a task expires (for example at midnight) while its edit sheet is open, the sheet switches in place to the Expired task details (see the Expired bucket FSD). Any text the user had typed is kept and is not lost.
- Moving a task to another bucket does not change its other attributes.
- The user can mark a task done. A done task leaves the bucket view.
  - If it was in the active sprint, it shows in the "Done" section of My Sprint until that sprint ends. Tapping the checkmark of a done task there un-does it while the sprint is active; tapping the row opens its details (see the Sprints FSD).
  - If it was in no sprint (including a task marked done from the Expired bucket), it is completed and simply leaves the view. The only way to bring it back is the undo toast shown right after marking it done. Tapping to un-do applies only to tasks in the sprint's "Done" section.
  - A task that is in the "Next sprint" section cannot be marked done until that sprint starts. This applies everywhere a task can be marked done, including its details and its row in My Buckets. When the sprint starts and the task becomes part of the active sprint, it can be marked done like any other.
- The user can delete a task. No confirmation is asked: the task is deleted at once and an undo toast is shown (see "Undo toasts" below); undoing restores the task in its bucket. Deleting a task also removes it from any sprint.
- "Add to sprint" is available on a task in My Buckets and offers two choices, "Add to this sprint" and "Add to next sprint" (see the Sprints FSD for what they do). No bulk actions exist in this feature.
- Behavior of edits to a task that is in a sprint is defined by the Sprints FSD. This feature only guarantees that the edits are saved.

Undo toasts:
- An undo toast is shown after deleting a task, deleting a bucket, and marking a task done while in no sprint. The same timing applies to every undo toast in the app, including those of other features.
- Normally the toast stays for 6 seconds.
- While VoiceOver or Switch Control is running, the toast stays until the user's next action instead of timing out. "The user's next action" means an action that changes data (for example adding, editing, deleting, completing or moving something, or using another undo). Moving VoiceOver focus, or changing screens, does not end the undo; the toast stays available.
- Tapping undo within that time restores the item; when the time passes without a tap, the action stays.
- Deleting a bucket ends the pending undo toasts of the tasks in it (see 3.1).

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
- Text the user has typed is also not lost when the task expires while its edit sheet is open (see 3.2, "Editing, moving and removing").

## 4. Acceptance criteria

- AC-1: Given the user is in My Buckets, when they create a bucket with a valid name, then the bucket appears in My Buckets after the existing user-created buckets (creation order) with that name and no tasks.
- AC-2: Given the user is creating a bucket, when the name is empty or only spaces, then the bucket is not created and the user is told a name is required.
- AC-3: Given an existing user-created bucket, when the user renames it to a valid name, then the new name is shown everywhere the bucket appears and its tasks are unchanged.
- AC-4: Given a bucket containing open tasks, some of them in the active sprint or in the Expired bucket, when the user chooses delete and confirms, then the bucket and all its open tasks are removed, including from the sprint and from Expired, and an undo toast is shown.
- AC-5: Given the user chooses delete on a bucket, when they cancel the confirmation, then the bucket and its tasks are unchanged.
- AC-6: Given the user is creating a task, when they enter only a title and save, then the task is saved with effort 1, deadline none (Someday) and the current or last used bucket.
- AC-7: Given the user is creating a task, when they save with an empty title or a title of only spaces, then the task is not created and the user is told a title is required.
- AC-8: Given the user is creating a task, when they set the effort, then only whole values from 1 to 10 can be chosen, shown as hours (for example "2h", and "10h+" for 10).
- AC-9: Given the user is creating or editing a task, when they set the deadline type to Firm or Soft, then they must provide a deadline date before saving.
- AC-10: Given the user is creating or editing a task, when they set the deadline type to none (Someday), then no deadline date is stored or shown.
- AC-11: Given an existing task with a Firm or Soft deadline, when the user changes the type to none and saves, then the deadline date is removed.
- AC-12: Given the user is viewing a bucket in My Buckets, when they start creating a task from there, then that bucket is preselected and can be changed before saving.
- AC-13: Given an existing task, when the user changes its bucket, then it appears in the new bucket, not the old one, and its title, effort and deadline are unchanged.
- AC-14: Given an existing task, when the user edits its title, effort, deadline type or deadline date and saves, then the changes are shown and remain after the app is closed and reopened.
- AC-15: Given an existing task, when the user deletes it, then it is removed from its bucket and from any sprint at once, with no confirmation question, and an undo toast is shown.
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
- AC-32: Given the user deletes a task and no assistive technology is running, when the undo toast appears, then it stays visible for 6 seconds; when the user taps undo within that time, then the task is restored, and when 6 seconds pass without a tap, then the deletion stays.
- AC-33: Given a deleted bucket whose tasks included tasks in the sprint, when the user taps undo within the undo window (see AC-32 and AC-43), then the bucket and its tasks are restored with their sprint membership as before the deletion.
- AC-34: Given a bucket with done tasks shown in the sprint's "Done" section, when the user deletes the bucket and confirms, then those done tasks are removed from the "Done" section; when the user undoes the deletion, then they reappear there.
- AC-35: Given an open task that is in no sprint, when the user marks it done, then it leaves the view, no "Done" entry is shown for it, and an undo toast is shown that restores it as an open task if tapped.
- AC-36: Given a task that was marked done while in no sprint and its undo toast has gone, when the user looks anywhere in the app, then the task is not listed and cannot be un-done by tapping.
- AC-37: Given a task is in the active sprint, when the user views it in My Buckets, then its badge reads "This sprint"; given a task is in the "Next sprint" section (carried or not), then its badge reads "Next sprint".
- AC-38: Given a task in a bucket in My Buckets that is in no sprint, when the user chooses "Add to sprint", then exactly two choices are offered, "Add to this sprint" and "Add to next sprint".
- AC-39: Given a task with no sprint, when the user saves it (new or edited) so that a Firm or Soft deadline on any day from today to the sprint's last day is newly set or changed, then an optional "Add to this sprint?" offer is shown; when the user accepts, then the task is in the current sprint, and when they ignore it, then the task stays in its bucket only.
- AC-40: Given the user saves a task with no deadline, with a deadline after the current sprint's last day, or that is already in a sprint, when saving completes, then no "Add to this sprint?" offer is shown.
- AC-41: Given the last used bucket has been deleted and other buckets remain, when the user creates a task from My Sprint or from the My Buckets overview, then the default bucket is the first remaining bucket in creation order.
- AC-42: Given a task is in the "Next sprint" section, when the user views it in My Buckets or opens its details, then no way to mark it done is offered; when that sprint starts and the task is in the active sprint, then it can be marked done.
- AC-43: Given VoiceOver or Switch Control is running, when an undo toast appears (after deleting a task or bucket, or marking a task done while in no sprint), then it stays until the user's next action that changes data instead of timing out after 6 seconds; when the user taps undo, then the item is restored.
- AC-44: Given the user ignored the "Add to this sprint?" offer for a task and its deadline, when they edit and save that task again without changing the deadline, then the offer is not shown again.
- AC-45: Given the user ignored the "Add to this sprint?" offer for a task, when they later change its deadline to another date inside the current sprint and save, then the offer is shown again.
- AC-46: Given a task in the sprint's "Done" section, when the user taps its checkmark, then it is un-done; when the user taps the row elsewhere, then its details open and its done state is unchanged.
- AC-47: Given VoiceOver or Switch Control is running and an undo toast is shown, when the user only moves VoiceOver focus or changes screens, then the toast stays and undo is still available; when the user then makes a change to data, then the toast ends.
- AC-48: Given the edit sheet of an open task is showing and the user has typed text, when the task expires (for example its deadline passes at midnight), then the sheet switches in place to the Expired task details and the typed text is kept, not lost.
- AC-49: Given the user is creating or editing a task, when the title has leading or trailing spaces and the user saves, then the task is saved with the title trimmed of those spaces.
- AC-50: Given an existing bucket named "work", when the user renames it to "Work" (a different letter case of its own name), then the rename is accepted and the bucket shows "Work"; renaming another bucket to "work" is still refused as a duplicate (AC-21).
- AC-51: Given the user deletes a task, or marks a task done while in no sprint, and its undo toast is still showing, when the user deletes the bucket the task belonged to, then that task's undo toast ends and the task is not restored by it; the bucket deletion's own undo toast applies instead.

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
- A list of completed tasks, or restoring a task done outside a sprint other than by the undo toast.
- Sprints, pulling tasks into a sprint, sprint planning, sprint check (separate FSDs).
- The Expired bucket's behavior, including extending deadlines (separate FSD).
- Task creation from within My Sprint (belongs to the Sprints FSD).
- Calendar integration, events, learning from habits.

## 6. Open questions for the product owner

Decided: see `docs/DECISIONS.md` (entries of 2026-12-28), including task deletion without confirmation and the undo toast (6 seconds, or until the next action that changes data with VoiceOver or Switch Control), an edit sheet switching in place to the Expired task details when its task expires while open (typed text kept), done tasks outside a sprint, no Done on Next sprint tasks, the sprint badge, the two pull-in choices, the optional "Add to this sprint?" offer (only when a deadline date is newly set or changed, not repeated once ignored), the default bucket after deletion, the last used bucket, trimmed titles, case-only bucket rename, undo toasts ending when their bucket is deleted, and the Expired bucket's position first in My Buckets.

Still open: none.
