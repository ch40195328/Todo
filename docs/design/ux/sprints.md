# UX: Sprints

Status: Draft

Inputs (all verified "Status: Approved"): `docs/fsd/sprints.md` (SP, AC-1 to AC-67), `docs/design/ux/APP-FLOW.md`, `docs/design/DESIGN.md`. Other FSDs for cross-reference (BT, PL, SC, EX). For consistency of shared screens: `docs/design/ux/buckets-and-tasks.md` (Draft, "BT UX doc"). Decisions: `docs/DECISIONS.md`, entries of 2026-12-28.

APP-FLOW.md is law for navigation, screen IDs, presentation rules, decided options (D-1 to D-19, P-1 to P-11, OP-1 to OP-3) and the copy it already defines. This document adds per-screen detail and does not reopen any decided option (including DS-1 to DS-4 and SC-D3, see section 10). AC IDs without a prefix are SP ACs (AC-1 = SP AC-1). Other FSDs keep their prefix (BT, PL, SC, EX).

**Example data.** The APP-FLOW calendar: sprint 1 runs Sun 30 Dec to Sat 12 Jan (14 days); today is Thu 3 Jan (day 5) unless stated; the check day is Fri 11 Jan; the next sprint runs Sun 13 Jan to Sat 26 Jan. Buckets "Inbox", "Work", "Home". Tasks:
- "Call bank": 2h, Firm, due Thu 10 Jan, Work, This sprint.
- "Draft report": 5h, Soft, due Mon 7 Jan, Work, This sprint.
- "Pay rent": 2h, Firm, due Sat 5 Jan, Home, done in this sprint.
- "Book dentist": 1h, Someday, Home, Next sprint.
- "Renew passport": 3h, Soft, due Wed 16 Jan, Home, no sprint.
Carried examples ("Carried once", "Carried 2 times") can only occur from sprint 2 on. Dates use the device locale's format.

---

## 1. Screens and overlays covered

| ID | Name | Ownership in this doc |
|---|---|---|
| Launch alert | "Can't open your tasks" (data cannot be opened at launch) | Owned (section 7) |
| S-01 | Onboarding | Owned |
| S-02 | My Sprint (home) | Owned. The wrap-up card slot is defined by APP-FLOW 4.3 and the Sprint check / Sprint planning UX docs; only its position is stated here |
| S-02 More menu | "Plan next sprint" / "Plan this sprint", "Sprint settings" | Owned (entries). S-03 / S-03b content belongs to the planning and check UX docs |
| S-04 | Add tasks picker, My Sprint variant (sheet, segmented destination) | Owned. The variant pushed inside planning belongs to the Sprint planning UX doc |
| S-05 | Task editor, "from My Sprint" new-task variant and sprint edit actions | Owned for these variants only. Layout, validation, chips, counter and the no-bucket state: BT UX doc section 6 |
| S-06 | Sprint settings (sheet) | Owned |
| Task row | Shared task row, My Sprint variants (This sprint, Next sprint, Done) | Owned for My Sprint. My Buckets variant: BT UX doc section 2 |
| O-1 | Undo toast | Shared. Copy and behaviour in S-02 only; placement and timing as APP-FLOW O-1 |
| O-5 | Save error alert | Shared; variants used here listed in section 7 |
| O-7 | Discard typed text | Shared; as BT UX doc section 9 |

Not covered here, referenced only: S-07, S-08, S-09 (BT UX doc); O-2 and O-3 (BT UX doc section 9; neither is raised from My Sprint, see section 7); S-03, S-03a, S-03b and the card (Sprint check and Sprint planning UX docs, per APP-FLOW S-03 and 4.3); S-10, S-11, S-12 (Expired UX doc; S-12 "Switched in place" as APP-FLOW).

---

## 2. S-01 Onboarding

**Purpose.** Ask the one setup question, the sprint length, and start sprint 1 today. AC-1 to AC-4, AC-26, AC-27, AC-46.

**Layout, top to bottom** (full screen, no navigation bar, no tab bar, no Close or Skip):
1. Title, `.largeTitle` bold, leading aligned: "How long are your sprints?"
2. Body, `.body`, secondary label colour: "A sprint is a short stretch of time you commit to. Your tasks live in buckets, starting with Inbox, and you choose which ones go into each sprint."
3. Inset grouped list, one section, four rows (D-9 B). Each row is a `Button` with the row text leading and a system `checkmark` trailing on the selected row only:
   - "1 week · last day Sat 5 Jan"
   - "2 weeks · last day Sat 12 Jan" (checked when the screen opens)
   - "3 weeks · last day Sat 19 Jan"
   - "4 weeks · last day Sat 26 Jan"
   - The date is the last day of a sprint of that length starting today (today + 7n − 1 days).
4. Section footer: "Today is day 1 of your first sprint. You can change the length later in Sprint settings."
5. Primary button, glass prominent, full width: "Start my first sprint". Always enabled, because a length is always selected. At standard text sizes it sits in a bottom safe-area inset; at accessibility text sizes it moves to the end of the scroll content (APP-FLOW S-01 accessibility).

**Interactions.**
- Tap a length row: the checkmark moves to it. Nothing is saved yet. Exactly one row is checked at all times.
- Tap "Start my first sprint": saves the checked length and starts sprint 1 today (AC-2, AC-3). The screen is replaced by the tab bar with S-02 selected, in the "Empty, no open tasks anywhere" state (section 3.6). The transition is the system cross-fade; no planning offer, card, tip or extra view appears (AC-46, PL AC-29).
- Accepting the default takes one tap (US-2).
- No swipe, Back or Escape gesture leaves the screen (AC-1).

**States.**
- **Default:** 2 weeks checked.
- **Another length checked:** after a row tap.
- **Saving:** the button shows no spinner; saving is local and immediate. If it fails, the alert below.
- **Save error:** alert, title "Couldn't start your sprint", message "Your choice is still selected. Try again.", buttons "Try Again" and "OK". "Try Again" retries the save. "OK" closes the alert and leaves S-01 with the same row checked.
- **Resumed** (AC-4): after the app was closed before the tap completed, the next launch shows S-01 again with 2 weeks checked; an earlier unconfirmed row choice is not kept, so nothing is assumed chosen. The Inbox bucket created on the very first launch is not created again (APP-FLOW 2.1).
- **Data cannot be opened at launch** (AC-66): the launch alert (section 7) shows instead of S-01 until the data opens.
- **Return from background without a relaunch:** the screen is as the user left it, including a non-default checked row. Row dates recompute if the day changed.
- **Day change while open:** at local midnight, or on return from the background on a later day, the four row dates recompute from the new today; the checked row stays checked. Sprint 1 starts on the day of the tap (SP 3.1).
- **Offline, no account, no permissions:** identical behaviour (AC-26, AC-27).

**Accessibility.**
- Title has the header trait.
- Each row: label "2 weeks, last day Saturday 12 January", with the selected trait on the checked row ("…, selected"). Rows are at least 44pt tall and wrap at large sizes; the date never truncates.
- The footer is read after the list.
- The primary button label "Start my first sprint"; at least 44pt tall.
- The whole screen scrolls at accessibility sizes. With Reduce Transparency the glass button uses the opaque fallback (APP-FLOW App-wide accessibility).
- On save success VoiceOver focus moves to the S-02 header (section 3.2).

---

## 3. S-02 My Sprint (home)

**Purpose.** Show what the user has committed to now, the day of the sprint, the effort done, and what is lined up for the next sprint; and give one-tap access to create, pull in, mark done and send back. AC-5, AC-11, AC-13, AC-15, AC-18, AC-23 to AC-25, AC-30 to AC-33, AC-35, AC-36, AC-38 to AC-41, AC-44, AC-45, AC-49, AC-51, AC-52, AC-55, AC-57 to AC-60, AC-62 to AC-65, AC-67.

### 3.1 Layout, top to bottom
1. **Navigation bar.** Large title "My Sprint". No subtitle. No leading item. Trailing, in this order (APP-FLOW 1.4):
   - "Add tasks", symbol `text.badge.plus`, label "Add existing tasks". Opens S-04 (section 4). Always shown; when there is nothing to pull, the picker shows its empty state (AC-12, SP 3.7).
   - "+", symbol `plus`, label "New task". Opens S-05 new, "from My Sprint" variant (section 5.1) (AC-30).
   - More, symbol `ellipsis`, label "More". A system `Menu` with two items:
     - "Plan next sprint" (symbol `calendar`), or "Plan this sprint" on days 1 and 2 of a sprint after the first (AC-60, PL AC-27, PL AC-38). Opens S-03 directly on S-03b (APP-FLOW S-03).
     - "Sprint settings" (symbol `gearshape`). Opens S-06 (section 6).
2. **Header** (DS-1): the first, non-interactive section of the list, below the large title, with no section header text. It is list content and scrolls away with the list; it is not a navigation subtitle. Two lines, both wrapping, never truncated:
   - Position line, `.headline`: "Day 5 of 14, last day Sat 12 Jan" (AC-5, AC-45).
   - Effort line, `.subheadline`, secondary: "9 of 18h done" (AC-38). Hidden when This sprint and Done are both empty.
   - No progress bar, ring, colour or limit (AC-38; DESIGN anti-goals).
3. **Wrap-up card slot**, only when APP-FLOW 4.3 says the card exists: the full card, or the compact row as the first row of the list below the header (D-5 A, AC-51, AC-58, AC-59). Content and lifecycle: APP-FLOW 4.3 and the Sprint check UX doc. Nothing for this-sprint planning ever appears here (AC-60).
4. **Section "This sprint"** (header text "This sprint"): not-done tasks of the active sprint, ordered by deadline date (soonest first), Someday last, then creation date, oldest first (AC-39). Rows: section 3.3.
5. **Section "Next sprint"**, only when it has tasks (AC-33). Header "Next sprint · starts Sun 13 Jan · 6h" (the hours are the sum of the section's efforts, shown as in 3.2). Footer "You can mark these done once the next sprint starts." Ordered by deadline date (soonest first), Someday last, then creation date, oldest first (AC-63). Rows: section 3.4.
6. **Section "Done"** (header "Done"), only when it has tasks: tasks marked done in this sprint, ordered by deadline, then creation date (AC-39). Always expanded; no disclosure control and no count in the header (DS-2). Rows: section 3.5.
7. Tab bar (system), "My Sprint" selected.

The list is an inset grouped `List`. Section headers wrap and are never truncated. Titles are shown as saved, trimmed of leading and trailing spaces (BT AC-49).

### 3.2 Header detail
- Position: "Day N of L, last day <date>", where L is the active sprint's length in days (7, 14, 21, 28) and the last day is the day before the next sprint starts (SP 3.3). Examples: "Day 1 of 14, last day Sat 12 Jan"; "Day 3 of 7, last day Sat 5 Jan"; last day "Day 14 of 14, last day Sat 12 Jan" (AC-45).
- **Clock set back** (AC-67): if today falls before the active sprint's first day, the sprint is not moved back and the position line reads "Day 1 of 14, last day Sat 12 Jan" (the same sprint and last day). It counts up normally once today reaches the sprint's days. No message.
- Effort: "<done> of <total>h done". Total is the sum of the efforts of every task in This sprint and Done; done is the sum for Done. Next sprint tasks are not counted. An effort of 10 ("10h+") counts as 10 (BT 3.2: effort is the whole number 10).
- **Totals with a 10h+ task** (DS-4): any total that includes at least one task of effort 10 gets a "+": the total shows "12h+", and a done sum that includes one shows "10+". Examples:
  - no 10h+ task: "9 of 18h done", "0 of 3h done", "18 of 18h done";
  - a 10h+ task not done: "2 of 12h+ done";
  - the 10h+ task done: "10+ of 12h+ done";
  - Next sprint header with one: "Next sprint · starts Sun 13 Jan · 11h+".
- Updates live: after done, un-done, send back, delete, undo, edit of effort, rollover and midnight.
- Accessibility: the two lines are one element with the header trait, read "Day 5 of 14, last day Saturday 12 January. 9 of 18 hours done." With a 10h+ task: "2 of 12 plus hours done"; "10 plus of 12 plus hours done". It is the first element after the navigation bar and the target of VoiceOver focus after onboarding. Because it scrolls away, the rotor's heading navigation still reaches it at the top.

### 3.3 Task row, This sprint section
Leading to trailing, top to bottom:
1. Done button: `circle`, 44 × 44pt target, label "Mark done, Call bank".
2. Title, `.body`, wraps fully, never truncated (DESIGN rule 6).
3. Meta line, `.subheadline`, secondary, joined with " · ": effort, deadline type, "Due <date>" for Firm or Soft, bucket name, and for a carried task "Carried once" / "Carried 2 times" (AC-13, AC-40). Examples:
   - "2h · Firm · Due Thu 10 Jan · Work"
   - "1h · Someday · Home"
   - "5h · Soft · Due Mon 7 Jan · Work · Carried 2 times"
   "Carried…" uses the same style as the rest of the line, never emphasised (APP-FLOW 6.2 item 2). The carried marker shows in My Sprint and the check only (SC-D3). No sprint badge in My Sprint (the section names the sprint).

Interactions:
- **Done button** (1 tap, DESIGN rule 3): the circle fills (`checkmark.circle.fill`) and the row moves to Done at once, with no delay (DS-3, AC-24); with Reduce Motion it cross-fades. No toast; the way back is the checkmark in Done (AC-31). The task no longer shows in its bucket (AC-24). VoiceOver announces "Call bank, marked done".
- **Row tap:** opens S-05 in edit mode (D-3 A), section 5.2.
- **Trailing swipe:** "Send back to bucket" (system tint, symbol `arrow.uturn.backward`) and "Delete" (destructive role) on the outer edge. Full swipe off.
- **Context menu:** "Edit", "Mark done", "Send back to bucket", "Delete" (destructive role).
- **No "Move to next sprint"** anywhere on this row (AC-44).
- **Send back to bucket:** the row leaves My Sprint; the task stays in its bucket with every attribute unchanged and no sprint badge; a carried count is reset to zero (AC-25, AC-49). No undo toast (AC-25, AC-64); to reverse it the user adds the task to a sprint again. VoiceOver announces "Call bank, sent back to Work".
- **Delete:** no question; the row leaves; O-1 "Deleted “Call bank”" with "Undo" (AC-35, BT AC-15). Undo restores it to This sprint with its carried count.

Accessibility: the row is one element, read "Call bank. 2 hours, Firm, due Thursday 10 January. Work." plus ", carried 2 times" when carried. The done button is a separate element. Custom actions: "Mark done", "Send back to bucket", "Edit", "Delete". At accessibility sizes the meta line wraps; the done button aligns with the first title line.

### 3.4 Task row, Next sprint section
- Same as 3.3 but with **no done button**; the title starts at the leading edge (AC-52, BT AC-42).
- Meta line as 3.3, including "Carried…" for a carried task.
- Row tap: S-05 edit mode (section 5.2, Next sprint action set).
- Trailing swipe: "Send back to bucket", "Delete". Context menu: "Edit", "Send back to bucket", "Delete". Custom actions the same. No "Mark done" anywhere (AC-52).
- Send back: as 3.3, no undo toast (AC-25, AC-49, AC-64). Delete: as 3.3; Undo restores it to Next sprint.
- When the next sprint starts, the row moves into This sprint and gets the done button (AC-52, AC-57).
- Accessibility: the section header is read "Next sprint, starts Sunday 13 January, 6 hours" (or "11 plus hours"), heading trait. The footer "You can mark these done once the next sprint starts." is read after the last row of the section.

### 3.5 Task row, Done section
- Leading filled checkmark (`checkmark.circle.fill`), 44pt, label "Mark not done, Call bank". Title and meta line as 3.3; the title is not struck through and not dimmed (calm; the section names the state).
- **Checkmark tap:** un-does the task; it returns to This sprint at its ordered position (AC-31). VoiceOver announces "Call bank, marked not done".
- **Row tap elsewhere:** opens S-05 edit mode, done action set (section 5.2); the done state is unchanged (AC-31, D-8 A).
- Trailing swipe: "Delete". Context menu: "Edit", "Mark not done", "Delete". Custom actions the same. **No "Send back to bucket"** on the row, swipe, context menu, custom actions or in the editor (AC-65).
- Delete: O-1 "Deleted “Pay rent”"; Undo restores it to Done.
- Deleting its bucket (from My Buckets, O-4) removes it from Done; Undo restores it (AC-47, BT UX doc section 7).

### 3.6 States
Each state names what is visible; combinations follow the rules.

- **Empty, no open tasks anywhere** (AC-15, AC-18; first state after onboarding, APP-FLOW 2.2). Shown only when This sprint, Next sprint and Done are all empty. Header with the position line only. `ContentUnavailableView`: symbol `checklist`, title "Nothing in this sprint yet", description "Add the tasks you're committing to for this sprint.", button "New task" (opens 5.1). "Add existing tasks" is not offered in the view (AC-18); the toolbar button still opens the picker's empty state.
- **Empty, open tasks exist** (AC-18). Same view; description "Add the tasks you're committing to for this sprint. Tasks you create in My Buckets join a sprint only when you add them."; buttons "New task" and "Add existing tasks" (opens S-04). "Open tasks exist" means at least one task the picker would list (not done, in no sprint, not in Expired).
- **This sprint empty, Next sprint has tasks, Done empty.** Header position line only. The This sprint section holds one non-interactive row "Nothing in this sprint yet." and, below it, borderless buttons "New task" and (if open tasks exist) "Add existing tasks", stacked at accessibility sizes. The Next sprint section follows.
- **Populated.** Header with both lines; This sprint; Next sprint if any; Done if any (always expanded, DS-2).
- **All done** (This sprint has no not-done tasks, Done has tasks). The This sprint section shows the line "Everything in this sprint is done. The next sprint starts Sun 13 Jan." and the same "New task" / "Add existing tasks" buttons as the inline empty row. Done is shown. The sprint does not end early (SP 3.7).
- **Card present** (check day or later; APP-FLOW 4.3). The card or compact row sits above This sprint in any of the states above, including the full-screen empty states, where it shows above the `ContentUnavailableView`.
- **Last day** (AC-45): "Day 14 of 14, last day Sat 12 Jan"; nothing else changes.
- **Clock set back before the sprint's first day** (AC-67): header "Day 1 of 14, last day Sat 12 Jan"; the same sprint, tasks and sections; no message (section 3.2).
- **Days 1 and 2 of a sprint after the first:** the More menu reads "Plan this sprint" (AC-60). No card or tip for it.
- **New sprint after rollover** (AC-10, AC-32, AC-55; APP-FLOW 4.5): header "Day 1 of …" with the new length if it was changed (AC-7); Done cleared; Next sprint tasks now in This sprint with the done button; undecided unfinished tasks carried and showing "Carried once" or a higher count; the Next sprint section is gone until something is added. No message.
- **Opened after missed sprints** (AC-41, AC-57): the same as rollover, computed for the sprint containing today. No screen, banner or text about the missed sprints. Tasks that were in a passed Next sprint section show no "Carried" mark, unless they were already carried, in which case they keep their carried count.
- **A task expired while in the sprint** (AC-36): its row leaves with no message (cross-fade with Reduce Motion). The header updates. If its edit sheet is open, the sheet switches in place to S-12 (AC-62; section 5.2).
- **Task deleted or its bucket deleted elsewhere:** its row leaves This sprint, Next sprint or Done (AC-35, AC-47). An Undo raised in My Buckets restores it here. Deleting a bucket ends any pending undo toast for one of its tasks, including one raised here (section 7).
- **Undo toast live:** O-1 sits above the tab bar; switching tabs keeps it (AC-61).
- **Save error** on done, un-done, send back or delete: O-5 action variant "Nothing was changed. Try again."; the row stays where it was.

### 3.7 Interactions on the screen
- Pull down: no refresh (nothing to sync).
- Tapping the active "My Sprint" tab scrolls to top, bringing the header back into view (system).
- Tap counts (DESIGN rule 3): create a task "+", "Save" = 2; done = 1; send back = swipe + 1 tap, or row tap + "Send back to bucket" = 2; carry = from the card (APP-FLOW 4.3).

### 3.8 Accessibility (screen)
- Section headers have the heading trait, so the rotor jumps between header, This sprint, Next sprint and Done.
- Rows leaving a section are announced as in 3.3 to 3.5; focus moves to the next row in the same section, or to the section header if it was the last.
- When the screen updates at midnight or on return from the background, the app posts a layout change, not an announcement (consistent with DESIGN rule 5 and AC-41).
- Toolbar icon buttons have the labels in 3.1 and support the Large Content Viewer.
- Reduce Motion: rows moving between sections cross-fade.

---

## 4. S-04 Add tasks picker, My Sprint variant (sheet)

**Purpose.** Pull one or several existing tasks from any bucket into this sprint or the next, in one go. The only multi-select in V1. AC-12, AC-14, AC-16, AC-17, AC-33, AC-34, AC-37, AC-43, AC-44.

### 4.1 Layout, top to bottom
1. Sheet at the large detent. Navigation bar: leading "Cancel"; title "Add tasks". No search field (D-14 B).
2. Segmented control, pinned below the navigation bar: "This sprint" | "Next sprint", starting on "This sprint" (D-7 A, AC-43). It stays visible while the list scrolls. At accessibility sizes it stays a segmented control (the system enlarges it); its two labels are short enough not to truncate.
3. `List` in multi-select editing mode (system selection circles with checkmarks, leading), grouped by bucket:
   - One section per bucket that has eligible tasks, in bucket creation order; header = bucket name.
   - Rows ordered as in S-08: deadline date (soonest first), Someday last, then creation date.
   - Eligible tasks only: not done, in no sprint (current or next), not in Expired (AC-12, AC-16, AC-17, AC-37). Nothing else filters the list; a deadline after either sprint is listed with no hint or message (AC-34, D-18 A).
   - Each row: title (wraps, never truncated) and the meta line "3h · Soft · Due Wed 16 Jan · Home" (the bucket is repeated because VoiceOver does not read section headers on each row). No done button, no badge.
4. Bottom toolbar: one glass prominent button, full width:
   - nothing selected: "Add tasks", disabled;
   - one selected: "Add 1 task";
   - several: "Add 3 tasks".
   The label does not name the destination; the segmented control above shows it.

### 4.2 Interactions
- Tap a row: toggles its selection. Any number can be selected (AC-12).
- Switch the segment: changes the destination only; the selection is kept.
- Tap "Add n tasks": every selected task joins the chosen sprint; the sheet closes; the tasks appear in My Sprint's This sprint or Next sprint section at their ordered positions (AC-33, AC-43, AC-63), and in My Buckets with the badge "This sprint" or "Next sprint", attributes unchanged (AC-14). No toast and no message (AC-34). VoiceOver announces "3 tasks added to this sprint" or "3 tasks added to next sprint".
- Tap counts: "Add tasks", select, "Add 1 task" = 3 taps for This sprint; 4 with "Next sprint" (APP-FLOW S-04).
- "Cancel" or swipe down: closes at once; nothing is added; no question (O-7 covers typed text in the Task editor only).
- A task already in a sprint is never listed, so it cannot be added twice (AC-16). Moving a task from This sprint to Next sprint is not possible here (AC-44).

### 4.3 States
- **Populated.**
- **Something selected:** button enabled with the count.
- **No tasks at all** (no open task exists, nothing in Expired): message view (`ContentUnavailableView`, symbol `tray`) "No open tasks yet. Create one with + in My Sprint or My Buckets." The segmented control and bottom button are hidden; the toolbar shows "Close" in place of "Cancel".
- **Every open task is in a sprint:** "Nothing to add. Every open task is already in a sprint." with "Close".
- **Only Expired tasks remain:** "Nothing to add. Tasks in Expired need a new deadline first." with "Close" (AC-37).
- **Some in a sprint, the rest in Expired:** "Nothing to add. Your open tasks are already in a sprint or in Expired." with "Close".
- **Live change while open** (local midnight, return from the background): a task that expires leaves the list and the selection, and the button count updates. If the list becomes empty, the matching empty state shows. If the sprint rolled over while open, "This sprint" and "Next sprint" refer to the sprints as of the moment "Add" is tapped (the segment labels do not change).
- **Save error:** O-5 action variant "Nothing was changed. Try again."; the sheet stays open with the selection and segment kept. All selected tasks are added together or none is.

### 4.4 Accessibility
- Segmented control label "Add to", value "This sprint" or "Next sprint".
- Each row is one element: "Renew passport. 3 hours, Soft, due Wednesday 16 January. Home." with the selected trait when selected ("…, selected").
- Section headers have the heading trait.
- The bottom button reads "Add 3 tasks"; when disabled, "Add tasks, dimmed".
- Rows are at least 44pt tall; the selection circle is part of the row's hit area.

---

## 5. S-05 Task editor, My Sprint variants

Layout, chips, validation messages, the character counter, the no-bucket state, O-7 and the "Switched in place" state are exactly as the BT UX doc section 6 and APP-FLOW S-05. Only what differs when used from My Sprint is defined here.

### 5.1 New task from My Sprint (AC-19 to AC-22, AC-29, AC-30, AC-56)
- Opened from "+" in the toolbar, "New task" in an empty state, the inline empty row or the all-done line.
- Title "New task"; title field focused (DESIGN rule 2).
- Chips: "1h", "Someday", bucket = the last used bucket, which is the bucket of the most recently created task ("Inbox" at first); if that bucket was deleted, the first remaining bucket in creation order (AC-19, AC-56). The bucket can be changed before saving (AC-22).
- Caption below the chips, `.footnote`, secondary: "Adds to this sprint".
- "Save" or the return key: the task is created in the chosen bucket and placed in the active sprint (SP 3.6). The title is saved trimmed of leading and trailing spaces and line breaks ("  Call bank " is saved as "Call bank"; BT AC-49). The sheet closes; the row appears in This sprint at its ordered position; the effort line updates. In My Buckets it shows in its bucket with the badge "This sprint" (AC-21). No O-2 offer, because the task is already in a sprint (APP-FLOW 4.1).
- "Active sprint" means the sprint active at the moment of saving; if midnight rolled the sprint over while the sheet was open, the task joins the new sprint.
- Title empty or only spaces on save: "Add a title to save."; nothing is created (AC-20, BT AC-7). Over 120 characters, past date, Firm or Soft without date: as BT UX doc.
- No bucket exists: the inline "New bucket name" field prefilled "Inbox" (SP 3.6, BT AC-30); saving creates the bucket, then the task, in the sprint.
- Save error: O-5 text variant "Your changes are still here. Try again."; all fields keep their values (AC-29).
- Works offline (AC-26).
- Accessibility: the caption is read after the chips: "Adds to this sprint". On save, VoiceOver announces "Call bank, added to this sprint"; focus returns to the "+" button.

### 5.2 Edit mode opened from My Sprint (AC-23, AC-25, AC-31, AC-49, AC-52, AC-62, AC-64, AC-65)
- Title "Edit task"; fields show the saved values; no caption.
- Action buttons below the fields, full-width rows, at least 44pt, by where the task is:
  - **This sprint, not done:** "Mark done", "Send back to bucket", "Delete" (destructive role).
  - **Next sprint section:** "Send back to bucket", "Delete". No "Mark done" (AC-52).
  - **Done section:** "Mark not done", "Delete". No "Send back to bucket" (AC-65).
  - Each applies, closes the sheet, and the S-02 row moves, leaves or returns accordingly (sections 3.3 to 3.5). "Send back to bucket" shows no undo toast (AC-64). Unsaved field edits are saved first; if that save fails, O-5 shows and the action does not run.
- Saving edits to title, effort, deadline type, deadline date or bucket: the task stays in its sprint section (or in Done) and the row shows the change at its new ordered position (AC-23). The title is saved trimmed, as in 5.1. Changing the bucket keeps the sprint (BT UX doc section 6). No O-2 offer, because the task is in a sprint.
- **Expired while open** (AC-62): if the task's deadline day ends while the sheet is open (local midnight, or return to the app), the sheet switches in place to S-12, keeping the typed title and effort; the row has already left S-02 silently (section 3.6). Behaviour as APP-FLOW S-12 "Switched in place". A new-task sheet (5.1) is never affected.
- Accessibility: action buttons are labelled with the title ("Send back to bucket, Call bank", "Delete, Call bank").

---

## 6. S-06 Sprint settings (sheet)

**Purpose.** Change the sprint length for future sprints without disturbing the current one. AC-6 to AC-9, AC-26, AC-28.

### 6.1 Layout, top to bottom
1. Sheet at the medium detent, growing to large (opens at large at accessibility text sizes). Navigation bar: title "Sprint settings"; trailing "Done". No leading item.
2. `Form`, one section, header "Sprint length". Four rows, each a `Button` with the text leading and a system `checkmark` trailing on the selected row: "1 week", "2 weeks", "3 weeks", "4 weeks".
   - Checked row: the length that will apply to the next sprint (the latest choice; before any change in this sprint, the active sprint's length).
3. Section footer, depending on state (6.3).

There are no other settings in V1.

### 6.2 Interactions
- Tap a row: the checkmark moves and the choice is saved at once; the tap is the confirmation (APP-FLOW S-06, AC-8). The footer changes to tell when it applies, and VoiceOver announces the new footer text.
- Further taps: the latest one wins (AC-9).
- Tapping the row that is already checked does nothing.
- "Done" or swipe down closes the sheet. Nothing to discard.
- The active sprint keeps its length and last day whatever is chosen (AC-6); the S-02 header does not change. The next sprint uses the chosen length (AC-7). The wrap-up card timing of the active sprint is unchanged (SC AC-25).
- A length change is an action that changes data, so it ends any undo toast held by VoiceOver or Switch Control (APP-FLOW O-1 timing).

### 6.3 States and footer copy
- **Unchanged** (checked length = active sprint's length): "Sprints are 2 weeks. This sprint's last day is Sat 12 Jan." Singular: "Sprints are 1 week. …"
- **Changed, pending for the next sprint** (checked length differs from the active sprint's): "From the next sprint, starting Sun 13 Jan, sprints are 3 weeks. This sprint keeps its last day, Sat 12 Jan." (AC-6, AC-8). Singular: "…, sprints are 1 week. …". The same footer shows when the sheet is reopened later in the same sprint.
- **Changed back** to the active sprint's length: the unchanged footer.
- **On the last day:** the same copy; "starting Sun 13 Jan" is tomorrow.
- **Day change while open:** dates recompute at local midnight. If the sprint rolled over, the pending length is now the active one and the footer reads "Sprints are 3 weeks. This sprint's last day is Sat 2 Feb."
- **Clock set back** (AC-67): the sprint and its last day are unchanged, so the footer is unchanged.
- **Save error:** O-5 action variant "Nothing was changed. Try again."; the previously checked row stays checked and the footer is unchanged.
- **Offline / relaunch:** works offline (AC-26); the chosen length is kept after relaunch (AC-28).

### 6.4 Accessibility
- Rows: "3 weeks", with the selected trait on the checked one; at least 44pt tall.
- The footer is read after the rows and is announced (`AccessibilityNotification.Announcement`, normal priority) after a change.
- Dates read in full ("Sunday 13 January").

---

## 7. Overlays used by this feature

- **Launch alert "Can't open your tasks"** (SP 3.7, AC-66). Shown when the app's stored data cannot be opened at launch, before S-01 or S-02 appears; the screen behind it is the plain launch background with no tab bar.
  - System alert. Title "Can't open your tasks". No message text; nothing about lost data. One button, "Try Again" (default role). No Cancel or OK, so it cannot be dismissed without retrying.
  - "Try Again": the app tries to open the data again. On success the alert closes and the app continues as on a normal launch: S-01 if onboarding is not finished, otherwise S-02 (with date evaluation, section 8). On failure the same alert shows again, unchanged, with no count of attempts.
  - Return from the background while it shows: the alert is still shown; nothing else happens until "Try Again" succeeds.
  - Accessibility: VoiceOver focus moves to the alert and reads "Alert, Can't open your tasks. Try Again, button." The button is at least 44pt and scales with Dynamic Type (system alert).
- **O-1 Undo toast** (APP-FLOW O-1). Raised from My Sprint only by deleting a task: "Deleted “Call bank”" with "Undo". Undo restores the task to the section it was in (This sprint, Next sprint or Done) with its carried count and sprint membership (SP 3.4). Never raised by "Send back to bucket" (AC-25, AC-64) or by marking done in This sprint (DS-3). Undo raised elsewhere also restores sprint membership here: bucket deletion (AC-47, BT AC-33). Deleting a bucket ends the pending undo toasts of its tasks at once, including a "Deleted “Call bank”" toast raised here that VoiceOver or Switch Control is still holding; only the bucket toast remains (SP 3.4, BT AC-51). "Marked done" for a task in no sprint never involves My Sprint: the task never appears in Done (AC-48). Placement, stacking and timing exactly as APP-FLOW O-1: 6 seconds; with VoiceOver or Switch Control until the next action that changes data; focus moves, tab switches and screen changes never end it (AC-53, AC-61). If the day changed before Undo, the task returns to where it belongs today, as APP-FLOW O-1 "Day change".
- **O-2** is never raised by this feature's screens: tasks created or edited from My Sprint are already in a sprint. It can appear over S-02 only when raised elsewhere (BT UX doc section 9, AC-50).
- **O-3** is not used in My Sprint; the picker's segmented control carries the same two choices (AC-43). O-3 from My Buckets: BT UX doc section 9.
- **O-5 Save error alert** (APP-FLOW O-5): text variant in 5.1 and 5.2; action variant for done, un-done, send back, delete, picker add and length change; S-01 uses its own alert (section 2).
- **O-7 Discard typed text:** as BT UX doc section 9, in 5.1 and 5.2.

---

## 8. Time and open screens

How this feature's screens react to date evaluation (launch, return from the background, local midnight; AC-42, AC-54, AC-55). No evaluation shows a message.

| Screen open | At evaluation |
|---|---|
| S-01 | Row dates recompute; selection kept. |
| S-02 | Header position and last day update; rollover or missed-sprint state applied (3.6); expired rows leave; More menu "Plan" label follows the day; card per APP-FLOW 4.3. |
| S-04 | Expired tasks leave the list and the selection; empty state if nothing remains. |
| S-05 new (5.1) | Calendar limit moves to the new today; on save the task joins the sprint active then. |
| S-05 edit (5.2) | If the task expired: switches in place to S-12 (AC-62). Otherwise the calendar limit moves. |
| S-06 | Footer dates recompute; after rollover the pending length shows as current. |

A device clock or time zone change is evaluated against the new today; no task returns from Expired (AC-42). If the clock is set back before the active sprint's first day, the sprint is not moved back and the S-02 header shows "Day 1" (AC-67, section 3.2).

---

## 9. Flows

### 9.1 Task row actions in My Sprint

```mermaid
flowchart TD
    R[Row in S-02] --> W{Section}
    W -- This sprint --> T[Done button, swipe, context menu, row tap]
    W -- Next sprint --> N[Swipe, context menu, row tap<br/>no done button]
    W -- Done --> D[Checkmark, swipe Delete, row tap<br/>no Send back]
    T -- Done button --> TD[Row moves to Done at once, no toast<br/>effort line updates]
    T -- Send back to bucket --> SB[Leaves My Sprint, no undo toast<br/>stays in bucket, carried count reset]
    N -- Send back to bucket --> SB
    T -- Delete --> DEL[Leaves, O-1 Deleted, Undo restores to its section]
    N -- Delete --> DEL
    D -- Delete --> DEL
    D -- Checkmark --> UN[Back to This sprint]
    T -- Row tap --> ED[S-05 edit, This sprint actions]
    N -- Row tap --> EDN[S-05 edit, no Mark done]
    D -- Row tap --> EDD[S-05 edit, Mark not done and Delete<br/>done state unchanged]
    ED -- Task expires while open --> S12[Same sheet becomes S-12, text kept]
    EDN -- Task expires while open --> S12
```

### 9.2 Pull tasks in from My Sprint

```mermaid
flowchart TD
    A([Add tasks in toolbar or empty state]) --> P{Eligible tasks exist?}
    P -- No --> E[S-04 empty state for the case<br/>Close]
    P -- Yes --> L[S-04 grouped by bucket<br/>segment This sprint]
    L --> S[Select one or more]
    S --> G{Segment}
    G -- This sprint --> B1[Add n tasks]
    G -- Next sprint --> B2[Add n tasks]
    B1 --> R1[S-02 This sprint section<br/>badge This sprint in My Buckets]
    B2 --> R2[S-02 Next sprint section, by deadline<br/>badge Next sprint, no done button]
    L -- Cancel or swipe down --> X([Nothing added])
    B1 -- Save fails --> ER[O-5, selection kept]
    B2 -- Save fails --> ER
    ER --> L
```

### 9.3 Create a task from My Sprint

```mermaid
flowchart TD
    A([Plus or New task in S-02]) --> B{Any bucket?}
    B -- No --> NB[S-05 with inline bucket name, prefilled Inbox]
    B -- Yes --> E[S-05 new, caption Adds to this sprint<br/>1h, Someday, last used bucket]
    NB --> T[Type title]
    E --> T
    T -- Save --> V{Valid after trimming?}
    V -- No --> M[Inline message, text kept]
    M --> T
    V -- Yes --> S{Saved?}
    S -- No --> ER[O-5, text kept]
    ER --> T
    S -- Yes --> IN([Row in This sprint, no O-2])
```

### 9.4 Change the sprint length

```mermaid
flowchart TD
    A([More, Sprint settings]) --> S6[S-06, current length checked<br/>footer Sprints are 2 weeks]
    S6 -- Tap another length --> SV{Saved?}
    SV -- Yes --> F[Footer From the next sprint, starting date, sprints are n weeks<br/>this sprint keeps its last day]
    SV -- No --> ER[O-5, previous length stays checked]
    ER --> S6
    F -- Tap another length --> SV
    F -- Done --> MS([S-02, header unchanged])
    S6 -- Done --> MS
    MS -. next sprint starts .-> NEW[Header Day 1 of new length]
```

### 9.5 Launch

```mermaid
flowchart TD
    L([App launches]) --> O{Data opens?}
    O -- No --> A[Alert Can't open your tasks<br/>Try Again]
    A -- Try Again --> O
    O -- Yes --> OB{Onboarding finished?}
    OB -- No --> S1[S-01]
    OB -- Yes --> EV[Date evaluation, section 8]
    EV --> S2[S-02]
```

Onboarding: APP-FLOW 2.3. Rollover and missed sprints: APP-FLOW 4.5.

---

## 10. Decided

The earlier open choices and proposed FSD changes are settled; see `docs/DECISIONS.md`, 2026-12-28:
- "UX specs: choices": DS-1 (the header scrolls away as list content, not a navigation subtitle; section 3.1), DS-2 (Done always expanded), DS-3 (done moves to Done at once), DS-4 (totals show "12h+" when a 10h+ task is included; section 3.2), SC-D3 (carried marker only in My Sprint and the check).
- "FSD changes from the UX specs and TSDs": Next sprint section ordered by deadline then creation date (former PF-1, now AC-63); no undo toast after "Send back to bucket" (former PF-2, rejected; now AC-25 and AC-64); trimmed titles (BT AC-49); deleting a bucket ends the pending undo toasts of its tasks.
- "Technical points accepted": the "Can't open your tasks" launch alert with "Try Again" (AC-66); the clock set back never moves the sprint back and the header shows Day 1 (AC-67); Done-section tasks have no "Send back to bucket" (AC-65); the last used bucket is the bucket of the most recently created task.

No proposed FSD changes are open for this feature.

---

## 11. AC coverage

| AC | Covered by |
|---|---|
| AC-1 | S-01 layout and interactions: 2 weeks checked, no Skip, Close or Back gesture |
| AC-2 | S-01 "Start my first sprint" with the default |
| AC-3 | S-01 other row + "Start my first sprint" |
| AC-4 | S-01 Resumed state |
| AC-5 | S-02 header position line (3.1, 3.2) |
| AC-6 | S-06 footer "This sprint keeps its last day"; S-02 header unchanged |
| AC-7 | S-06; S-02 new-sprint state with the new length |
| AC-8 | S-06 tap confirms; pending footer |
| AC-9 | S-06 latest tap wins |
| AC-10 | S-02 new sprint after rollover; section 8 |
| AC-11 | S-02 single header and This sprint section (global) |
| AC-12 | S-04 list across buckets, multi-select |
| AC-13 | S-02 row meta line (3.3) |
| AC-14 | S-04 after add: badge and unchanged attributes in My Buckets (BT UX doc section 2) |
| AC-15 | S-02 empty states; nothing added automatically |
| AC-16 | S-04 lists only tasks in no sprint |
| AC-17 | S-04 excludes done tasks |
| AC-18 | S-02 empty states with and without "Add existing tasks"; inline empty row |
| AC-19 | 5.1 defaults and placement in This sprint |
| AC-20 | 5.1 "Add a title to save." for empty or spaces-only titles |
| AC-21 | 5.1 task in its bucket with "This sprint" badge |
| AC-22 | 5.1 bucket chip changeable; caption "Adds to this sprint" |
| AC-23 | 5.2 edits keep the task in its section |
| AC-24 | 3.3 done button: row moves to Done at once; leaves its bucket |
| AC-25 | 3.3, 3.4, 5.2 "Send back to bucket", no undo toast |
| AC-26 | S-01, 5.1, S-04, S-06 offline notes |
| AC-27 | S-01 no permissions (global) |
| AC-28 | S-06 relaunch; global persistence |
| AC-29 | 5.1 O-5 text variant, text kept |
| AC-30 | S-02 "+" (3.1); My Buckets per BT UX doc |
| AC-31 | 3.5 checkmark un-does; row tap opens 5.2, done unchanged |
| AC-32 | S-02 new sprint after rollover: Done cleared |
| AC-33 | S-02 Next sprint section; S-04 "Next sprint" segment |
| AC-34 | S-04 no hint or message for later deadlines |
| AC-35 | 3.3 to 3.5 Delete; deletion elsewhere removes the row (3.6) |
| AC-36 | S-02 "A task expired while in the sprint" |
| AC-37 | S-04 excludes Expired; "Only Expired tasks remain" state |
| AC-38 | S-02 effort line (3.2), including "12h+" totals |
| AC-39 | S-02 section order and sorting (3.1) |
| AC-40 | 3.3 "Carried once" / "Carried 2 times" |
| AC-41 | S-02 "Opened after missed sprints" |
| AC-42 | Section 8 |
| AC-43 | S-04 segmented "This sprint" / "Next sprint"; O-3 from My Buckets per BT UX doc |
| AC-44 | 3.3 no move action; S-04 lists no task already in a sprint |
| AC-45 | 3.2 last-day example; S-02 "Last day" state |
| AC-46 | S-01 tap → S-02 empty state, nothing in between |
| AC-47 | 3.5 and section 7: bucket deletion and Undo restore Done |
| AC-48 | Section 7 (task in no sprint never enters Done); BT and Expired UX docs |
| AC-49 | 3.3 send back resets the carried count |
| AC-50 | Section 7: O-2 not raised here (task already in a sprint); BT UX doc section 9 |
| AC-51 | S-02 card slot (3.1 item 3); APP-FLOW 4.3 |
| AC-52 | 3.4 no done button; 5.2 Next sprint action set; moves to This sprint at start |
| AC-53 | Section 7 O-1 timing |
| AC-54 | Section 8 |
| AC-55 | Section 8; S-02 states update in place |
| AC-56 | 5.1 default bucket after deletion |
| AC-57 | S-02 "Opened after missed sprints": no "Carried" mark unless already carried |
| AC-58 | S-02 card slot; APP-FLOW 4.3 |
| AC-59 | S-02 card slot; APP-FLOW 4.3 |
| AC-60 | 3.1 More menu "Plan this sprint" / "Plan next sprint"; no card |
| AC-61 | Section 7 O-1: tab switches keep the toast |
| AC-62 | 5.2 "Expired while open"; S-02 state; section 8 |
| AC-63 | 3.1 item 5 Next sprint order; 4.2 added tasks at ordered positions |
| AC-64 | 3.3, 3.4, 5.2 and section 7: no undo toast after "Send back to bucket" |
| AC-65 | 3.5 and 5.2 Done action set: no "Send back to bucket" |
| AC-66 | Section 7 launch alert; S-01 state; flow 9.5 |
| AC-67 | 3.2 "Clock set back"; S-02 state; S-06 footer; section 8 |

All 67 SP ACs are covered. AC-51, AC-58 and AC-59 depend on the card content defined in APP-FLOW 4.3 and the Sprint check UX doc.
