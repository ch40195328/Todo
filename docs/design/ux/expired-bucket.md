# UX: Expired Bucket

Status: Draft

Inputs (all verified "Status: Approved"): `docs/fsd/expired-bucket.md` (EX), `docs/design/ux/APP-FLOW.md`, `docs/design/DESIGN.md`. For consistency of shared screens: `docs/design/ux/buckets-and-tasks.md` ("BT UX doc"), `docs/design/ux/sprints.md` ("Sprints UX doc"), `docs/design/ux/sprint-planning.md` ("Planning UX doc"), `docs/design/ux/sprint-check.md` ("Check UX doc"), all Draft.

APP-FLOW.md is law for navigation, screen IDs, presentation rules, decided options (D-1 to D-19, P-1 to P-11, OP-1 to OP-3) and the copy it already defines. This document adds per-screen detail and reopens nothing. AC IDs without a prefix are EX ACs (AC-1 = EX AC-1). Other FSDs keep their prefix (BT, SP, PL, SC).

**Neutral rule (DESIGN rule 5), applied everywhere below.** Expired tasks are worded neutrally in plain text ("Due 2 days ago"). No red anywhere on Expired screens (including Delete), no colour change on rows, no banner, no alert and no modal about a task having expired, no spoken announcement of an expiry. The only alerts on these screens are save failures (O-5); the only sheets are ones the user opens, plus the edit sheet that switches in place (S-12).

**Example data.** The APP-FLOW calendar: sprint 1 runs Sun 30 Dec to Sat 12 Jan; today is **Wed 9 Jan** (day 11) unless stated, as in AC-37; the next sprint runs Sun 13 Jan to Sat 26 Jan. Buckets "Inbox", "Work", "Home". Expired tasks on Wed 9 Jan:
- "Renew car tax": 1h, Firm, due Thu 3 Jan, Home. Label "Due 6 days ago".
- "Submit expenses": 2h, Firm, due Mon 7 Jan, Work. Label "Due 2 days ago".
- "Draft report": 5h, Soft, due Mon 7 Jan, Work. It was in This sprint (Sprints UX doc example data) and left it on Tue 8 Jan (AC-23). Label "Due 2 days ago".
- "Return library books": 1h, Soft, due Tue 8 Jan, Home. Label "Due yesterday".

Dates use the device locale's format.

---

## 1. Screens and overlays covered

| ID | Name | Ownership in this doc |
|---|---|---|
| S-07 Expired row | The Expired row in My Buckets | Owned. The rest of S-07: BT UX doc section 3 |
| S-10 | Expired | Owned |
| S-11 | Extend (sheet, and the variant pushed inside S-12) | Owned |
| S-12 | Expired task details (sheet), including "Switched in place" | Owned. The S-05 side of the switch: BT UX doc section 6 and Sprints UX doc 5.2 |
| O-1 | Undo toast, Expired copy | Shared. Placement, stacking and timing exactly as APP-FLOW O-1 |
| O-2 | "Add to this sprint?" offer, Extend form | Shared. Task editor form: BT UX doc section 9 |
| O-5 | Save error alert, Expired variants | Shared |
| O-6 | Extend confirmation | Owned |
| O-7 | Discard typed text, in S-12 | Shared; copy as APP-FLOW O-7 |

Expired parts of other screens, referenced only (section 9): S-02 rows leaving (Sprints UX doc 3.6), S-03a and S-03b exclusions (Check UX doc 2.2, Planning UX doc 4.4), S-04 exclusion and empty states (Sprints UX doc 4.3), S-05 calendar limit (BT UX doc section 6), S-08 exclusion (BT UX doc section 4), O-4 count (BT UX doc section 9).

---

## 2. Shared Expired task row (S-10)

**Purpose.** Show one expired task with everything needed to decide on it at a glance (AC-5, AC-6, AC-22, US-2, US-6).

**Layout, leading to trailing, top to bottom.**
1. Done button: system `circle`, 44 × 44pt target, label "Mark done, Submit expenses". Same control as the shared task row (APP-FLOW S-02).
2. Title, `.body`, wraps fully, never truncated (DESIGN rule 6).
3. Overdue label, `.subheadline`, secondary label colour, plain text (AC-5, AC-22, AC-36):
   - 1 day: "Due yesterday";
   - 2 days or more: "Due 2 days ago", "Due 45 days ago", "Due 400 days ago". Always whole days, never weeks or months (APP-FLOW S-10).
   - Only after a clock or time zone change can today be on or before the deadline date (AC-33). The task stays in Expired and the label then shows the date only: "Due Mon 7 Jan". It never shows "Due today", "Due in 1 day" or a negative number.
4. Meta line, `.subheadline`, secondary label colour, joined with " · ": effort ("1h" … "9h", "10h+"), deadline type ("Firm" or "Soft"), the deadline date that passed (no "Due" prefix, the label above has it), and "from" plus the original bucket name (AC-6). Examples:
   - "2h · Firm · Mon 7 Jan · from Work"
   - "5h · Soft · Mon 7 Jan · from Work"
5. Nothing else: no sprint badge (an expired task is in no sprint), no "Carried…" count (Check UX doc 3.2), no symbol, no colour, no tint, no bold, no strike-through.

The label and the meta line use exactly the same font and colour as the meta line of non-expired rows elsewhere. Expired rows differ from other rows by text only: the "Due … ago" line and the "from Work" wording (AC-5, AC-22).

**Accessibility.**
- The row is one VoiceOver element, read: "Submit expenses. Due 2 days ago. 2 hours, Firm, deadline Monday 7 January, from Work." For "10h+": "10 hours or more".
- The done button is a separate element.
- Custom actions, in this order: "Extend deadline", "Edit", "Mark done", "Delete". They match the swipe and context-menu actions (section 4).
- At accessibility sizes the label and meta line wrap onto further lines; the done button aligns with the first line of the title. No element is truncated.

---

## 3. S-07 My Buckets, the Expired row

**Purpose.** The one in-app signal that tasks have expired, and the way into S-10 (AC-16, AC-21, AC-24, AC-38; US-5).

**Layout.** In the S-07 list (BT UX doc section 3, one section without a header), as the first row, before the user buckets in creation order (AC-38):
- Leading: the name "Expired", `.body`, primary label colour. No symbol, the same as user bucket rows.
- Trailing: the system list row badge with the number of expired tasks (`.badge(4)`), then the system disclosure chevron. The badge is the standard grey list badge text, never red and never a filled circle (APP-FLOW 1.1; DESIGN anti-goals). There is no "5 tasks" text on this row; the badge is the count.

**Interactions.**
- Tap: pushes S-10.
- No leading or trailing swipe, no context menu, no rename or delete anywhere (AC-21). Long press does nothing beyond the system row highlight.
- The row never shows on a tab, the app icon or in any notification (AC-8; APP-FLOW 1.1).

**States.**
- **Hidden** when no task is expired, including first launch (AC-16, EX 3.9). The list starts with the first user bucket.
- **Shown** with a count of 1 or more (AC-24).
- **First task expires while S-07 is open** (local midnight or return from the background, AC-44, AC-45): the row is inserted at the top, cross-fade with Reduce Motion. No highlight, no announcement.
- **Count changes** while S-07 is open (expiry, extend, done, delete, undo, bucket deletion): the badge updates in place.
- **Last expired task handled** (from S-10, S-12 or an S-12 opened from another screen): the row is removed (AC-34). If an undo restores a task, the row returns at the top with its count (EX 3.9).
- **Bucket deleted** (O-4, BT UX doc): its expired tasks go too (AC-32); the badge drops, and the row is removed if that leaves Expired empty. Undoing the deletion brings the tasks and, if needed, the row back (AC-42).
- **No buckets** state (BT UX doc section 3): the row cannot appear, because deleting a bucket deletes its expired tasks.

**Accessibility.**
- One element: "Expired, 4 tasks, button" (the badge is exposed as the value "4 tasks"; "1 task" for one). No custom actions.
- The row is at least 44pt tall. At accessibility sizes the badge stays trailing; "Expired" and a number of a few digits never truncate.

---

## 4. S-10 Expired

**Purpose.** The one place where every task whose deadline passed undone is listed, to extend, edit, mark done or delete, one task at a time (AC-1, AC-4 to AC-6, AC-11, AC-13, AC-14, AC-28 to AC-30, AC-34, AC-40; US-1, US-4, US-7).

### 4.1 Layout, top to bottom
1. Navigation bar: Back ("My Buckets"); large title "Expired", collapsing to inline on scroll. No trailing items: tasks cannot be created here (APP-FLOW 1.4, EX 3.1), and there is no Edit or Select mode (no bulk actions, AC-14, EX 3.7).
2. Caption, `.subheadline`, secondary label colour, as the first non-interactive content above the list: "Tasks whose deadline has passed." (APP-FLOW S-10).
3. Inset grouped `List`, one section without a header, the rows of section 2:
   - ordered most overdue first, that is by deadline date, oldest first (AC-29). Tasks with the same deadline date: see PF-1 (section 12); until decided, Firm before Soft, then creation date, oldest first.
   - no grouping, no section index, no limit, no "Show more" (AC-29). The list scrolls.
4. Tab bar (system), "My Buckets" selected.

### 4.2 Row interactions
- **Done button** (1 tap): the task is completed and the row leaves (cross-fade with Reduce Motion). O-1 "Marked done" with "Undo" (AC-28). No "Done" entry is shown anywhere for it (EX 3.7). VoiceOver announces "Submit expenses, marked done", then the toast.
- **Leading swipe "Extend"** (system accent tint, symbol `calendar.badge.plus`): opens S-11 as a sheet for this task. Full swipe off.
- **Trailing swipe "Delete"** (symbol `trash`, neutral system tint, for example `.tint(.gray)`, no destructive role, so not red; APP-FLOW 6.2 item 1): deletes at once with no question; the row leaves; O-1 "Deleted “Submit expenses”" with "Undo" (AC-11, AC-12). Full swipe off, so a long swipe never deletes.
- **Row tap:** opens S-12 for this task.
- **Context menu** (long press), in this order: "Extend…" (opens S-11), "Edit" (opens S-12), "Mark done", "Delete" (no destructive role, not red). The context-menu preview is the row itself.
- **VoiceOver custom actions:** "Extend deadline", "Edit", "Mark done", "Delete", the same as the context menu.
- Every action is also a visible button in S-12, so none depends on a hidden gesture.
- **Not offered anywhere on S-10:** "Add to sprint" (AC-30), a bucket change (AC-40), a deadline change other than Extend (AC-40), "Delete all", "Extend all" or multi-select (AC-14), drag to reorder (EX 3.5).

### 4.3 States
- **Populated:** caption and rows. (S-10 is reachable only when the Expired row exists, so there is no empty state, EX 3.9.)
- **One row left:** as populated.
- **Many rows** (for example 60 expired at once after a long absence): one plain list, most overdue first; no summary, no header count, no message (AC-29).
- **A row leaves** after done, delete or a successful extend: cross-fade out; the others close up. VoiceOver focus moves to the next row, or to the previous one if it was the last row.
- **Last task handled** (done, delete or extend; AC-34, EX 3.9): S-10 pops to S-07 at once (system pop). The Expired row is gone. The O-1 toast, or the O-2 / O-6 bar after an extend, stays visible across the pop because it is hosted above all screens. With VoiceOver or Switch Control running the pop does not end the toast (AC-47). VoiceOver focus moves to the first row of S-07 after the toast announcement.
- **Undo while on S-10:** the task returns to its ordered position with its label and meta line, and is announced "Restored Submit expenses" (AC-12, AC-41).
- **Undo after the pop to S-07:** the Expired row returns at the top of S-07; the user stays on S-07 and is not pushed back into S-10 (EX 3.9).
- **Expired emptied while S-10 is not in front.** S-10 can be in the My Buckets stack while the user is on the My Sprint tab and acts on the last expired task in an S-12 that switched in place there (section 6.3). S-10 is then popped to S-07 in the background tab, so returning to My Buckets never shows an empty S-10.
- **Day change while open** (local midnight, return from the background, AC-44, AC-45): tasks that just expired are inserted at their ordered position (cross-fade with Reduce Motion), every label advances ("Due yesterday" becomes "Due 2 days ago"), and the S-07 badge updates. No announcement; the app posts a layout change. VoiceOver focus stays on the same row.
- **A task expires again after an earlier extension** (AC-15): it appears like any other expired task. No "again", count, history or message.
- **Edit saved in S-12:** the row shows the new title or effort in place; its position does not change (order is by deadline, which did not change) (AC-39).
- **Save error** on done, delete or undo: O-5 action variant (section 8); the row stays as it was (AC-20, EX 3.11).

### 4.4 Accessibility (screen)
- The large title has the header trait; the caption is read after it.
- Rows as section 2.
- Swipe buttons and context-menu items are at least 44pt; swipe actions are also custom actions, so no action needs a gesture.
- At accessibility sizes the list scrolls and every row wraps; nothing is truncated.
- Reduce Motion: rows leaving or arriving cross-fade; the pop is the system transition.
- Increase Contrast: all text uses system label colours; the neutral Delete tint is a system colour that adapts.

### 4.5 S-10 flow

```mermaid
flowchart TD
    MB[S-07, Expired row first, badge 4] --> EX[S-10 Expired<br/>most overdue first, Due 2 days ago]
    EX -- Done button --> MD[Row leaves<br/>O-1 Marked done]
    EX -- Trailing swipe Delete, neutral tint --> DL[Row leaves at once, no question<br/>O-1 Deleted]
    EX -- Leading swipe Extend or context Extend --> S11[S-11 Extend sheet]
    EX -- Row tap or context Edit --> S12[S-12 Expired task details]
    MD -- Undo --> BACK[Row back at its position, unchanged]
    DL -- Undo --> BACK
    S11 -- Success --> OUT[Row leaves, task back in its bucket<br/>O-2 or O-6 bar]
    MD --> LAST{Was it the last task?}
    DL --> LAST
    OUT --> LAST
    LAST -- No --> EX
    LAST -- Yes --> POP[Pop to S-07, Expired row gone<br/>toast or bar stays]
    POP -- Undo --> ROW[Expired row returns at the top of S-07]
```

---

## 5. S-11 Extend

**Purpose.** Give an expired task a new deadline counted from today, or no deadline, so it returns to its bucket as a normal task (AC-9, AC-10, AC-25 to AC-27, AC-37, AC-46; US-3, US-8).

Two presentations, same content:
- **Sheet** from S-10 (leading swipe "Extend", context "Extend…", custom action "Extend deadline"). Opens at the medium detent; grows to large when "Choose a date" is tapped; opens at large at accessibility text sizes. The content scrolls.
- **Pushed** inside S-12's NavigationStack from "Extend…" (no sheet on a sheet, APP-FLOW 1.3).

### 5.1 Layout, top to bottom
1. Navigation bar. Title "Extend deadline".
   - Sheet: leading "Cancel". No trailing item (the quick options and the Save buttons below apply the change).
   - Pushed: the system Back button ("Edit task"). No Cancel.
   - Task name: Decision DX-2 (section 11).
2. Deadline type: segmented control "Firm" | "Soft" | "Someday", starting on the task's current type, Firm or Soft (AC-27, EX 3.6).
3. Section "New deadline" (shown while Firm or Soft is selected):
   - Two quick option buttons side by side, system `.bordered` style, equal width, each at least 44pt tall, two lines each:
     - "+1 day" / "Thu 10 Jan"
     - "+1 week" / "Wed 16 Jan"
     Both count from today, never from the old deadline (AC-37). At accessibility sizes they stack vertically at full width.
   - A row button "Choose a date" with a `calendar` symbol and a disclosure indicator that turns when expanded. Tapping it expands, inline below it:
     - the system calendar (`UICalendarView`, single-date selection) on the current month, **no day selected**, days before today unavailable, no maximum (D-15 A; AC-10, AC-25, EX 3.6). The old deadline is not selected or marked.
     - a full-width button "Save", system `.borderedProminent`, disabled until the user taps a day. When a day is tapped its label reads "Save, Fri 18 Jan".
   - Section footer: "New dates count from today. Pick today or a later date." (APP-FLOW S-11; AC-10, AC-37).
4. Section shown instead of 3 while "Someday" is selected:
   - One full-width button "Save as Someday", system `.borderedProminent` (AC-26).
   - Footer: "The task goes back to Work with no deadline."
5. Nothing else. No suggested date, no "same as before", no default selection (AC-25). No undo for extending (EX 3.6).

### 5.2 Interactions
- **Change the type** (Firm or Soft): the type is applied together with the date chosen next (AC-27). It does not save on its own. Switching to Someday replaces section 3 by section 4; switching back restores section 3 as it was, including an expanded calendar and a tapped day.
- **"+1 day" or "+1 week"** (one tap, applies at once): the task gets the selected type and today + 1 day or today + 7 days. On Wed 9 Jan: Thu 10 Jan or Wed 16 Jan (AC-37).
- **"Choose a date", tap a day, "Save":** the task gets the selected type and that day. Today itself can be chosen (EX 3.6).
- **"Save as Someday":** the task gets deadline type none and no date (AC-26).
- **On success** (any of the three):
  - The task leaves Expired and returns to its original bucket with the new deadline (or none); title, effort and bucket are unchanged; it is not put into any sprint (AC-9, EX 3.6). It is a normal task again: it shows in S-08 at its ordered position and can be pulled into a sprint or suggested by planning under the normal rules.
  - Sheet: the sheet closes and the S-10 row leaves (section 4.3). Pushed: the whole S-12 sheet closes (the task is no longer expired), returning to the screen S-12 was opened from.
  - Exactly one transient bar is shown (APP-FLOW S-11; D-19 B, D-4 A):
    - O-2 Extend form, when the type is Firm or Soft, the new date is from today to the active sprint's last day, and the offer was not already ignored for this task and this date (AC-46; section 7.2);
    - otherwise O-6 (section 7.3).
  - If it was the last expired task, S-10 pops to S-07 and the bar stays (AC-34).
- **"Cancel", swipe down, or Back** (pushed): leaves with nothing changed. No question is asked, even after a day was tapped, because nothing was typed (O-7 applies to typed text only, APP-FLOW 1.3). Pushed: Back returns to S-12 with its fields as they were.
- **Unsaved title or effort edits in S-12** when an extension is applied from the pushed variant: they are saved first, then the extension is applied, as for every action in the edit sheet (APP-FLOW S-05 item 5; S-12 is the Task editor in its expired variant). If that first save fails, O-5 text variant shows, the extension is not applied, and the user stays on S-11 with the type and tapped day kept.
- An extend is an action that changes data, so it ends any undo toast held by VoiceOver or Switch Control (APP-FLOW O-1 timing).

### 5.3 States
- **Default:** current type selected; quick options visible with their dates; calendar collapsed.
- **Type changed** between Firm and Soft: as default with the other segment selected.
- **Someday selected:** "Save as Someday" and its footer.
- **Calendar expanded, no day tapped:** "Save" disabled ("Save, dimmed" for VoiceOver).
- **Day tapped:** the day is selected; "Save, Fri 18 Jan" enabled.
- **Day change while open** (local midnight, or return from the background on a later day): the quick option dates and the calendar's first available day are recomputed from the new today (APP-FLOW S-11). A tapped day that is now before today stays shown, and on "Save" the footer adds the message "Pick today or a later date." (announced); the task is unchanged and the user picks another day (AC-10). The task is still expired; its label in S-10 has advanced.
- **Save error:** O-5 (section 8). Quick option or "Save as Someday": action variant, the sheet stays open, nothing changed. "Choose a date": date variant, the tapped day and type stay selected, so "Try Again" or a second "Save" needs no re-entry (AC-20).
- **Offline:** identical (AC-17).

### 5.4 Accessibility
- Segmented control label "Deadline type", value "Firm", "Soft" or "Someday".
- Quick options: "Extend by 1 day, to Thursday 10 January", "Extend by 1 week, to Wednesday 16 January" (APP-FLOW S-11).
- "Choose a date": button with the value "collapsed" or "expanded". When expanded, VoiceOver focus moves to the calendar's month heading. Unavailable days are read as dimmed by the system.
- "Save": "Save, Friday 18 January"; disabled: "Save, dimmed". "Save as Someday": "Save with no deadline".
- The footer is read after the last control of its section.
- On success, VoiceOver announces the O-2 or O-6 text (section 7); focus returns to the S-10 row that followed the extended one, or to S-07 after a pop.
- All controls at least 44pt. At accessibility sizes the quick options stack; the sheet opens at large and scrolls.
- Reduce Motion: the calendar expands without the slide (system); the sheet detent change is the system's.

### 5.5 S-11 flow

```mermaid
flowchart TD
    A([Extend from S-10, or Extend… in S-12]) --> T[S-11, type = current type<br/>quick options from today]
    T -- Change type Firm or Soft --> T
    T -- Someday --> SM[Save as Someday]
    T -- Plus 1 day or plus 1 week --> AP[Apply type and date]
    T -- Choose a date --> CAL[Calendar, no day selected<br/>days before today unavailable]
    CAL -- Tap a day --> SV[Save enabled]
    SV -- Save --> CHK{Day still today or later?}
    CHK -- No, day changed meanwhile --> MSG[Footer: Pick today or a later date<br/>task unchanged]
    MSG --> CAL
    CHK -- Yes --> AP
    SM --> AP2[Apply no deadline]
    AP --> OK{Saved?}
    AP2 --> OK
    OK -- No --> ER[O-5, choice kept]
    ER --> T
    OK -- Yes --> BK[Task back in its bucket, not in a sprint]
    BK --> IN{Firm or Soft, date inside this sprint<br/>offer not ignored for this date?}
    IN -- Yes --> O2[O-2 Back in Work, due Thu 10 Jan, inside this sprint<br/>Add to this sprint]
    IN -- No --> O6[O-6 Back in Work, due Wed 16 Jan<br/>or Back in Work, no deadline]
    T -- Cancel, swipe down or Back --> X([Nothing changed])
```

---

## 6. S-12 Expired task details

**Purpose.** See an expired task in full, correct its title or effort while it stays in Expired, and reach every action as a visible button (AC-6, AC-39, AC-40, AC-48, AC-49; US-6).

A sheet at the large detent: the Task editor (S-05) in its expired variant (D-3 A). Validation, O-5 and O-7 behave as in S-05 (BT UX doc section 6).

### 6.1 Layout, top to bottom
1. Toolbar: leading "Cancel", trailing "Save" (confirm style). Title "Edit task", the same title as S-05 edit mode, so a sheet that switches in place does not change its title (APP-FLOW 6.2 item 7).
2. Title field: multi-line `TextField(axis: .vertical)`, `.body`, return key "Done" (saves). Not focused when the sheet opens.
3. Effort chip: bordered glass `Menu`, symbol `clock`, "2h"; menu "1h" … "9h", "10h+", current one checked. Only values 1 to 10 exist, so an effort outside 1 to 10 cannot be chosen (AC-39).
4. Read-only details (presentation: Decision DX-1, section 11), not interactive, no chevrons:
   - "Deadline": "Firm · Mon 7 Jan", and below it "Due 2 days ago" (same label rules as section 2).
   - "Bucket": "Work".
   Both show the saved values (AC-6, AC-40).
5. Actions section, full-width rows, at least 44pt tall, each with a symbol:
   - "Extend…" (`calendar.badge.plus`): pushes S-11 inside this sheet. The only way to change the deadline (AC-40, AC-49).
   - "Mark done" (`checkmark.circle`).
   - "Delete" (`trash`): neutral system tint, no destructive role, not red (APP-FLOW S-12, 6.2 item 1).
   - Not offered: "Add to sprint" (AC-30), "Send back to bucket", a bucket menu or a deadline chip (AC-40).

### 6.2 Interactions
- **Edit the title or effort, then "Save"** (or the return key): validated as in S-05; on success the sheet closes, the task stays in Expired with its deadline unchanged, and its row shows the new values (AC-39). No toast, no bar. VoiceOver focus returns to the row.
- **"Extend…":** pushes S-11 (section 5). Unsaved title or effort edits are saved first when the extension is applied (5.2).
- **"Mark done":** unsaved edits are saved first (APP-FLOW S-05 item 5); the task is completed; the sheet closes; O-1 "Marked done" over S-10, or over S-07 if it was the last task (AC-28, AC-34). Undo restores it to Expired, not done, with the saved values (AC-41).
- **"Delete":** no question; unsaved edits are saved first; the task is deleted; the sheet closes; O-1 "Deleted “Submit expenses”" over S-10, or S-07 if it was the last (AC-11). Undo restores it to Expired (AC-12).
- If saving the edits first fails, O-5 text variant shows and the action does not run.
- **"Cancel" or swipe down:** closes at once when nothing changed. With unsaved changes to the title or effort, swipe-to-dismiss is blocked and "Cancel" or the swipe shows O-7 "Discard your changes?" with "Discard Changes" (destructive) and "Keep Editing" (D-17 A). O-7 is the existing system dialog about typed text, not about the expiry, so it keeps its standard destructive style.

### 6.3 Switched in place (AC-48, AC-49; SP AC-62, BT AC-48)
Behaviour is defined in APP-FLOW S-12 "Switched in place" and is not repeated here. Detail added by this doc:
- **What changes on screen**, as one cross-fade of the changed parts only (with or without Reduce Motion the sheet itself does not move):
  - the title "Edit task", the toolbar, the title field and the effort chip stay where they are;
  - the Deadline and Bucket chips are replaced by the read-only details (6.1 item 4) with the saved deadline and bucket; an open inline deadline section collapses;
  - the action section becomes "Extend…", "Mark done", "Delete" (neutral tint).
- **Kept:** the typed title and the chosen effort, unsaved; focus and keyboard if the title field had focus (APP-FLOW). Scroll position is kept where the content above it did not change; if the collapsed deadline section was above the visible area, the sheet scrolls to keep the title field in view.
- **O-7 after the switch** compares the title and effort with their saved values only; unsaved deadline or bucket changes were dropped by the switch and do not count as changes.
- **Actions after the switch** behave as 6.2. The sheet returns to the screen it was opened from (S-02, S-08 or S-07), and toasts and bars show over that screen (APP-FLOW S-12). If that action empties Expired and S-10 is in the My Buckets stack, S-10 is popped (section 4.3).
- **Nothing announces the expiry:** no message, banner, alert or spoken announcement; VoiceOver gets a layout change only, and the read-only deadline row reads "Deadline, Firm, Monday 7 January, due yesterday" (APP-FLOW S-12).
- **An O-5 alert or O-7 dialog showing at the switch:** handled as APP-FLOW S-12.
- A new-task sheet is never affected.

```mermaid
stateDiagram-v2
    [*] --> EditSheet: S-05 edit mode open, user typing
    EditSheet --> Switched: deadline day ends, at midnight or on return
    state Switched {
        [*] --> S12: same sheet, title Edit task<br/>typed title and effort kept<br/>deadline and bucket read-only<br/>Extend…, Mark done, Delete
    }
    Switched --> Saved: Save, title and effort only, stays in Expired
    Switched --> Extend: Extend… pushed S-11
    Extend --> Back: extension applied, sheet closes, task in its bucket
    Switched --> Toast: Mark done or Delete, sheet closes, O-1
    Switched --> Discard: Cancel with changes, O-7
    Discard --> Switched: Keep Editing
    Saved --> [*]
    Back --> [*]
    Toast --> [*]
    Discard --> [*]: Discard Changes
```

### 6.4 States
- **Default** (opened from S-10): saved values; title not focused.
- **Edited, unsaved:** Save enabled; swipe-to-dismiss blocked.
- **Title empty on save:** "Add a title to save." (BT AC-7 copy). **Title over 120 on save:** "Titles can be up to 120 characters." Text kept, focus to the field (AC-39).
- **Switched in place:** 6.3.
- **Day change while open:** the "Due …" line advances; nothing else changes. A pushed S-11 recomputes as in 5.3.
- **Save error:** O-5 text variant "Your changes are still here. Try again."; the typed text and effort stay (AC-20).

### 6.5 Accessibility
- Title field label "Title"; effort chip "Effort, 2 hours", hint "Double-tap to change".
- Read-only details are static text, read "Deadline, Firm, Monday 7 January, due 2 days ago" and "Bucket, Work". They have no button trait and no hint, so they are not mistaken for controls.
- Action buttons include the title: "Extend deadline, Submit expenses", "Mark done, Submit expenses", "Delete, Submit expenses".
- Validation messages are announced and move focus to the title field.
- The sheet scrolls at accessibility sizes.

---

## 7. Transient bars after Expired actions

All three are exactly as APP-FLOW O-1, O-2 and O-6 for material, placement (one app-level overlay above every screen and sheet, just above the bottom-most bar), stacking and timing (6 seconds, or with VoiceOver or Switch Control until the next action that changes data; focus moves and screen changes, including the pop from S-10 to S-07, do not end them; AC-43, AC-47). Only the Expired copy and specifics are given here.

### 7.1 O-1 Undo toast, Expired copy (AC-11, AC-12, AC-28, AC-41, AC-42, AC-43, AC-47)
- After the done button or "Mark done": "Marked done" with "Undo". Undo puts the task back in Expired, not done, unchanged, at its ordered position (AC-41). After the toast ends it cannot be un-done (AC-28).
- After Delete: "Deleted “Submit expenses”" with "Undo". The title is never truncated; the toast wraps. Undo puts the task back in Expired with its label (AC-12).
- After deleting a bucket that has expired tasks: "Deleted “Work” and 5 tasks" (BT UX doc section 9). Undo restores the bucket and puts its expired tasks back in Expired (AC-42).
- Undo after a day change: the task is restored into Expired with its label recomputed (APP-FLOW O-1 "Day change").
- VoiceOver: the toast text and "Undo available" (APP-FLOW O-1); after Undo, "Restored Submit expenses".
- No toast for extending (EX 3.6) and none for saving an edit.

### 7.2 O-2 "Add to this sprint?" offer, Extend form (AC-46)
- Copy: "Back in Work, due Thu 10 Jan, inside this sprint." with the button "Add to this sprint" (APP-FLOW O-2).
- Shown after a Firm or Soft extension whose new date is from today to the active sprint's last day, for a task in no sprint (an extended task always is), unless the offer was already ignored for this task and this date (EX 3.6; BT AC-44). Never after "Save as Someday" or a date after the sprint's last day.
- "Add to this sprint": the task joins the active sprint; the bar goes; the S-08 row shows the badge "This sprint". VoiceOver announces "Submit expenses, added to this sprint". No undo toast (as BT UX doc section 9).
- Ignored (timed out, ended by the next data change, or swiped away): the task stays in its bucket only; the offer is not shown again for this task and date (AC-46).
- Never offered from Expired itself: the offer appears only after the task has left Expired (AC-30).
- VoiceOver: "Back in Work, due Thursday 10 January, inside this sprint. Add to this sprint, button". The button is at least 44pt.

### 7.3 O-6 Extend confirmation (owned)
- **Purpose.** Tell the user, calmly, where the extended task went, because it leaves the screen they are on (D-19 B, OP-1).
- **Layout.** One short glass bar (system glass material, system type and layout only, DESIGN rule 4 second exception), no button, no symbol, no colour. Text wraps at every size; with Reduce Transparency the opaque fallback (APP-FLOW App-wide accessibility).
- **Copy** (bucket name and date as they are; the task title is not repeated):
  - Firm or Soft: "Back in Work, due Wed 16 Jan."
  - Someday: "Back in Work, no deadline."
- **When.** After every successful extension that does not show O-2 (section 5.2).
- **Timing and placement.** As O-2: 6 seconds, or the next action that changes data; with VoiceOver or Switch Control until that action. Shown above any live undo toasts and never replaces one. It stays visible across the pop to S-07.
- **Interactions.** None needed. A swipe down on the bar dismisses it early (as O-2). Tapping it does nothing.
- **Accessibility.** Announced once when shown (normal priority), same text. It is a static text element, reachable by swiping, with no button trait. Reduce Motion: fades in and out.
- **States.** Shown; dismissed. No error state (it appears only after a successful save).

---

## 8. Errors (O-5 variants used here; AC-20, EX 3.11)

All use APP-FLOW O-5: title "Couldn't save", buttons "Try Again" and "OK". "OK" closes the alert and leaves the screen as it was; "Try Again" repeats the same action with the same input. Nothing in these alerts mentions a deadline or expiry.

| Where | What failed | Message | After the alert |
|---|---|---|---|
| S-10, S-12 | Done, delete, undo | "Nothing was changed. Try again." | Task unchanged, still in Expired |
| S-11 | "+1 day", "+1 week", "Save as Someday" | "Nothing was changed. Try again." | Sheet stays open, type kept |
| S-11 | "Choose a date" then "Save" | "Your date is still selected. Try again." | Tapped day and type kept, no re-entry (AC-20) |
| S-12 | Save of title or effort, or the save before an action | "Your changes are still here. Try again." | Typed text and effort kept |
| Any screen | The automatic move of tasks into Expired at a date evaluation | "Some tasks couldn't be updated for today. Try again." | The tasks stay where they were; the next evaluation (launch, return, midnight) tries again |

The last row is the only save-failure alert the user did not start. It is one alert per evaluation, however many tasks failed, and its copy is about saving, not about any task having expired (DESIGN rule 5; APP-FLOW 1.3 allows save-failure alerts). It does not switch an open edit sheet, because the task did not move.

---

## 9. Expired parts of other screens (referenced)

| Screen | Expired behaviour | Defined in |
|---|---|---|
| S-02 My Sprint | A task that expires leaves This sprint or Next sprint silently, cross-fade with Reduce Motion; it is not marked done and not carried (AC-23, SP AC-36) | Sprints UX doc 3.6 |
| S-03a Sprint check | Expired tasks are not listed; a row that expires while open leaves silently (AC-23) | Check UX doc 2.2, 2.5 |
| S-03b Sprint planning | Expired tasks are never suggested; a suggestion that expires while open leaves (PL AC-26) | Planning UX doc 4.4, 4.6 |
| S-04 Add tasks picker | Expired tasks are not listed; empty states "Nothing to add. Tasks in Expired need a new deadline first." and "Nothing to add. Your open tasks are already in a sprint or in Expired." (AC-30) | Sprints UX doc 4.3; APP-FLOW S-04 |
| S-05 Task editor | Days before today unavailable; past date caught on save, so no task starts in Expired (AC-35); edit sheet switches in place to S-12 (AC-48) | BT UX doc section 6; section 6.3 here |
| S-07 rest of list | Bucket row counts exclude expired tasks | BT UX doc section 3 |
| S-08 Bucket detail | Expired tasks of the bucket are not listed; a task that expires while open leaves silently; empty state says nothing about them (AC-31) | BT UX doc section 4 |
| S-09 Bucket name | "“Expired” is used by the app. Pick another name." | BT UX doc section 5 |
| O-4 Delete bucket | Count includes the bucket's expired tasks ("2 in Expired") (AC-32) | BT UX doc section 9 |

---

## 10. Time and open screens

How Expired screens react to a date evaluation: launch, return from the background (also across several midnights) and local midnight with the app open (AC-1, AC-7, AC-44, AC-45; APP-FLOW Global states). No evaluation shows a message, banner, alert or announcement.

| Screen open | At evaluation |
|---|---|
| S-07 | Expired row inserted, updated or unchanged; badge recounted; bucket counts update |
| S-10 | Newly expired tasks inserted in order; all labels recomputed from today |
| S-11 | Quick option dates and the calendar limit recomputed; a tapped day now in the past is caught on Save (5.3) |
| S-12 | The "Due …" line recomputed |
| S-05 edit, task just expired | Switches in place to S-12 (6.3) |
| S-02, S-03a, S-03b, S-04, S-08 | The expired task leaves (section 9) |

A device clock or time zone change is evaluated against the new today, but never returns a task from Expired (AC-33). Labels follow section 2 item 3 in that case.

---

## 11. Decisions for the product owner

Undecided by APP-FLOW.md and the FSD. Neither option changes FSD behaviour. No option is picked.

**DX-1. How S-12 shows the read-only deadline and bucket.**
- A. As two plain labelled rows below the effort chip (`LabeledContent`: "Deadline" / "Firm · Mon 7 Jan" with "Due 2 days ago"; "Bucket" / "Work"), with the chip row holding only the effort chip.
  - Pro: clearly not controls; room for the "Due …" line; reads naturally with VoiceOver; no dimmed controls.
  - Con: the layout differs from S-05, so a sheet that switches in place visibly rearranges the area below the effort chip.
- B. In the same chip row as S-05, as chips drawn non-interactive (same capsule, no menu, `.disabled`), with the "Due …" line under the row.
  - Pro: the switch in place changes almost nothing visually; the editor looks the same in every variant.
  - Con: disabled chips look dimmed and may read as "unavailable for now" rather than "fixed"; a 44pt capsule that does nothing invites taps; VoiceOver reads "dimmed".

**DX-2. Whether S-11 names the task it is extending.**
- A. No task name, as APP-FLOW S-11 lists the content (title "Extend deadline", then the type control).
  - Pro: the shortest sheet; the medium detent shows everything with no scrolling; the user just swiped that row.
  - Con: opened from a swipe or the context menu, with S-10 covered at large detents or by VoiceOver users, it is not stated which task is being changed.
- B. A first, non-interactive line under the navigation title: the task title and its old date, "Submit expenses · was due Mon 7 Jan" (`.subheadline`, secondary; title never truncated). In the pushed variant inside S-12 the line is left out, because the task is already on screen.
  - Pro: always clear which task changes; VoiceOver reads it first.
  - Con: one more line, which with a long title can push the quick options below the medium detent; "was due" adds a past-tense reference to the missed date.

---

## 12. Proposed FSD changes

Not applied here; the screens follow the FSD as written until decided.

- **PF-1. Order of expired tasks with the same deadline date.** EX 3.5 and AC-29 say "most overdue first" but give no tie-break for tasks due on the same day. Proposal: "Tasks due on the same date are listed Firm before Soft, then by creation date, oldest first", the rule the check and planning already use (SC AC-32, PL AC-22; Check UX doc PF-3). Until decided, S-10 uses it.
- **PF-2. Undo of a task action after the task's bucket was deleted.** Without assistive technology, a "Marked done" or "Deleted “…”" toast for an expired task can still be live when the user deletes that task's bucket (a later action never ends an earlier window, BT AC-32). Undo would then restore an expired task whose original bucket no longer exists, which EX 3.6 rules out ("The original bucket always exists"). The FSD does not define this. Proposal: "When a bucket is deleted, any live undo toast for a task of that bucket ends; the task stays done or deleted. Undoing the bucket deletion does not restore it." This touches the BT FSD too (it applies to any task of the bucket). Until decided, this document assumes the proposal.
- **PF-3. The overdue label after a clock or time zone change.** EX 3.4 says the label counts whole days since the deadline date; after the clock is moved back (AC-33) that count can be 0 or negative while the task stays in Expired. Proposal: "When today is on or before the deadline date of an expired task, the label shows the deadline date ('Due Mon 7 Jan') instead of a count." Until decided, section 2 uses it.
- Related, not repeated: the carried count of a task that expired while in a sprint is raised in the Check UX doc as its PF-2.

---

## 13. AC coverage

| AC | Covered by |
|---|---|
| AC-1 | Section 10 (date evaluation); S-10 lists the task |
| AC-2 | Section 10; S-10 lists Firm and Soft tasks only, never Someday |
| AC-3 | Section 10; done tasks never appear in S-10 |
| AC-4 | S-10 contents (4.1): only tasks whose deadline day has ended |
| AC-5 | Section 2 item 3 label "Due 2 days ago", text only, no colour change |
| AC-6 | Section 2 meta line; S-12 read-only details |
| AC-7 | Section 10, launch and return from the background |
| AC-8 | S-07 Expired row: no notification, tab or icon badge; section 10 no message |
| AC-9 | S-11 5.2 on success: back in the original bucket, title, effort and bucket unchanged; O-2 / O-6 name the bucket |
| AC-10 | S-11 calendar limit, footer "Pick today or a later date."; 5.3 day change caught on Save |
| AC-11 | S-10 trailing swipe / context "Delete", S-12 "Delete": no question; O-1 |
| AC-12 | O-1 "Deleted “…”" Undo → S-10 (7.1) |
| AC-13 | S-10 and S-11: no automatic action, no suggested date; section 10 |
| AC-14 | S-10 4.2: one task per action, no multi-select or bulk action |
| AC-15 | S-10 4.3 "A task expires again" |
| AC-16 | S-07 Expired row "Hidden" state |
| AC-17 | S-11 5.3 offline; global (no network anywhere) |
| AC-18 | Global: no permission is ever requested; S-07 row and S-10 work |
| AC-19 | Global persistence: S-10, S-07 row and buckets reflect earlier actions after relaunch |
| AC-20 | Section 8: O-5 variants, task unchanged, date kept in S-11 |
| AC-21 | S-07 Expired row: no swipe, context menu, rename or delete |
| AC-22 | Section 2: text label only, no colour anywhere on Expired rows |
| AC-23 | Section 9 (S-02, S-03a); S-10 lists it; not marked done |
| AC-24 | S-07 Expired row badge |
| AC-25 | S-11 "+1 day", "+1 week", "Choose a date" with no day selected; no suggested date |
| AC-26 | S-11 "Someday" → "Save as Someday"; O-6 "Back in Work, no deadline." |
| AC-27 | S-11 type control applied with the date |
| AC-28 | S-10 done button, S-12 "Mark done" → O-1 "Marked done"; no Done entry |
| AC-29 | S-10 4.1 ordering, no limit; 4.3 many rows |
| AC-30 | S-10 and S-12 offer no "Add to sprint"; O-2 only after the task left Expired; section 9 S-04 |
| AC-31 | Section 9 (S-08, BT UX doc) |
| AC-32 | Section 9 (O-4, BT UX doc); S-07 row after bucket deletion |
| AC-33 | Section 10; section 2 item 3 label after a clock change (PF-3) |
| AC-34 | S-10 4.3 "Last task handled"; S-07 row removed |
| AC-35 | Section 9 (S-05 calendar, BT UX doc) |
| AC-36 | Section 2 item 3 "Due yesterday" from the next day; section 10 |
| AC-37 | S-11 quick options from today: Thu 10 Jan, Wed 16 Jan on Wed 9 Jan |
| AC-38 | S-07 Expired row first, user buckets after in creation order |
| AC-39 | S-12 6.2 Save: stays in Expired, deadline unchanged; effort menu 1–10; title messages |
| AC-40 | S-12 read-only deadline and bucket, only "Extend…"; S-10 4.2 not offered |
| AC-41 | O-1 "Marked done" Undo → Expired, not done (7.1) |
| AC-42 | O-1 after bucket deletion (7.1); S-07 Expired row returns |
| AC-43 | Section 7 timing (APP-FLOW O-1) for toasts from S-10 and S-12 |
| AC-44 | Section 10 midnight; S-07 row, S-10 states; section 9 S-02 |
| AC-45 | Section 10 return across midnights |
| AC-46 | S-11 5.2 → O-2 Extend form (7.2), not shown again for the same task and date |
| AC-47 | Section 7 timing; S-10 4.3 pop keeps the toast |
| AC-48 | S-12 6.3 Switched in place, typed text kept; APP-FLOW S-12 |
| AC-49 | S-12 6.3 and 6.1: deadline read-only, changed only through "Extend…" (S-11) |

All 49 EX ACs are covered. AC-31, AC-32 and AC-35 are covered by screens of the BT UX doc; AC-23 partly by the Sprints and Check UX docs.
