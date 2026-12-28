# App flow walkthrough: first-time user review

Status: Draft

Subject: `docs/design/ux/APP-FLOW.md` (Draft). Persona: a busy professional who already knows sprints (`docs/vision/VISION.md`) but has never seen this app. Each scenario was walked using only what APP-FLOW specifies. FSDs and DECISIONS were read for reference only. Section numbers (for example S-02, 4.3, O-1) are APP-FLOW sections. Scenario numbers: (1) install and onboarding, (2) first task, empty app, (3) first sprint with and without tasks, (4) pulling tasks into this and next sprint, (5) wrap-up card at the check day, then planning, (6) sprint ends with undecided tasks, (7) away several sprints, (8) task expiring, extended or deleted, (9) deleting a bucket with tasks, (10) app open past midnight.

No new features are proposed. Where a fix needs a product decision, the finding says what is unspecified and leaves the choice to the product owner.

## Blocking

**B-1 (scenario 10; S-02 Global states, 4.5, S-10, S-11) The app left open across midnight is unspecified. The only rule is "evaluated when the app opens", and P-7 is just a proposal.**
On iOS a busy professional rarely cold-launches the app. It is resumed from the background for days. As written, the user sees these things after midnight:
- A stale header ("Day 5 of 14" when it is day 6).
- A task whose deadline was yesterday still in This sprint.
- No wrap-up card on the check day.
- Expired labels still reading "Due yesterday".
- A sprint that should have rolled over but has not.
The flow does not say whether "opens" includes returning to the foreground, nor what happens to sheets that are already open at midnight. The cases that need an answer:
- Wrap-up flow open: "Carry to next sprint" would now apply to a different sprint.
- Extend sheet: "+1 day" shows a date computed before midnight, and "from today" is ambiguous.
- Task editor: the date picker limit "today or later" is stale.
- Undo toast: Undo could restore a task whose deadline has now passed.
- Onboarding at 11:55 pm: the footer says "Your first sprint starts today. Last day: ..." and the sprint may start on a different day than the one shown.
This is a dead end in the sense that the user cannot trust what the screen shows.

**B-2 (scenarios 3, 5, 6, 7; S-02 item 4, S-03b, 4.5 step 6, 8 P-1) Planning on days 1 and 2 of a sprint contradicts itself and is incomplete.**
- S-02 item 4 lists a "Plan this sprint" card as part of the screen. Section 2.1 and 2.2 say the first sprint has no planning card. P-1 admits the card is not defined by any FSD. The user cannot tell whether a card appears on day 1 of sprint 1.
- On days 1 and 2 the More menu entry is still called "Plan next sprint" (1.4). It is not stated which sprint it plans.
- In "this sprint" mode S-03b says "Add" shows "Added to next sprint", the total line reads "Next sprint: 6h", and "Add other tasks" is fixed to the next sprint (PL AC-9). None of this fits planning the current sprint.
- A returning user (scenarios 6 and 7) lands on day 1 or 2 right after a rollover. They have just seen a screen with carried tasks and are then offered planning with no explanation of what it plans.

**B-3 (scenarios 4, 5; S-02 task row, "Row interactions", P-2) The done button on Next sprint rows is undefined.**
The shared task row always shows a done button, and Next sprint rows have one. The flow states the behaviour is undefined (P-2). A first-time user will tap it. This is also the only way back after a mistaken "Carry to next sprint" in the wrap-up (see SF-8).

**B-4 (scenario 9; O-1, O-4, S-07, 1.3) A second action within 6 seconds can make a deleted bucket unrecoverable.**
O-1 says "One toast at a time; a new one replaces the old, and the old action is kept". "Kept" is ambiguous: it could mean committed (so the Undo is lost) or still undoable (but with no visible control). The user deletes "Work" and its 5 tasks, then swipe-deletes one task or marks one done within 6 seconds. The bucket Undo disappears. Bucket deletion is the most costly action in the flow, and the user has no way to know this.

**B-5 (scenarios 1, 2; 1.4, D-1 option B) Under D-1 option B the toolbar map has no route to My Buckets.**
D-1 B says there is a "My Buckets" toolbar button. The My Sprint row in 1.4 lists only the More menu, "Add tasks" and "+", and the hierarchy and diagram say "one tap, D-1". With option B and D-5 option B the My Sprint toolbar would also hold 4 or 5 controls. The flow cannot be walked end to end under option B.

## Should fix

**SF-1 (scenario 1; S-01 body copy, 2.1 step 1) "Bucket" is used before it is introduced.**
The body says "Pick what is in it from any bucket." The Inbox is created silently ("Nothing is shown about it here"). The persona knows sprints but not buckets. On first reaching My Sprint the user has never been told that every task lives in a bucket, or that "Inbox" exists. S-05 then shows a bucket chip reading "Inbox".

**SF-2 (scenario 1; 2.1 step 5, O-5) The onboarding save alert has a single button.**
It reads "Couldn't start your sprint. Try again." with "Try Again" only. O-5 has "Try Again" and "OK". With no Skip and no OK, the user who cannot save has no exit.

**SF-3 (scenarios 1, 3; S-01, 2.1 step 3, 4.5) The first sprint starts "today" whatever the time of day.**
Installing at 11 pm gives "Day 1 of 14" with an hour left. It is not stated whether the days count from today at midnight. The user cannot judge how long they really have. The check day (day 13) also falls earlier than they expect.

**SF-4 (scenario 2; S-05 item 3, BT AC-12) The default bucket is unspecified on the first task.**
The chip shows "the current bucket or the last used one". With an empty app there is no last used bucket, and from My Sprint there is no current bucket. "Inbox" is implied but never stated. After the user deletes the Inbox or the last used bucket, the default is also unspecified.

**SF-5 (scenarios 2, 3; S-02 empty state, S-05 item 4, S-07) Creating a task in My Buckets does not put it in the sprint, and nothing tells the user.**
A first-time user types a task in My Buckets and returns to an empty My Sprint ("Nothing in this sprint yet"). The "Add existing tasks" button appears, but there is no hint that this is why the task is missing. The caption "Adds to this sprint" only appears when creating from My Sprint.

**SF-6 (scenarios 2, 8; 4.1, O-2, D-4) A deadline inside the sprint is surfaced once, by a 6-second offer that is easy to miss.**
If the user ignores it, the task sits in a bucket and is not shown again until it expires. Planning excludes current-sprint deadlines (PL AC-34). It then leaves with no message. The flow is consistent with the FSDs but the first-time experience is that a Firm task they entered silently never reached the sprint.

**SF-7 (scenario 3; S-02 item 4 vs 4.3, "Plan this sprint") The empty-state buttons differ from the toolbar.**
The empty state has "New task" and "Add existing tasks". The toolbar has an icon "Add tasks" next to "+". Two similarly named icon buttons side by side ("+" and `text.badge.plus`) are easy to confuse. Whether the toolbar buttons carry visible text labels is not specified.

**SF-8 (scenarios 5, 6; S-03a, 4.3) "Carry to next sprint" cannot be reversed, and its meaning is unclear.**
- A choice applies at once, with no undo toast (SC AC-36). A mis-tap on "Carry" cannot be corrected from the sheet. Afterwards the task is in the Next sprint section, where Done is undefined (B-3) and no "move to this sprint" exists (SP AC-44). The only way out is "Send back to bucket", which resets the Carried count.
- The subtitle says "Anything you leave is carried to the next sprint". So the explicit "Carry" button and doing nothing look equivalent. The user is not told the difference (an explicit carry puts the task in the Next sprint section now; leaving it does so at the sprint end).
- Rows cannot be tapped (SC AC-37), so the user cannot look at or fix a task while deciding.

**SF-9 (scenario 5; S-03b item 3) The planning total can be misleading.**
"Next sprint: 6h" includes carried tasks but not the undecided tasks that will be carried automatically. A user who pressed "Next: plan next sprint" with unfinished tasks sees a smaller total than the sprint will really hold. The flow does not say which is intended.

**SF-10 (scenario 5; 4.3, S-03 states) The card and flow are not specified for several states.**
- The lifecycle diagram has no transition from Hidden to a card when a suggestion or unfinished task appears later on the check day (for example after editing a deadline).
- Compact state is said to follow "once everything is handled", but the flow diagram sends "All handled" straight to closing, and P-8 is only a proposal. It is not clear whether the compact row stays.
- The empty messages differ: "Nothing left to decide.", "Nothing needs a decision.", "All suggestions handled.", "Nothing is due in the next sprint."
- The detail text "2 due next sprint" is ambiguous (due in the next sprint, or due soon?).
- Whether the More menu "Plan next sprint" is available from day 1 or only from the check day is not stated.

**SF-11 (scenario 5; O-1, S-03b "Add") The undo toast has no stated home inside a sheet.**
O-1 is drawn "above the bottom bar", but "Add" in S-03b and SC AC-42 undo happen inside the Wrap-up sheet, which covers the bar. The Undo button may be hidden or unreachable. The toast's behaviour when the user navigates (switches tab, pops a screen) is also not stated.

**SF-12 (scenario 4; S-04, O-3) Adding a task to "Next sprint" whose deadline falls before that sprint starts is not handled.**
The picker and O-3 offer every open task. A task due in 3 days added to "Next sprint" (which starts in 10) will silently leave to Expired before the sprint begins (4.4 step B). The user sees it in the Next sprint section and then it is gone. The same applies to planning "Add other tasks".

**SF-13 (scenario 4; S-04) Dead ends and wrong text in the picker.**
- Empty state "Nothing to add. Every open task is already in a sprint." is also what the user sees when the only remaining tasks are in Expired (excluded by SP AC-37). The message is wrong, and Expired is not mentioned.
- "No open tasks yet." and S-03b "No tasks yet. Create tasks in My Sprint or My Buckets." are text only inside a sheet, with no way forward except Close.
- Search and selection: whether a selection survives a changed search is unspecified.
- With no way to move a task between This sprint and Next sprint, the user must send it back to its bucket and re-pull it, which resets "Carried".

**SF-14 (scenarios 6, 7; 4.5, S-02 states) The rollover is silent, and some of what it does is unspecified.**
- Done tasks vanish at rollover (S-02 "New sprint after rollover"). The user's record of what they finished disappears with no explanation. BT AC-36 and the decision on no sprint history make this intentional, but a first-time user would be surprised.
- Carried tasks and tasks moved from Next sprint share one list with no sign of which is which, except "Carried" text. "Carried once" on a task that crossed several unseen sprints (scenario 7) is not explained.
- Step 4 ("Next sprint tasks become This sprint") when more than one sprint passed is unspecified: are tasks from a skipped Next sprint treated as undecided ("Carried") or moved without a mark?
- Tasks that expired during the rollover leave the sprint with no message. The only sign is a count badge on the Expired row inside My Buckets, which is never on a tab or icon (1.1). A user who stays in My Sprint will not see it.

**SF-15 (scenario 7; S-10 row label, S-02 header) Long absences are not covered in copy or dates.**
- The label pattern is "Due yesterday" / "Due 3 days ago". Whether it changes for weeks or months ("Due 45 days ago") is not stated.
- With a pending sprint-length change and several missed sprints (SP AC-8), it is not stated which length applies to each missed sprint. The "Day n of m" shown on return cannot be checked by the user.
- A large Expired list has no bulk action (EX AC-14), so the returning user must handle each task alone.

**SF-16 (scenario 8; S-11, 4.4) Extending is irreversible and gives no feedback.**
- "+1 day" and "+1 week" apply at once on tap, and there is no undo (S-11). "Choose a date" needs a Save, so the two paths behave differently.
- After success the sheet closes and the task disappears from Expired with no message telling the user where it went (original bucket, no sprint). A task that was in the sprint before it expired does not return to the sprint, and the user is not told.
- Extending to a date inside the sprint shows O-2 (6 seconds); a date beyond the sprint shows nothing.

**SF-17 (scenario 9; S-07 row count, O-4, EX AC-32) The bucket row count may not match the dialog count.**
The row says "Work · 5 tasks" (presentation open under D-2) and means open tasks. The dialog "Delete Work and 5 tasks" includes tasks in Expired (S-08 hides them) and possibly Done tasks in the sprint (BT AC-34). The user may see "3 tasks" on the row and "5 tasks" in the dialog, or the reverse.

**SF-18 (scenario 9; S-07 states, BT AC-31) Deleting the Inbox or the last bucket leaves later states vague.**
The "No buckets" state is defined. The default bucket for the next task, after the last used bucket is deleted, is not (see SF-4). Deleting from My Buckets also removes tasks the user may be viewing in My Sprint (effort line changes, Done section loses tasks), and the toast is only shown in My Buckets. Deleting from Bucket detail returns to S-07, so the user is not told the sprint changed.

**SF-19 (scenario 10; S-02, S-03a, S-11) See B-1 for the mid-session cases. Also unspecified**: if the user is in the wrap-up flow on day 13 and the sprint ends at midnight, the "Close" and the card state at the new sprint (still "compact"? gone?) are not stated.

## Nit

**N-1 (scenarios 1, 3; S-01, S-02, 1.4) Example dates are inconsistent.** Onboarding shows "last day Sat 10 Jan" for a 14-day sprint on day 1, while S-02 shows "Day 5 of 14, last day Sat 12 Jan". The doc says they are examples, but a reader cannot check the arithmetic.

**N-2 (scenario 2; S-05 item 3) The deadline chip reads "Someday".** It is not obvious that this is a control rather than a label. The chip for "Firm" and "Soft" is a popover, so choosing a date takes more than one tap. This is within DESIGN rule 2 but a first-time user will not discover it.

**N-3 (scenarios 2, 4, 8, 9; S-02, S-07, S-08, S-10) Key actions are hidden in swipes.** "Send back to bucket", "Add to sprint", "Extend", "Rename" and "Delete" are swipes, with the context menu as a second route. For a first-time user nothing hints at them. The Expired row has no visible Extend button, only the swipe, the context menu, and the details screen.

**N-4 (scenario 8; S-10 "Last task handled") Popping to My Buckets when the last expired task is handled** moves the user without a message. If they then use Undo in the toast, the Expired row returns but they are no longer on the screen. Also S-12 Delete and Mark done: where the toast appears after the details screen closes is not stated.

**N-5 (scenario 5; 4.3 card) "Not now" is the only dismissal, and the compact row is identical for both card kinds apart from its title.** The row never returns to full. This is as intended but not told to the user.

**N-6 (scenario 3; S-02 header) The effort line "9 of 18h done"** is hidden for an empty sprint. For a sprint where every task is done the line reads "18 of 18h done" and the section is replaced by "Everything in this sprint is done." Nothing says what happens next (no early end, SP 3.7). A user who finished early gets no sign that nothing more is expected until the sprint ends.

**N-7 (scenario 1; S-01 footer) Footer copy** "Your first sprint starts today. Last day: Sat 10 Jan." has two consecutive sentences with different punctuation patterns from S-06 ("This sprint's last day is Sat 12 Jan."). Minor wording consistency.

**N-8 (scenarios 5, 6; S-03a) Row has no done button but the user may expect one.** The sheet title says "Wrap up this sprint" while the list is only "unfinished tasks of the active sprint". Nothing explains why tasks already done are not shown.
