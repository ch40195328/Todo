# UX: Expired Bucket

Status: Draft

Inputs (all verified "Status: Approved"): `docs/fsd/expired-bucket.md` (EX, AC-1 to AC-52), the other FSDs, `docs/design/ux/APP-FLOW.md`, `docs/design/DESIGN.md`, `docs/DECISIONS.md` (entries of 2026-12-28, including "UX specs: choices", "FSD changes from the UX specs and TSDs" and "Technical points accepted"). For consistency of shared screens (all Draft): `docs/design/ux/buckets-and-tasks.md` ("BT UX doc"), `docs/design/ux/sprints.md` ("Sprints UX doc"), `docs/design/ux/sprint-planning.md` ("Planning UX doc"), `docs/design/ux/sprint-check.md` ("Check UX doc").

APP-FLOW.md is law for navigation, screen IDs, presentation rules, decided options and the copy it already defines. This document adds per-screen detail and reopens nothing. AC IDs without a prefix are EX ACs. Other FSDs keep their prefix (BT, SP, PL, SC).

**Neutral rule (DESIGN rule 5), everywhere below.** Expired tasks are worded neutrally in plain text ("Due 2 days ago"). No red anywhere on Expired screens (including Delete), no colour change on rows, no banner, no alert, modal or spoken announcement about a task having expired. The only alerts here are save failures (section 8); the only sheets are ones the user opens, plus the edit sheet that switches in place (6.3).

**Example data.** As the Sprints UX doc: sprint 1 runs Sun 30 Dec to Sat 12 Jan; today is **Wed 9 Jan** (day 11) unless stated, as in AC-37; the next sprint runs Sun 13 Jan to Sat 26 Jan. Buckets "Inbox", "Work", "Home". Expired on Wed 9 Jan, in S-10 order (AC-29):
1. "Renew car tax": 1h, Firm, due Thu 3 Jan, Home. "Due 6 days ago".
2. "Submit expenses": 2h, Firm, due Mon 7 Jan, Work. "Due 2 days ago".
3. "Draft report": 5h, Soft, due Mon 7 Jan, Work. It was in This sprint (Sprints UX doc example) and left it on Tue 8 Jan (AC-23). "Due 2 days ago".
4. "Return library books": 1h, Soft, due Tue 8 Jan, Home. "Due yesterday".

The Check and Planning UX docs use a later "today" (Fri 11 Jan) with their own tasks, none expired. Dates use the device locale's format.

---

## 1. Screens and overlays covered

| ID | Name | Ownership |
|---|---|---|
| S-07 Expired row | The Expired row in My Buckets | Owned. Rest of S-07: BT UX doc 3 |
| S-10 | Expired | Owned |
| S-11 | Extend (sheet, and the variant pushed inside S-12) | Owned |
| S-12 | Expired task details (sheet), incl. "Switched in place" | Owned. S-05 side of the switch: BT UX doc 6 and 8 |
| O-1 | Undo toast, Expired copy | Shared; placement, stacking, timing as APP-FLOW O-1 |
| O-2 | "Add to this sprint?", Extend form | Shared; editor form: BT UX doc 9 |
| O-5 | Save error alert, Expired variants, incl. the failed move into Expired | Shared |
| O-6 | Extend confirmation | Owned |
| O-7 | Discard typed text, in S-12 | Shared; copy as APP-FLOW O-7 |

Expired parts of other screens are referenced only (section 9).

---

## 2. Shared Expired task row (S-10)

**Purpose.** One expired task with everything needed to decide on it at a glance (AC-5, AC-6, AC-22; US-2, US-6).

**Layout, leading to trailing, top to bottom.**
1. Done button: system `circle`, 44 × 44pt target, label "Mark done, Submit expenses" (same control as APP-FLOW S-02).
2. Title, `.body`, wraps fully, never truncated (DESIGN rule 6).
3. Overdue label, `.subheadline`, secondary label colour, plain text (AC-5, AC-22, AC-36, AC-51):
   - day count 1: "Due yesterday";
   - 2 or more: "Due 2 days ago", "Due 45 days ago", "Due 400 days ago". Whole days only, never weeks or months;
   - day count 0 or negative (only after the clock or time zone was set back, AC-33, AC-51): the date, "Due Mon 7 Jan". The task stays in Expired. Never "Due today", "Due in 1 day" or a negative number.
4. Meta line, `.subheadline`, secondary, joined with " · ": effort ("1h" … "9h", "10h+"), "Firm" or "Soft", the deadline date that passed, "from" plus the original bucket name (AC-6): "2h · Firm · Mon 7 Jan · from Work".
5. Nothing else: no sprint badge, no carried marker (an expired task is in no sprint and its count is 0, section 9), no symbol, colour, tint, bold or strike-through.

Label and meta line use the same font and colour as meta lines elsewhere; expired rows differ by text only (AC-22).

**Accessibility.** One element: "Submit expenses. Due 2 days ago. 2 hours, Firm, deadline Monday 7 January, from Work." ("10 hours or more" for 10h+; after a clock change "Due Monday 7 January"). The done button is separate. Custom actions in order: "Extend deadline", "Edit", "Mark done", "Delete". At accessibility sizes all lines wrap; the done button aligns with the first title line.

---

## 3. S-07 My Buckets, the Expired row

**Purpose.** The one in-app signal that tasks have expired, and the way into S-10 (AC-8, AC-16, AC-21, AC-24, AC-38; US-5).

**Layout.** First row of the S-07 list, before user buckets in creation order (AC-38): "Expired" (`.body`, primary, no symbol); trailing the system list badge with the count (`.badge(4)`, standard grey text, never red, never a filled circle), then the disclosure chevron. The badge is the count; no "4 tasks" text.

**Interactions.** Tap pushes S-10. No swipe, no context menu, no rename or delete anywhere (AC-21). No tab badge, app icon badge or notification (AC-8).

**States.**
- **Hidden** when nothing is expired, including first launch (AC-16).
- **Shown** with a count of 1 or more (AC-24).
- **First task expires while S-07 is open** (midnight or return, AC-44, AC-45): row inserted at the top (cross-fade with Reduce Motion). No highlight or announcement.
- **Count changes** (expiry, extend, done, delete, undo, bucket deletion): badge updates in place.
- **Last expired task handled** anywhere: row removed (AC-34); an undo brings it back at the top with its count.
- **Bucket deleted** (O-4, BT UX doc 9): its expired tasks go with it (AC-32); the badge drops or the row goes. Any undo toast still showing for one of that bucket's tasks ends at once; only the bucket toast remains (AC-50). Undoing the bucket deletion restores the bucket and its expired tasks, and the row if needed (AC-42); a task already deleted or marked done before the bucket deletion is not brought back.
- **No buckets** (BT UX doc 3): the row cannot appear.

**Accessibility.** One element: "Expired, 4 tasks, button" ("1 task"). At least 44pt tall; nothing truncates at accessibility sizes.

---

## 4. S-10 Expired

**Purpose.** The one place listing every task whose deadline passed undone, to extend, edit, mark done or delete, one task at a time (AC-1, AC-4, AC-11, AC-13, AC-14, AC-28 to AC-30, AC-34, AC-40; US-1, US-4, US-7).

### 4.1 Layout, top to bottom
1. Navigation bar: Back ("My Buckets"); large title "Expired", inline on scroll. No trailing items: no creating tasks here, no Edit or Select mode (AC-14).
2. Caption, `.subheadline`, secondary: "Tasks whose deadline has passed."
3. Inset grouped `List`, one section without header, rows of section 2, ordered (AC-29): deadline date, oldest first (most overdue first); on the same date Firm before Soft; then oldest created first. No grouping, index, limit or "Show more".
4. Tab bar, "My Buckets" selected.

No effort totals appear on any Expired screen (DS-4 applies only where totals are shown, section 9).

### 4.2 Row interactions
- **Done button:** task completed, row leaves; O-1 "Marked done" with "Undo" (AC-28). No "Done" entry anywhere.
- **Leading swipe "Extend"** (accent tint, `calendar.badge.plus`): opens S-11 as a sheet. No full swipe.
- **Trailing swipe "Delete"** (`trash`, neutral tint such as `.tint(.gray)`, no destructive role, not red): deletes at once, no question; O-1 "Deleted “Submit expenses”" with "Undo" (AC-11, AC-12). No full swipe.
- **Row tap:** opens S-12.
- **Context menu:** "Extend…", "Edit", "Mark done", "Delete" (not red). Same set as the VoiceOver custom actions; every action is also a visible button in S-12.
- **Not offered:** "Add to sprint" (AC-30), bucket change or any deadline change other than Extend (AC-40), bulk actions or multi-select (AC-14), reordering.

### 4.3 States
- **Populated:** caption and rows. No empty state: S-10 is reachable only while the Expired row exists.
- **Many rows** (for example 60 after a long absence): one plain list, no summary or count header (AC-29).
- **A row leaves** (done, delete, extend): cross-fade; others close up; VoiceOver focus to the next row, or the previous if it was last.
- **Last task handled** (AC-34): S-10 pops to S-07 at once; the Expired row is gone. The toast or bar is hosted above all screens and stays across the pop; with VoiceOver or Switch Control the pop does not end it (AC-47).
- **Undo on S-10:** the task returns to its ordered place, announced "Restored Submit expenses" (AC-12, AC-41). **Undo after the pop:** the Expired row returns; the user stays on S-07.
- **Expired emptied while S-10 is not in front** (action in an S-12 opened on another tab, 6.3): S-10 is popped in the background, so My Buckets never shows an empty S-10.
- **Day change while open** (AC-44, AC-45): newly expired tasks are inserted in order, labels advance, the badge updates. No announcement; layout change only; focus stays on its row.
- **Expires again after an extension** (AC-15): appears like any other; no "again", count or message.
- **Edit saved in S-12:** new title or effort shown in place; position unchanged unless the creation-date tie-break is affected (it is not: edits never change it) (AC-39).
- **Save error** on done, delete or undo: O-5 (section 8); the row stays (AC-20).

### 4.4 Accessibility
Large title has the header trait; caption read after it. Swipe and menu items at least 44pt and available as custom actions. Rows wrap at accessibility sizes. Reduce Motion: cross-fades; the pop is the system transition. Increase Contrast: system label colours throughout.

```mermaid
flowchart TD
    MB[S-07, Expired row first, badge 4] --> EX[S-10 Expired<br/>most overdue first, Firm first on a date]
    EX -- Done button --> MD[Row leaves, O-1 Marked done]
    EX -- Swipe Delete, neutral tint --> DL[Row leaves, no question<br/>O-1 Deleted]
    EX -- Swipe or context Extend --> S11[S-11 Extend sheet]
    EX -- Row tap or Edit --> S12[S-12 Expired task details]
    MD -- Undo --> BACK[Row back at its position]
    DL -- Undo --> BACK
    S11 -- Success --> OUT[Row leaves, task back in its bucket<br/>O-2 or O-6 bar]
    MD --> LAST{Last task?}
    DL --> LAST
    OUT --> LAST
    LAST -- No --> EX
    LAST -- Yes --> POP[Pop to S-07, Expired row gone<br/>toast or bar stays]
    POP -- Undo --> ROW[Expired row returns]
```

---

## 5. S-11 Extend

**Purpose.** Give an expired task a new deadline counted from today, or no deadline, so it returns to its bucket as a normal task (AC-9, AC-10, AC-13, AC-25 to AC-27, AC-37, AC-46, AC-49; US-3, US-8).

Two presentations, same content:
- **Sheet** from S-10 (swipe, context "Extend…", custom action). Medium detent; large when "Choose a date" is tapped or at accessibility sizes. Scrolls.
- **Pushed** inside S-12's NavigationStack from "Extend…" (no sheet on a sheet).

### 5.1 Layout, top to bottom
1. Navigation bar, title "Extend deadline". Sheet: leading "Cancel", no trailing item. Pushed: system Back ("Edit task").
2. Task line (DX-2), sheet only: "Submit expenses · was due Mon 7 Jan", `.subheadline`, secondary, non-interactive, title wraps and is never truncated. Left out in the pushed variant, where the task is already on screen.
3. Deadline type: segmented "Firm" | "Soft" | "Someday", starting on the task's type (AC-27).
4. Section "New deadline" (Firm or Soft selected):
   - Two `.bordered` quick options, equal width, at least 44pt, two lines: "+1 day" / "Thu 10 Jan" and "+1 week" / "Wed 16 Jan", counted from today (AC-37). Stacked full width at accessibility sizes.
   - Row button "Choose a date" (`calendar`, disclosure that turns). Expands inline: system calendar (`UICalendarView`, single date) on the current month, **no day selected**, days before today unavailable, no maximum (AC-10, AC-25); the old deadline is not marked. Below it a full-width `.borderedProminent` "Save", disabled until a day is tapped, then "Save, Fri 18 Jan".
   - Footer: "New dates count from today. Pick today or a later date."
5. Instead of 4 when "Someday" is selected: full-width `.borderedProminent` "Save as Someday" (AC-26); footer "The task goes back to Work with no deadline."
6. Nothing else: no suggested or default date (AC-13, AC-25), no undo for extending.

### 5.2 Interactions
- **Change the type** (Firm or Soft): applied with the date chosen next, never on its own (AC-27). Someday swaps 4 for 5; switching back restores 4 as it was.
- **"+1 day" / "+1 week"** (one tap, applies at once): selected type and today + 1 or + 7 days (AC-37).
- **"Choose a date", tap a day, "Save":** selected type and that day; today allowed.
- **"Save as Someday":** no deadline type, no date (AC-26).
- **On success:** the task leaves Expired and returns to its original bucket with the new deadline or none; title, effort and bucket unchanged; not put in a sprint (AC-9). It is a normal task again (S-08, pull-in and planning rules apply). Sheet: closes and the S-10 row leaves. Pushed: the whole S-12 sheet closes. Exactly one bar shows:
  - O-2 Extend form when the type is Firm or Soft, the new date is from today to the active sprint's last day, and the offer was not already ignored for this task and date (AC-46; 7.2);
  - otherwise O-6 (7.3).
  If it was the last expired task, S-10 pops and the bar stays (AC-34).
- **"Cancel", swipe down or Back:** nothing changed, no question (nothing was typed).
- **Pushed with unsaved title or effort edits in S-12:** they are saved first (trimmed, validated as 6.2), then the extension is applied. If that save fails or validation fails, the extension is not applied and the user returns to S-12 with the message or O-5; the type and tapped day are kept in S-11.
- Extending is a data change, so it ends undo toasts held open by VoiceOver or Switch Control (APP-FLOW O-1).

### 5.3 States
- **Default:** current type; quick options with dates; calendar collapsed.
- **Someday selected:** "Save as Someday" and its footer.
- **Calendar expanded, no day:** "Save" disabled ("Save, dimmed").
- **Day tapped:** selected; "Save, Fri 18 Jan" enabled.
- **Day change while open:** quick option dates and the first available day recompute from the new today. A tapped day now before today stays shown; on "Save" the footer shows "Pick today or a later date." (announced) and the task is unchanged (AC-10).
- **Save error:** O-5 (section 8); choices kept, no re-entry (AC-20).
- **Offline:** identical (AC-17).

### 5.4 Accessibility
- The task line is read first after the title: "Extending Submit expenses, was due Monday 7 January."
- Segmented control "Deadline type", value "Firm", "Soft" or "Someday".
- Quick options: "Extend by 1 day, to Thursday 10 January", "Extend by 1 week, to Wednesday 16 January".
- "Choose a date": value "collapsed" / "expanded"; expanding moves focus to the month heading.
- "Save, Friday 18 January" / "Save, dimmed"; "Save as Someday" reads "Save with no deadline".
- On success the O-2 or O-6 text is announced; focus goes to the next S-10 row, or S-07 after a pop.
- All controls at least 44pt; Reduce Motion uses the system's non-sliding expansion.

```mermaid
flowchart TD
    A([Extend from S-10, or Extend… in S-12]) --> T[S-11: task line, type = current<br/>quick options from today]
    T -- Someday --> SM[Save as Someday]
    T -- Plus 1 day or plus 1 week --> AP[Apply type and date]
    T -- Choose a date --> CAL[Calendar, no day selected<br/>days before today unavailable]
    CAL -- Tap a day, Save --> CHK{Day still today or later?}
    CHK -- No --> MSG[Footer: Pick today or a later date] --> CAL
    CHK -- Yes --> AP
    SM --> AP
    AP --> OK{Saved?}
    OK -- No --> ER[O-5, choice kept] --> T
    OK -- Yes --> IN{Firm or Soft, inside this sprint,<br/>offer not ignored for this date?}
    IN -- Yes --> O2[O-2 Back in Work, due Thu 10 Jan, inside this sprint]
    IN -- No --> O6[O-6 Back in Work, due Wed 16 Jan / no deadline]
    T -- Cancel, swipe down or Back --> X([Nothing changed])
```

---

## 6. S-12 Expired task details

**Purpose.** See an expired task in full, correct its title or effort while it stays in Expired, and reach every action as a visible button (AC-6, AC-39, AC-40, AC-48, AC-49; US-6). A large-detent sheet: the Task editor (S-05) in its expired variant. Validation, O-5 and O-7 as BT UX doc 6.

### 6.1 Layout, top to bottom
1. Toolbar: leading "Cancel", trailing "Save". Title "Edit task" (same as S-05 edit, so a switch in place keeps the title).
2. Title field: multi-line, `.body`, return key "Done" (saves). Not focused on open.
3. Effort chip: bordered glass `Menu`, `clock`, "2h"; "1h" … "9h", "10h+", current checked. Only 1 to 10 exist (AC-39). The chip row holds only this chip.
4. Read-only details (DX-1), plain labelled rows (`LabeledContent`), no chevrons, not interactive, showing saved values (AC-6, AC-40):
   - "Deadline": "Firm · Mon 7 Jan", with "Due 2 days ago" below (label rules of section 2);
   - "Bucket": "Work".
5. Actions, full-width rows, at least 44pt, each with a symbol: "Extend…" (`calendar.badge.plus`, pushes S-11; the only way to change the deadline, AC-40, AC-49), "Mark done" (`checkmark.circle`), "Delete" (`trash`, neutral tint, not red). Not offered: "Add to sprint" (AC-30), "Send back to bucket", a bucket menu or a deadline chip (AC-40).

### 6.2 Interactions
- **Edit title or effort, "Save"** (or return key). The title is trimmed of leading and trailing spaces and line breaks before checks and saving ("  Submit expenses " saves as "Submit expenses"). Empty or only spaces: "Add a title to save." Over 120 characters after trimming: "Titles can be up to 120 characters." In both cases the text stays as typed and focus returns to the field (AC-39). On success the sheet closes; the task stays in Expired, deadline unchanged, row shows the new values. No toast, no bar.
- **"Extend…":** pushes S-11 (5.2 for unsaved edits).
- **"Mark done" / "Delete":** unsaved edits are saved first (failing validation or save stops the action); then the task is completed or deleted with no question; the sheet closes; O-1 "Marked done" or "Deleted “Submit expenses”" over the screen below, or S-07 if it was the last (AC-11, AC-28, AC-34). Undo restores it to Expired, not done, with the saved values (AC-12, AC-41).
- **"Cancel" or swipe down:** closes at once when nothing changed. With unsaved title or effort changes, swipe is blocked and O-7 "Discard your changes?" shows with "Discard Changes" (destructive, the standard system dialog about typed text) and "Keep Editing".

### 6.3 Switched in place (AC-48, AC-49; BT AC-48, SP AC-62)
Behaviour as APP-FLOW S-12. Added detail:
- One cross-fade of the changed parts only; the sheet does not move. Title, toolbar, title field and effort chip stay. The Deadline and Bucket chips and any open deadline section are replaced by the labelled rows of 6.1 item 4 (DX-1), with the saved deadline and bucket. The actions become "Extend…", "Mark done", "Delete".
- **Kept:** typed title and chosen effort, unsaved; focus and keyboard if the title field had them. If the replaced area was above the visible area, the sheet scrolls to keep the title field in view.
- **O-7 after the switch** compares title and effort with saved values only; dropped deadline or bucket edits do not count.
- **Actions after the switch** as 6.2; toasts and bars show over the screen it was opened from (S-02, S-08 or S-07). If Expired becomes empty and S-10 is in the My Buckets stack, S-10 is popped (4.3).
- **No announcement:** layout change only; the Deadline row reads "Deadline, Firm, Monday 7 January, due yesterday".
- An O-5 or O-7 showing at the switch: as APP-FLOW S-12. A new-task sheet is never affected.

### 6.4 States
- **Default:** saved values; title not focused.
- **Edited, unsaved:** Save enabled; swipe blocked.
- **Validation message:** 6.2 copy, announced, focus to the title field.
- **Switched in place:** 6.3.
- **Day change while open:** the "Due …" line advances (or shows the date after a clock set back, section 2); a pushed S-11 recomputes (5.3).
- **Save error:** O-5 "Your changes are still here. Try again."; text and effort kept (AC-20).

### 6.5 Accessibility
Title field "Title"; effort chip "Effort, 2 hours", hint "Double-tap to change". Labelled rows are static text with no button trait or hint: "Deadline, Firm, Monday 7 January, due 2 days ago", "Bucket, Work". Actions include the title: "Extend deadline, Submit expenses", "Mark done, Submit expenses", "Delete, Submit expenses". The sheet scrolls at accessibility sizes.

---

## 7. Transient bars after Expired actions

Material, placement (one app-level overlay above every screen and sheet), stacking and timing exactly as APP-FLOW O-1, O-2, O-6: 6 seconds, or with VoiceOver or Switch Control until the next data change; focus moves and screen changes, including the pop to S-07, do not end them (AC-43, AC-47).

### 7.1 O-1 Undo toast, Expired copy (AC-11, AC-12, AC-28, AC-41 to AC-43, AC-47, AC-50)
- Done: "Marked done" / "Undo". Undo puts the task back in Expired, not done, unchanged (AC-41). After the toast ends it cannot be un-done (AC-28).
- Delete: "Deleted “Submit expenses”" / "Undo"; the title wraps, never truncated. Undo restores it to Expired with its label (AC-12).
- Bucket deleted: "Deleted “Work” and 5 tasks" (BT UX doc 9). Any toast still showing for a task of that bucket leaves at once without its own announcement (AC-50). Undo restores the bucket and its expired tasks to Expired (AC-42).
- Undo after a day change: restored with the label recomputed.
- VoiceOver: toast text and "Undo available"; after Undo "Restored Submit expenses".
- No toast for extending or for saving an edit.

### 7.2 O-2 "Add to this sprint?", Extend form (AC-46)
- "Back in Work, due Thu 10 Jan, inside this sprint." with "Add to this sprint".
- Shown only after a Firm or Soft extension to a date from today to the active sprint's last day, unless ignored before for this task and date. Never after "Save as Someday" or a later date. Never on Expired itself (AC-30).
- Tap: the task joins the active sprint; the S-08 row shows "This sprint"; announced "Submit expenses, added to this sprint". No undo toast.
- Ignored (timeout, next data change, swipe away): the task stays in its bucket; not shown again for this task and date.
- VoiceOver: "Back in Work, due Thursday 10 January, inside this sprint. Add to this sprint, button". Button at least 44pt.

### 7.3 O-6 Extend confirmation (owned)
- **Purpose.** Calmly say where the extended task went, since it leaves the screen.
- **Layout.** One short glass bar, system type, no button, symbol or colour; wraps at every size; opaque with Reduce Transparency.
- **Copy:** "Back in Work, due Wed 16 Jan." / "Back in Work, no deadline."
- **When:** every successful extension that does not show O-2. Timing as O-2; above live undo toasts, never replacing one; stays across the pop.
- **Interactions:** swipe down dismisses early; tap does nothing.
- **Accessibility:** announced once; static text, no button trait. Reduce Motion: fades.
- **States:** shown, dismissed. No error state.

---

## 8. Errors (O-5; AC-20, AC-52)

Title "Couldn't save", buttons "Try Again" (repeats the same action with the same input) and "OK" (closes, screen as it was). Nothing mentions a deadline or expiry.

| Where | What failed | Message | After the alert |
|---|---|---|---|
| S-10, S-12 | Done, delete, undo | "Nothing was changed. Try again." | Task unchanged, still in Expired |
| S-11 | "+1 day", "+1 week", "Save as Someday" | "Nothing was changed. Try again." | Sheet stays open, type kept |
| S-11 | "Choose a date" then "Save" | "Your date is still selected. Try again." | Day and type kept, no re-entry |
| S-12 | Save of title or effort, or the save before an action | "Your changes are still here. Try again." | Text and effort kept |
| Any screen | The automatic move of tasks into Expired at a date evaluation | "Some tasks couldn't be updated for today. Try again." | Tasks stay where they were, nothing lost; "Try Again" re-runs the evaluation; "OK" closes and the next evaluation (launch, return, midnight) tries again |

The last row (AC-52) is the only save alert the user did not start: one alert per evaluation however many tasks failed, shown from the app-level overlay above any open sheet, worded about saving, not expiry. An open edit sheet does not switch, because its task did not move.

**Launch.** If the stored data cannot be opened at launch, the "Can't open your tasks" alert with "Try Again" shows before any screen (Sprints UX doc 7; SP AC-66). No date evaluation runs until the data opens, so nothing moves into Expired and no Expired screen shows meanwhile.

---

## 9. Expired parts of other screens (referenced)

| Screen | Expired behaviour | Defined in |
|---|---|---|
| S-02 My Sprint | An expiring task leaves This sprint or Next sprint silently; not marked done, not carried (AC-23). Header totals drop at once; the DS-4 "+" stays only if another 10h+ task remains in the total ("2 of 12h+ done" becomes "2 of 2h done" when the 10h+ task expires) | Sprints UX doc 3.2, 3.6 |
| Carried count | A carried task that expires has its count reset to 0 (SC AC-50); it shows no marker in Expired and none if later extended and added again | Check UX doc 3.3, 4.1 |
| S-03a Sprint check | Expired tasks not listed; a row that expires while open leaves silently (AC-23) | Check UX doc 2.2, 2.5 |
| S-03b Sprint planning | Never suggested; a suggestion that expires leaves; the planning total follows DS-4 | Planning UX doc 4.2, 4.4, 4.6 |
| S-04 Add tasks picker | Not listed; empty states "Nothing to add. Tasks in Expired need a new deadline first." and "Nothing to add. Your open tasks are already in a sprint or in Expired." (AC-30) | Sprints UX doc 4.3 |
| S-05 Task editor | Days before today unavailable, past date caught on save (AC-35); switches in place to S-12 (AC-48) | BT UX doc 6, 8; 6.3 here |
| S-07 rest of list | Bucket counts exclude expired tasks | BT UX doc 3 |
| S-08 Bucket detail | Expired tasks not listed; one that expires while open leaves; the empty state says nothing about them (AC-31) | BT UX doc 4 |
| S-09 Bucket name | "“Expired” is used by the app. Pick another name." | BT UX doc 5 |
| O-4 Delete bucket | Task count includes expired tasks ("2 in Expired"); counts are tasks, not hours (AC-32) | BT UX doc 9 |

Expired screens themselves show no effort totals.

---

## 10. Time and open screens

A date evaluation runs at launch, on return from the background (also across several midnights) and at local midnight with the app open (AC-1 to AC-3, AC-7, AC-36, AC-44, AC-45). Only Firm or Soft, not-done tasks whose deadline day has ended move in; Someday and done tasks never do. No evaluation shows a message, banner, alert or announcement, except the save failure of section 8.

| Screen open | At evaluation |
|---|---|
| S-07 | Expired row inserted, updated or unchanged; badge and bucket counts update |
| S-10 | Newly expired tasks inserted in order; labels recomputed |
| S-11 | Quick option dates and calendar limit recomputed; a stale tapped day is caught on Save |
| S-12 | "Due …" line recomputed |
| S-05 edit, task just expired | Switches in place to S-12 (6.3) |
| S-02, S-03a, S-03b, S-04, S-08 | The expired task leaves (section 9) |

A clock or time zone change is evaluated against the new today but never returns a task from Expired (AC-33); labels then follow section 2 item 3 (AC-51). Everything works offline and with no permissions (AC-17, AC-18); state persists across relaunch (AC-19).

---

## 11. Decided

The earlier open choices and proposed FSD changes are settled; see `docs/DECISIONS.md`, 2026-12-28:
- "UX specs: choices": DX-1 (S-12 shows the read-only deadline and bucket as plain labelled rows; 6.1), DX-2 (the extend sheet names the task, "Submit expenses · was due Mon 7 Jan"; 5.1), DS-4 ("+" on totals with a 10h+ task; section 9).
- "FSD changes from the UX specs and TSDs": same-date order Firm first, then oldest created first (former PF-1, now AC-29); deleting a bucket ends the pending undo toasts of its tasks (former PF-2, now AC-50); the date label after the clock is set back (former PF-3, now AC-51); trimmed and spaces-only titles (AC-39); the carried count resets on expiry (Check UX doc former PF-2, now SC AC-50; its PF-3 is now SC AC-32).
- "Technical points accepted": the retry alert about saving when a move into Expired fails (AC-52); the "Can't open your tasks" launch alert (Sprints UX doc 7).

No proposed FSD changes are open for this feature.

---

## 12. AC coverage

| AC | Covered by |
|---|---|
| AC-1 | 10 evaluation; S-10 lists the task |
| AC-2 | 10: Someday never moves in |
| AC-3 | 10: done tasks never move in |
| AC-4 | 4.1 contents; 10 |
| AC-5 | 2 item 3 label, text only |
| AC-6 | 2 meta line; 6.1 labelled rows |
| AC-7 | 10 launch and return |
| AC-8 | 3: no notification, tab or icon badge |
| AC-9 | 5.2 on success; O-2 / O-6 name the bucket |
| AC-10 | 5.1 calendar limit and footer; 5.3 stale day caught |
| AC-11 | 4.2 Delete; 6.2 Delete; 7.1 |
| AC-12 | 7.1 Delete undo; 4.3 |
| AC-13 | 5.1 item 6 no suggested date; 10 no automatic action |
| AC-14 | 4.1, 4.2 no bulk actions |
| AC-15 | 4.3 expires again |
| AC-16 | 3 Hidden |
| AC-17 | 5.3 offline; 10 |
| AC-18 | 10 no permissions |
| AC-19 | 10 persistence |
| AC-20 | 8; 5.3, 6.4 |
| AC-21 | 3 interactions |
| AC-22 | 2 text only |
| AC-23 | 9 (S-02, S-03a) |
| AC-24 | 3 badge |
| AC-25 | 5.1 quick options, calendar with no day selected |
| AC-26 | 5.1 item 5, 5.2; O-6 "no deadline" |
| AC-27 | 5.1 item 3, 5.2 type applied with the date |
| AC-28 | 4.2 done button; 6.2; 7.1 |
| AC-29 | 4.1 order with tie-break, no limit; 4.3 many rows |
| AC-30 | 4.2, 6.1 not offered; 7.2; 9 (S-04) |
| AC-31 | 9 (S-08) |
| AC-32 | 3 bucket deleted; 9 (O-4) |
| AC-33 | 2 item 3; 10 |
| AC-34 | 3, 4.3 last task handled |
| AC-35 | 9 (S-05) |
| AC-36 | 2 "Due yesterday"; 10 |
| AC-37 | 5.1, 5.2 Thu 10 Jan / Wed 16 Jan |
| AC-38 | 3 layout, first row |
| AC-39 | 6.1 effort 1–10; 6.2 trimming, empty and spaces-only, 120 limit, stays in Expired |
| AC-40 | 6.1 read-only rows, only "Extend…"; 4.2 not offered |
| AC-41 | 7.1 done undo; 4.3 |
| AC-42 | 3 bucket deleted; 7.1 |
| AC-43 | 7 timing |
| AC-44 | 3, 4.3, 10 midnight |
| AC-45 | 3, 4.3, 10 return across midnights |
| AC-46 | 5.2; 7.2 |
| AC-47 | 7 timing; 4.3 pop keeps the toast |
| AC-48 | 6.3 |
| AC-49 | 6.1 item 5; 6.3; 5 |
| AC-50 | 3 bucket deleted; 7.1 |
| AC-51 | 2 item 3 date label; 6.4; 10 |
| AC-52 | 8 last row |

All 52 EX ACs are covered. AC-31, AC-32 and AC-35 rely on BT UX doc screens; AC-23 partly on the Sprints and Check UX docs.
