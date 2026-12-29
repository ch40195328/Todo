Status: Approved

# FSD: Sprint Check

Sources: `docs/vision/VISION.md` (Approved), `docs/roadmap/V1.md` (Approved), `docs/DECISIONS.md` (entries of 2026-12-24 and 2026-12-28), `docs/PROPOSED_ANSWERS.md` (answers recorded on 2026-12-28 by delegation), `docs/fsd/buckets-and-tasks.md`, `docs/fsd/sprints.md` and `docs/fsd/sprint-planning.md` (Draft, for terms). V1 feature 4 of 5.

## 1. Purpose

Near the end of a sprint, bring up what is still unfinished and let the user decide, task by task, what happens to it. At the check day the app offers, for each unfinished task in the sprint, exactly three choices: done, carry into the next sprint, or send back to its bucket. This is part of the "Stay on track" step of the vision idea ("Near the end, it surfaces what is unfinished") and answers the vision's promise that nothing ends without the user noticing. If the user makes no decision, nothing is lost: undecided unfinished tasks are carried into the next sprint, marked "carried".

Vision principles served:
- Principle 4, "Respect deadlines. Nothing with a deadline ends without being brought up." (primary)
- Principle 5, "The user picks what goes into a sprint. The app helps; it never decides." Each outcome offered is the user's choice; the three choices are shown equally, none emphasised. The one automatic outcome, carrying at sprint end, loses nothing and can be reversed with "Send back to bucket".
- Principle 1, "Suggest, don't command. Every prompt is optional." The check can be dismissed.
- Principle 2, "Fewer, better prompts." The check is one in-app card per sprint, and only when something is unfinished.

Terminology: "task" is the official term. "Bucket", "effort", "deadline type" (Firm, Soft, none/Someday), "deadline date", "sprint", "Next sprint" and "My Sprint" are used as in the Buckets and Tasks and Sprints FSDs. "Unfinished task" means a task that is in the active sprint and not done.

## 2. User stories

- US-1: As a busy professional, I want to be shown what is still unfinished shortly before my sprint ends, so that nothing slips away unnoticed.
- US-2: As a user, I want to mark an unfinished task as done from the check, so that I can close tasks I completed but forgot to mark.
- US-3: As a user, I want to carry a task into the next sprint, so that I keep committing to it without re-adding it.
- US-4: As a user, I want to send a task back to its bucket, so that it stops counting as "now" but is not lost.
- US-5: As a user, I want to decide for each task separately, so that the app never decides for me.
- US-6: As a user, I want to dismiss the check and deal with the tasks later, and find it again at the top of My Sprint, so that the app never blocks me.
- US-7: As a user, I want to see for each task what it is (title, effort, deadline, bucket), so that I can decide quickly.
- US-8: As a user, I want nothing to be lost if I ignore the check, so that I can trust the app.

## 3. Behavior and edge cases

### 3.1 When the check happens
- The check is offered on day min(ceil(0.9 x sprint length in days), sprint length in days - 1) of the sprint, from the start of that day (local midnight). That gives day 6 of a 7-day sprint, day 13 of a 14-day sprint, day 19 of a 21-day sprint and day 26 of a 28-day sprint. The check day is therefore always before the last day. It remains reachable until the sprint ends.
- The check is for the active sprint only. There is one check per sprint.
- The prompt is the "Wrap up this sprint" card at the top of My Sprint. It opens the check first, then planning for the next sprint, as one flow (see the Sprint planning FSD). No notification is sent and no device permission is needed.
- The card appears on the check day when the check or planning has something to show. If something is unfinished, the card reads "Wrap up this sprint". If nothing is unfinished and only planning has suggestions, the card reads "Plan next sprint" and opens planning directly.
- The check itself is not offered when nothing is unfinished (every task is done, or the sprint has no tasks). Then nothing about the check is shown, and if planning has nothing to show either, no card appears.
- Card lifecycle after the check day began:
  - If something to show arrives after the check day began and no card exists yet for that sprint (for example a task added to the sprint that is unfinished, or a deadline edited into the next sprint), the card appears at that moment in its full state.
  - If everything has been decided and every suggestion handled, the card stays until the sprint ends in its compact state, and opening it shows "Nothing left to decide."
- There is no early start: the check is not offered before its day.
- The sprint length can be changed during a sprint (Sprints FSD), but the change applies from the next sprint. The check day of the active sprint is based on its own original length.
- Dismissing the card or the check is remembered, and the card is not pushed at the user again. The card stays reachable at the top of My Sprint until the sprint ends, and the user can reopen the check from it. After the sprint ends, the check is no longer offered; see 3.4.
- Tasks pulled into or created in the sprint after the check began appear in the check if the sprint is still active and they are unfinished. If a card already exists for the sprint, no new prompt is shown for them; if none exists yet, the card appears as described above.

### 3.2 What the check shows
- A list of the unfinished tasks in the active sprint. Each entry shows the task's title, effort in hours, deadline type, deadline date (if any), and bucket name, as in My Sprint. Firm tasks carry a "Firm" label.
- Done tasks are not listed as needing a decision. The check shows no summary of totals beyond the effort line already in My Sprint, and no warning about effort.
- Order: by deadline (soonest first, none last). Tasks with the same date and type are ordered Firm first, then oldest created first. Tasks with the same date: Firm before Soft; within the same type, oldest created first.
- The check does not show or change any task outside the sprint. A task whose deadline passed while it was in the sprint has already moved to the Expired bucket and is not listed.

### 3.3 The three choices
For each unfinished task the user can choose exactly one of the following. The three are shown equally, with none emphasised or preselected. A choice applies immediately. The check does not edit tasks (no change to effort, deadline or title).

**Done**
- The task is marked done. The effect is the same as marking it done anywhere else: it moves to the "Done" section of My Sprint and stays there until the sprint ends. Tapping its checkmark there un-does it while the sprint is active; tapping the row opens its details.

**Carry into next sprint**
- The task is placed in the next sprint, in the "Next sprint" section of My Sprint, marked "carried". It keeps its bucket, effort, deadline type and deadline date. It shows a "Next sprint" badge in My Buckets.
- A carried task shows "carried" and how many times it has been carried. There is no limit and no message about repeated carries.
- A carried task keeps its carried count when it moves into the current sprint from a Next sprint section that has passed (including when the sprint passed unseen). The count is changed only by a new carry (it grows by one), by "Send back to bucket" (it resets to zero), or by expiry (it resets to zero, see 3.5).
- A task in the "Next sprint" section cannot be marked done until that sprint starts (Buckets and Tasks FSD).
- Carried tasks are already included in the next sprint when planning is shown. They are not suggested again.
- The user can change their mind by choosing "Send back to bucket" on the task in the "Next sprint" section.

**Send back to bucket**
- The task is taken out of the sprint. It stays in its bucket, and its title, effort, deadline type and deadline date are unchanged. It is not deleted and not marked done.
- If the task was carried before, its carried count is reset to zero. A fresh commitment starts a fresh count.
- This is the same action, with the same name, as taking a task out of a sprint at any other time (Sprints FSD).
- A task sent back with a deadline is still subject to its deadline. If the deadline passes while it is undone, it moves to the Expired bucket (Expired bucket FSD).
- The user can later pull it into a sprint again.

General:
- Choices are per task. There are no shortcuts such as "carry all" or "send all back".
- A choice can be changed by taking the opposite action (for example un-do a done task, or send a carried task back). There is no undo toast for these choices.
- The app never applies a choice on its own while the sprint is active.
- Marking a task done from My Sprint during the check period has the same effect as choosing done in the check.

### 3.4 Dismissing, ignoring, and sprint end
- The user can dismiss the check at any time, with no consequence for tasks already decided and none for tasks still undecided while the sprint is active. No error or warning is shown.
- Decisions already made stay applied when the check is dismissed.
- When the sprint ends, unfinished tasks with no decision are carried into the next sprint, marked "carried". Nothing is lost or deleted, nothing is silently dropped, and the user can send any of them back. The app does not mark any of them done.
- If the user does not open the app until after one or more sprints ended, the check is not offered for sprints that passed. The current sprint is the one containing today, and undecided unfinished tasks are carried into it once and marked "carried". Tasks that were in the "Next sprint" section of a passed sprint move into the current sprint without a new carry, and keep their carried count (Sprints FSD).

### 3.5 Interaction with deadlines
- The check does not change a task's deadline. Carrying or sending back never edits the deadline date or type.
- A task in the sprint whose deadline falls after the sprint ends can be carried, sent back or marked done like any other.
- A task whose deadline passes undone before the check or before the sprint ends moves to the Expired bucket and leaves the sprint. It is not listed in the check and is not carried. Its carried count is reset to zero when it expires.
- Firm tasks are labelled and listed first on the same date. Tasks due just after the sprint ends are not highlighted.

### 3.6 Edits during the check
- If the user edits a task (title, effort, deadline, bucket) while the check is open, the check reflects the current data.
- If a task is deleted (no confirmation, with an undo toast: 6 seconds, or until the user's next action that changes data while VoiceOver or Switch Control is running; moving VoiceOver focus or changing screens does not end the undo), or its bucket is deleted, while the check is open, it disappears from the list; if the deletion is undone, it returns.
- If a task is marked done elsewhere while the check is open, it disappears from the list.
- If a choice cannot be saved, the user is told, the choices already made are kept, and the user can retry.

### 3.7 Empty states
- No unfinished tasks in the sprint: no check is offered. If the user reaches the check anyway (for example by reopening), it shows that nothing needs a decision ("Nothing left to decide.").
- All unfinished tasks have been decided: the check shows that it is complete ("Nothing left to decide.") and lets the user leave. No summary of outcomes is shown.

### 3.8 Offline and permissions
- V1 stores data on one device. The check, and every choice in it, works with no network connection and requires no account.
- V1 has no notifications and asks for no device permissions. Nothing here can be blocked by a denied permission.
- Data is not synced across devices in V1 (iCloud sync is deferred to V2).
- The choices the user has made, and the dismissal state, are still present after the app is closed and reopened.

### 3.9 Time edge cases
- Everything is evaluated against today's date when the app opens. "When the app opens" includes returning to the app from the background. While the app stays open, the day change at local midnight is evaluated too: the check day, the card and the sprint end take effect at midnight and open screens update. Time zone, daylight saving and manual clock changes do not move sprint dates, and never return a task from the Expired bucket.
- The minimum sprint length is 1 week. For a 1-week sprint the check day is day 6 of 7, the day before the last day.

## 4. Acceptance criteria

- AC-1: Given a sprint is active and has at least one unfinished task, when the check day (day min(ceil(0.9 x length in days), length - 1)) begins, then the "Wrap up this sprint" card is shown at the top of My Sprint and opens the check.
- AC-2: Given the active sprint has not yet reached its check day, when the user uses the app, then no sprint check is offered and there is no way to start it early.
- AC-3: Given the sprint check is shown, when the user views it, then it lists exactly the unfinished tasks of the active sprint and no done tasks and no tasks outside the sprint.
- AC-4: Given an unfinished task is listed in the check, when the user views it, then it shows its title, effort in hours, deadline type, deadline date (if any) and bucket name, with a "Firm" label for Firm tasks.
- AC-5: Given an unfinished task in the check, when the user chooses done, then the task is marked done, shows in the "Done" section of My Sprint, and is no longer listed as needing a decision.
- AC-6: Given an unfinished task in the check, when the user chooses carry, then the task is placed in the next sprint (shown in the "Next sprint" section), is marked "carried", is no longer in the active sprint, and its bucket, effort, deadline type and deadline date are unchanged.
- AC-7: Given a task was carried, when the next sprint becomes active, then the task is in that sprint's My Sprint, still marked "carried".
- AC-8: Given a task was carried, when the user views it in its bucket, then it is still in the same bucket and shows a "Next sprint" badge.
- AC-9: Given an unfinished task in the check, when the user chooses send back to bucket, then the task is no longer in the sprint, it is not marked done, and it remains in its bucket with its attributes unchanged.
- AC-10: Given a task in the check, when the user makes any choice, then the app does not change any other task.
- AC-11: Given the check is shown, when the user has not made a choice for a task, then that task is not marked done, carried or sent back by the app while the sprint is active.
- AC-12: Given the check is shown with several unfinished tasks, when the user makes a choice for one of them, then the choices for the others can be made independently, and each can be a different choice.
- AC-13: Given the user has made choices for some tasks, when they dismiss the check, then the choices already made remain applied and no error or warning is shown.
- AC-14: Given the user dismissed the check without deciding all tasks, when they continue to use the app, then the undecided tasks are still unfinished tasks in the sprint, the user is not prompted again for this sprint, and the card stays reachable at the top of My Sprint, from where the user can reopen the check until the sprint ends.
- AC-15: Given every task in the active sprint is done or the sprint has no tasks, when the check day begins, then the check is not offered, and no "Wrap up this sprint" card is shown (a "Plan next sprint" card appears only if planning has suggestions).
- AC-16: Given the user marks an unfinished task done from My Sprint after the check day has begun, when they open the check, then that task is not listed.
- AC-17: Given a task is deleted while the check is open, when the list is shown, then the task is no longer in it.
- AC-18: Given a task's title, effort, deadline or bucket is edited while the check is open, when the list is shown, then the current values are shown.
- AC-19: Given the user chooses carry or send back, when the choice is made, then the task's deadline type and deadline date are unchanged.
- AC-20: Given the user has no network connection, when they open the check and make any of the three choices, then each works exactly as when online.
- AC-21: Given V1 asks for no device permission, when the sprint reaches its check day, then the check is reachable from the card and works inside the app, and no notification is sent.
- AC-22: Given the user made choices in the check, when the app is closed and reopened, then those choices are still applied.
- AC-23: Given a choice cannot be saved, when the user is told of the failure, then the choices already made are kept and the user can retry.
- AC-24: Given all unfinished tasks have been decided, when the user views the check, then it shows that it is complete ("Nothing left to decide."), shows no summary of outcomes, and lets the user leave.
- AC-25: Given the sprint length was changed during the active sprint, when the check day of that sprint is determined, then it is based on the active sprint's original length.
- AC-26: Given the check day has begun, when the user has not opened the check, then the sprint continues normally and no task is changed until the sprint ends or the user acts.
- AC-27: Given unfinished tasks for which no choice was made, when the sprint ends, then they are carried into the next sprint, marked "carried", nothing is deleted, and none is marked done.
- AC-28: Given the check is shown, when the user views the three choices for a task, then done, carry and send back are shown equally, with none preselected or emphasised.
- AC-29: Given a task that has been carried before, when it is carried again, then it shows "carried" with a count that includes this carry, and no message or limit applies.
- AC-30: Given a task was carried into the next sprint, when the user chooses "Send back to bucket" on it, then it leaves the next sprint and remains in its bucket unchanged.
- AC-31: Given a task in the sprint whose deadline passed before the check day, when the check is shown, then it is not listed, because it is in the Expired bucket.
- AC-32: Given unfinished tasks in the check, when the user views the list, then they are ordered by deadline (soonest first, none last); tasks with the same date and type are ordered Firm first, then oldest created first (Firm before Soft on the same date; within the same type, oldest created first).
- AC-33: Given the check was opened and a new unfinished task is then added to the active sprint, when the check is viewed again, then the new task is listed and, because the card already exists, no new prompt is shown.
- AC-34: Given a done task from the check, when the user taps its checkmark in the "Done" section while the sprint is active, then it is un-done and is an unfinished task of the sprint again; when the user taps the row elsewhere, then its details open and it stays done.
- AC-35: Given the app was not opened until after the sprint ended, when the user opens it, then the check is not offered for the ended sprint, and its undecided unfinished tasks are carried once into the current sprint, marked "carried"; tasks that were in the "Next sprint" section of a passed sprint are in the current sprint with no new carry.
- AC-36: Given the user makes a choice in the check, when it is applied, then no undo toast is shown and no other task is changed.
- AC-37: Given the check is shown, when the user looks for a way to edit a task's effort, deadline or title, then the check offers none; editing is done elsewhere.
- AC-38: Given a 7-day sprint, a 14-day sprint, a 21-day sprint and a 28-day sprint, when the check day is determined for each, then it is day 6, day 13, day 19 and day 26 respectively, and for every sprint length it is before the last day.
- AC-39: Given the check day has begun, when only planning has suggestions and every task in the sprint is done, then the card reads "Plan next sprint" and opens planning; when something is unfinished, then the card reads "Wrap up this sprint".
- AC-40: Given a task was carried two times, when the user chooses "Send back to bucket" on it and later adds it to a sprint again, then it shows no "carried" mark and its count starts at zero.
- AC-41: Given the user dismissed the card, when they open My Sprint again before the sprint ends, then the card is still at the top and reopens the check; when the sprint has ended, then the card is gone for that sprint.
- AC-42: Given a task is deleted while the check is open and no assistive technology is running, when the user taps undo within 6 seconds, then the task is restored and is listed in the check again if it is unfinished and in the sprint.
- AC-43: Given the check day has begun and no card exists for the sprint, when something to show arrives (for example an unfinished task is added to the sprint, or a deadline is edited into the next sprint so planning has a suggestion), then the card appears at the top of My Sprint in its full state.
- AC-44: Given the card exists and everything has been decided and every suggestion handled, when the user views My Sprint, then the card remains in its compact state until the sprint ends, and opening it shows "Nothing left to decide."
- AC-45: Given VoiceOver or Switch Control is running, when a task is deleted while the check is open, then its undo toast stays until the user's next action that changes data, and tapping undo restores the task.
- AC-46: Given the app is in the background across the check day, or stays open past local midnight on the check day, when the user returns to it or the day changes, then the card appears (if something to show exists) without the user having to restart the app.
- AC-47: Given a task was carried and is in the "Next sprint" section, when the user looks for a way to mark it done, then none is offered until that sprint starts.
- AC-48: Given VoiceOver or Switch Control is running and the undo toast of a task deleted in the check is shown, when the user only moves VoiceOver focus or changes screens (for example leaving the check), then the toast stays and undo is still available; when the user then makes a change to data, then the toast ends.
- AC-49: Given a task carried once (count 1) is in the "Next sprint" section and that sprint passes unseen, when the user opens the app in a later sprint, then the task is in the current sprint, no new carry is added, and its carried count is still 1.
- AC-50: Given a carried task with a count of 2 in a sprint, when its deadline passes and it moves to the Expired bucket, then its carried count is reset to zero; when it later returns to a sprint, then it shows no "carried" mark.

## 5. Out of scope

- Sprint planning (suggesting tasks whose deadlines fall within the next sprint, accepting and skipping): separate FSD (V1 feature 3), although it follows the check in the same flow.
- The Expired bucket, what happens to tasks whose deadline passes, and extending or deleting them: separate FSD (V1 feature 5).
- Onboarding, sprint length, back-to-back sprints, the My Sprint view and the normal ways of pulling tasks in or taking them out: Sprints FSD.
- Creating, renaming, deleting buckets and creating or editing tasks: Buckets and Tasks FSD.
- Push notifications or any other out-of-app reminder (deferred to V2).
- Sprint history, reports, velocity, statistics, a retrospective or any summary of outcomes.
- Bulk actions ("carry all", "send all back") and effort warnings.
- Splitting a task, partial completion, changing effort, deadline or title as part of the check.
- Starting the check before its day.
- Day-level nudges, events, calendar integration, learning from habits.
- Priority, recurring tasks, automatic scheduling.
- Teams, sharing, sync across devices.

## 6. Open questions for the product owner

Decided: see `docs/DECISIONS.md` (entries of 2026-12-28). This covers the corrected check day min(ceil(0.9 x length in days), length - 1), the "Wrap up this sprint" / "Plan next sprint" card that stays reachable after dismissal, the card lifecycle after the check day began, the carried count reset (on "Send back to bucket" and on expiry) and kept after a passed Next sprint section, the same-date ordering (Firm first, then oldest created first), the sprint badge, task deletion without confirmation, the undo timing with assistive technology (until the next action that changes data; moving focus or changing screens does not end it), the checkmark that un-does a done task, Next sprint tasks of passed sprints, and the three equal outcomes.

Still open: None open.
