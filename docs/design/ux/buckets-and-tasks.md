# UX: Buckets and Tasks

Status: Draft

Inputs (all verified "Status: Approved"): `docs/fsd/buckets-and-tasks.md` (BT, AC-1 to AC-51), `docs/design/ux/APP-FLOW.md`, `docs/design/DESIGN.md`. Decisions in `docs/DECISIONS.md` (2026-12-24 and 2026-12-28) apply, including the 2026-12-28 entries "UX specs: choices", "FSD changes from the UX specs and TSDs" and "Technical points accepted".

APP-FLOW.md is law for navigation, screen IDs, presentation rules, decided options and the copy it already defines. This document adds per-screen detail and does not reopen any decided option (D-1 to D-19, P-1 to P-11, OP-1 to OP-3, DP-1 to DP-3, SC-D3). AC IDs without a prefix are BT ACs (AC-1 = BT AC-1). Other FSDs keep their prefix (SP, SC, EX).

**Example data.** The APP-FLOW calendar: sprint 1 runs Sun 30 Dec to Sat 12 Jan; today is Thu 3 Jan (day 5) unless stated; the next sprint runs Sun 13 Jan to Sat 26 Jan. Buckets: "Inbox", "Work", "Home". Tasks: "Call bank" (2h, Firm, due Thu 10 Jan, Work, This sprint), "Renew passport" (3h, Soft, due Wed 16 Jan, Home, no sprint), "Book dentist" (1h, Someday, Home, Next sprint). Dates use the device locale's format.

---

## 1. Screens and overlays covered

| ID | Name | Ownership in this feature |
|---|---|---|
| S-07 | My Buckets | Owned |
| S-08 | Bucket detail | Owned |
| S-09 | Bucket name (sheet) | Owned |
| S-05 | Task editor (sheet; new and edit) | Owned; the "from My Sprint" variant and sprint-only edit actions belong to Sprints |
| Task row | Shared task row, My Buckets variant | Shared (layout defined in APP-FLOW S-02) |
| S-02 | My Sprint, Done section and Next sprint rows | Shared, only for AC-42 and AC-46 |
| S-12 | Expired task details, "Switched in place" | Shared, only for AC-48 |
| O-1 | Undo toast | Shared |
| O-2 | "Add to this sprint?" offer (Task editor form) | Shared |
| O-3 | Pull-in choice | Shared |
| O-4 | Delete bucket confirmation | Owned |
| O-5 | Save error alert | Shared |
| O-7 | Discard typed text | Shared |

The Expired row in S-07 and everything in S-10, S-11 and S-12 (other than the in-place switch) belong to the Expired bucket UX doc.

---

## 2. Shared task row, My Buckets variant (S-08)

Purpose: show one open task in its bucket with enough to judge it at a glance (AC-25, AC-26, AC-29, AC-37).

Layout, leading to trailing, top to bottom:
1. Done button: system `circle` symbol, 44 × 44pt target. Not shown for a task in the Next sprint section; the title then starts at the leading edge (AC-42).
2. Title, `.body`, wraps fully, never truncated.
3. Meta line, `.subheadline`, secondary label colour, joined with " · ":
   - effort: "1h" … "9h", "10h+" (AC-8);
   - deadline type: "Firm", "Soft" or "Someday" (AC-26);
   - for Firm or Soft: "Due Thu 10 Jan". Someday has no date (AC-10).
   - The bucket name is left out in S-08, because the screen title already names it. Everywhere else the row ends with the bucket name, as in APP-FLOW.
4. Sprint badge, only when the task is in a sprint: the text "This sprint" or "Next sprint" (AC-29, AC-37), shown after the meta line as secondary text in a system capsule (`.background(.fill.tertiary, in: .capsule)`), never colour alone. Carried tasks show the badge of the sprint they are in.
5. No carried marker. "Carried once" / "Carried 2 times" shows only in My Sprint and the sprint check (SC-D3); this row never shows it, so a carried task in S-08 looks like any other task with the same badge.

Examples:
- "Call bank" / "2h · Firm · Due Thu 10 Jan" / badge "This sprint".
- "Renew passport" / "3h · Soft · Due Wed 16 Jan" (no badge).
- "Book dentist" / "1h · Someday" / badge "Next sprint" (no done button).

Accessibility:
- The row is one VoiceOver element, read in this order: "Call bank. 2 hours, Firm, due Thursday 10 January. This sprint." For 10: "10 hours or more". For Someday: "Someday, no deadline". Nothing about carrying is read.
- The done button is a separate element: "Mark done, Call bank". On the Next sprint row it does not exist.
- Custom actions (same as the swipe and context menu, section 4): "Add to sprint" (no sprint only), "Mark done" (not on Next sprint rows), "Edit", "Delete".
- At accessibility sizes the meta line and badge wrap onto further lines; the done button aligns with the first line of the title.

---

## 3. S-07 My Buckets

**Purpose.** The overview of every bucket; the place to create buckets and to drill into one (D-2 A). AC-1, AC-3, AC-4, AC-17, AC-31, AC-41, AC-50, AC-51.

**Layout, top to bottom.**
1. Navigation bar: large title "My Buckets". Trailing toolbar items: "New bucket" (`folder.badge.plus`, label "New bucket") and "+" (`plus`, label "New task"). No leading item.
2. Inset grouped `List`, one section without a header:
   - The Expired row first, only when it holds tasks (defined in the Expired UX doc; EX AC-38).
   - User buckets in creation order (AC-1). Each row: bucket name (`.body`, wraps), and the count as secondary text on the same row, trailing, before the system disclosure chevron: "No tasks", "1 task", "5 tasks". The count is the number of tasks shown in S-08 for that bucket (open, not in Expired, including those in a sprint).
3. Tab bar (system).

**Interactions.**
- Tap a bucket row: push S-08.
- Leading swipe on a bucket row: "Rename" (system tint), opens S-09 in rename mode. Full swipe off.
- Trailing swipe on a bucket row: "Delete" (destructive role), opens O-4. Full swipe off, so a long swipe never deletes.
- Long press (context menu): "Rename bucket", "Delete bucket" (destructive role).
- "New bucket": opens S-09 in new mode.
- "+": opens S-05 in new mode. Default bucket: the last used bucket, which is the bucket of the most recently created task; "Inbox" until a task has been created; if that bucket was deleted, the first remaining bucket in creation order (AC-6, AC-41). With no buckets, the S-05 no-bucket state (AC-30).
- Pull to refresh: none (nothing to sync).

**States.**
- **First launch** (AC-17): one row "Inbox" with "No tasks". Below the section, a plain section with the text "Inbox is ready for your first task." (`.subheadline`, secondary) and a borderless button "New task", which opens S-05 with Inbox preselected. The invitation shows whenever Inbox is the only bucket and the app holds no tasks at all; it goes once any task exists.
- **Populated:** Expired row (if any), then buckets, no invitation.
- **Many buckets:** the list scrolls; no limit, no index, no search (BT 3.1).
- **No buckets** (BT 3.3, AC-31): `ContentUnavailableView` with the symbol `folder`, title "No buckets", description "Buckets keep your tasks organised. Every task lives in one.", button "New bucket" (opens S-09). The toolbar stays: "+" still works and leads to the S-05 no-bucket state (AC-30). The Inbox is not recreated on relaunch (AC-31). An Expired row cannot appear in this state, because deleting a bucket also deletes its expired tasks.
- **After creating a bucket** (DP-1 A): the user stays on S-07. The new row appears at the end of the list (AC-1) and is briefly highlighted with the system selection fade (a plain cross-fade with Reduce Motion); VoiceOver focus moves to the new row. No navigation happens.
- **After renaming:** the row shows the new name in place; its position does not change (creation order) (AC-3). A case-only rename ("work" to "Work") shows the new spelling the same way (AC-50).
- **After deleting a bucket:** the row leaves (cross-fade with Reduce Motion), the O-1 toast "Deleted “Work” and 5 tasks" shows above the tab bar (AC-4, AC-27). With zero tasks: "Deleted “Work”". Any undo toast still showing for one of that bucket's tasks (a task just deleted or marked done) ends at the same moment, without a separate announcement; only the bucket toast remains (AC-51). Undo puts the row back at its creation-order position with its count (AC-27, AC-33, AC-34).
- **Last bucket deleted:** the list changes to the No buckets state; the toast stays and Undo brings the bucket back.
- **Day change while open:** counts update in place at local midnight (EX AC-44).
- **Save error** on rename, delete or undo: O-5 (section 9).

**Accessibility.**
- Bucket row: "Work, 5 tasks, button". Custom actions "Rename bucket", "Delete bucket".
- Toolbar icon buttons have the labels above and support the Large Content Viewer.
- At accessibility sizes the count moves below the name (use `ViewThatFits` or an `HStack`/`VStack` switch on `dynamicTypeSize.isAccessibilitySize`), so neither is truncated.
- The invitation button and the empty-state button are at least 44pt tall.
- After a new bucket is created, VoiceOver focus lands on its row and reads it ("Home, No tasks, button").

---

## 4. S-08 Bucket detail

**Purpose.** See and work with the tasks of one bucket, and manage the bucket itself. AC-12, AC-13, AC-15, AC-18, AC-25, AC-26, AC-28, AC-29, AC-35, AC-37, AC-38, AC-42, AC-51.

**Layout, top to bottom.**
1. Navigation bar: Back ("My Buckets"); title = bucket name (large title, collapses to inline on scroll). Trailing: "+" (`plus`, label "New task") and More (`ellipsis`, label "More") with "Rename bucket" and "Delete bucket" (destructive role).
2. Inset grouped `List`, one section, the task rows of section 2, ordered by deadline date (soonest first), Someday last, then by creation date (oldest first) (AC-25). Tasks in Expired are not shown (EX AC-31). Done tasks are not shown (AC-28).

**Interactions on a task row.**
- Done button (not on Next sprint rows):
  - task in no sprint: marks it done; the row leaves; O-1 "Marked done" with "Undo" (AC-28, AC-35). Undo restores it as an open task in this bucket (AC-35). After the toast ends the task is gone for good (AC-36).
  - task in This sprint: marks it done; the row leaves; no toast. It appears in the S-02 Done section at once (DS-3), where its checkmark un-does it (AC-28, AC-46). VoiceOver announces "Call bank, marked done".
- Leading swipe "Add to sprint" (system tint, symbol `text.badge.plus`), only for a task in no sprint: opens O-3 (AC-38). Full swipe off.
- Trailing swipe "Delete" (destructive role): deletes at once, no question; the row leaves; O-1 "Deleted “Call bank”" with "Undo" (AC-15, AC-27). Full swipe off.
- Row tap: opens S-05 in edit mode (D-3 A).
- Context menu (long press): "Edit", "Mark done" (not for Next sprint tasks, AC-42), "Add to sprint…" (no sprint only; a submenu with "Add to this sprint" and "Add to next sprint", AC-38), "Delete" (destructive role).
- The same actions are VoiceOver custom actions on the row.

**Interactions on the screen.**
- "+": opens S-05 new mode with this bucket preselected; the chip can be changed (AC-12). Caption "Saved to the bucket. Add it to a sprint whenever you like."
- More, "Rename bucket": S-09 rename mode. On save the title updates in place (AC-3, AC-50).
- More, "Delete bucket": O-4. On confirm, the screen pops to S-07 and the bucket toast shows there; any toast still showing for a task of this bucket (for example one just deleted here) ends at once (AC-4, AC-51). On Cancel nothing changes (AC-5).

**States.**
- **Empty** (AC-17, AC-18): `ContentUnavailableView`, symbol `tray`, title "Nothing in Work yet", description "Add a task to keep it here.", button "New task" (opens S-05 with this bucket). Also shown when every task of the bucket is in Expired; it says nothing about them (DESIGN rule 5).
- **Populated:** ordered rows (AC-25), badges (AC-29, AC-37), "Firm" text (AC-26). No carried marker (SC-D3).
- **Task saved here:** a new task appears at its ordered position; VoiceOver focus is not moved. If the save raises O-2, it shows over this screen.
- **Task moved to another bucket** from its edit sheet: the row leaves this list and appears in the other bucket; title, effort and deadline unchanged (AC-13). VoiceOver announces "Call bank, moved to Home".
- **Last task leaves:** the list turns into the empty state; any toast stays.
- **A task expires while open** (local midnight or return to the app): its row leaves silently (EX AC-44); the S-07 counts update.
- **Undo while here:** the restored row returns to its ordered position.
- **Save error** on done, delete or add to sprint: O-5 action variant; the row stays as it was.

**Accessibility.**
- The large title is the bucket name, read in full by VoiceOver. At accessibility sizes a 40-character name may be clipped in the navigation bar by the system; the Back button title in a pushed screen and the S-07 row still show it in full.
- Row elements and custom actions as in section 2.
- Rows that leave are announced ("Call bank, marked done", "Call bank, deleted"), followed by the toast announcement (O-1).

---

## 5. S-09 Bucket name (sheet)

**Purpose.** Create or rename a bucket with the name rules applied inline (D-10 B). AC-1, AC-2, AC-3, AC-20, AC-21, AC-22, AC-23, AC-50.

**Layout, top to bottom.**
1. Sheet at the medium detent (grows to large at accessibility text sizes). Toolbar: leading "Cancel", trailing "Save" (confirm style). Title "New bucket" or "Rename bucket".
2. `Form`, one section:
   - Text field, placeholder "Bucket name", focused on open, keyboard return key "Done" (saves), auto-capitalisation words, autocorrection on.
   - Rename mode: prefilled with the current name, cursor at the end.
   - Section footer: empty until an error or the counter applies; then the error text on the first line and the counter on the next (below).

**Character counter** (DP-3 B).
- Appears in the footer, trailing, `.footnote`, secondary, once the name (leading and trailing spaces ignored) is 30 characters or more: "30 of 40" … "40 of 40". Above the limit it keeps counting ("43 of 40") and the label colour stays secondary; the limit is explained only by the message on save. Typing is never blocked, so pasted text is not cut off.
- Disappears again below 30 characters.

**Interactions.**
- "Save" or the return key validates, after trimming leading and trailing spaces:
  - empty or only spaces: "Add a name." (AC-2);
  - longer than 40 characters: "Names can be up to 40 characters." (AC-23);
  - "Expired" in any case: "“Expired” is used by the app. Pick another name." (AC-22);
  - same as another bucket, ignoring case and surrounding spaces ("work", " WORK "): "You already have a bucket called “Work”." using the existing bucket's spelling (AC-21).
  - Checked in that order; one message at a time.
- Rename to a different letter case of the bucket's own name ("work" to "Work"): accepted; the bucket shows "Work" (AC-50). The bucket being renamed is never compared with itself; renaming a different bucket to "work" is still refused (AC-21).
- On a valid name: the trimmed name is saved; the sheet closes and the bucket is created at the end of S-07 (AC-1; the user stays on S-07, DP-1 A) or renamed everywhere it appears: S-07, S-08 title, the bucket chip and menu in S-05, row meta lines in S-02 and S-04, "from Work" in S-10, O-4 (AC-3).
- Rename with the name unchanged (after trimming, same spelling): Save closes the sheet; nothing changes.
- Editing the text after an error clears the message.
- "Cancel" or swipe down closes at once without asking (O-7 applies only to the Task editor, APP-FLOW 1.3).

**States.**
- **Default (new):** empty field, Save enabled (errors show on save, D-10 B), no footer.
- **Default (rename):** prefilled; the counter shows at once if the current name is 30 characters or more.
- **Near or over the limit:** footer counter.
- **Inline error:** the footer message; the text stays in the field and keeps focus.
- **Save error:** O-5 text variant; the text stays (AC-20).

**Accessibility.**
- Field label "Bucket name". The footer error is announced when it appears (`AccessibilityNotification.Announcement`) and is read after the field value.
- The counter is not announced as it changes. It is part of the field's accessibility value, read when the field gains focus ("32 of 40 characters").
- At accessibility sizes the sheet opens at the large detent so the field and footer are visible above the keyboard.

---

## 6. S-05 Task editor (sheet; new and edit)

**Purpose.** Capture a task in seconds with defaults filled in, and view or edit an existing task. AC-6 to AC-14, AC-20, AC-23, AC-24, AC-30, AC-38 to AC-42, AC-44, AC-45, AC-48, AC-49.

This section covers the editor opened from S-07 and S-08, and edit mode from any row. The "from My Sprint" new-task variant (caption "Adds to this sprint", task lands in the sprint) is defined by the Sprints UX doc; it uses the same layout.

**Layout, top to bottom.**
1. Sheet at the large detent. Toolbar: leading "Cancel", trailing "Save" (confirm style). Title "New task" or "Edit task".
2. Title field: multi-line `TextField(axis: .vertical)`, `.body`, placeholder "What needs doing?", return key "Done" (saves). Focused when a new-task sheet opens (DESIGN rule 2); not focused in edit mode. Footer under the field: validation message (first line) and the character counter (DP-3 B, see below).
3. Chip row (wraps at large sizes; bordered glass `Menu`/`Button`, at least 44pt):
   - Effort: symbol `clock`, "1h". Menu: "1h", "2h", … "9h", "10h+", current one checked (AC-8).
   - Deadline: symbol `calendar`. Text "Someday", "Firm · Pick a date", "Firm · Thu 10 Jan", "Soft · Wed 16 Jan". Tapping toggles the inline deadline section (4).
   - Bucket: symbol `folder`, the bucket name. Menu: the existing buckets in creation order, current one checked (AC-12, AC-13). No "New bucket" item.
4. Inline deadline section (shown after tapping the Deadline chip, collapses on a second tap):
   - Segmented control "Firm", "Soft", "Someday".
   - While Firm or Soft is chosen, a one-line footer under the control (DP-2 B): "Firm deadlines are labelled and listed first on their date." (`.footnote`, secondary). Hidden for Someday.
   - Firm or Soft: the row label "Pick a date" and a system calendar (`UICalendarView`, single date) on the current month, no day selected in new mode, the saved date selected in edit mode; days before today unavailable (AC-24, D-15 A).
   - Someday: the calendar is hidden and any date is cleared (AC-10, AC-11).
   - Choosing a day updates the chip; the section stays open until the user taps the chip or another field.
5. Caption (new mode only, from S-07 or S-08): "Saved to the bucket. Add it to a sprint whenever you like." (`.footnote`, secondary).
6. Edit mode only, a section of visible buttons, depending on where the task is:
   - no sprint: "Mark done", "Add to sprint" (inline `Menu`: "Add to this sprint", "Add to next sprint", AC-38), "Delete" (destructive role);
   - This sprint, not done: "Mark done", "Send back to bucket", "Delete";
   - Next sprint section: "Send back to bucket", "Delete" (no "Mark done", AC-42);
   - done, in the S-02 Done section: "Mark not done", "Delete" (AC-46). No "Send back to bucket".
   - Each applies, then closes the sheet. Unsaved field edits are saved first; if that save fails, O-5 shows and the action does not run.
7. No carried marker anywhere in the editor, in either mode (SC-D3).

**Title character counter** (DP-3 B).
- Appears trailing in the title field's footer, `.footnote`, secondary, once the title (leading and trailing spaces ignored) is 110 characters or more: "110 of 120" … "120 of 120"; above the limit it keeps counting ("126 of 120"). Disappears again below 110. Typing beyond 120 is not blocked, so pasted text is never cut off silently; the limit message shows on save.

**Interactions.**
- Type a title, tap "Save" or the return key: 2 taps at most from opening (DESIGN rule 2). With only a title the task has 1h, Someday and the default bucket (AC-6).
- The title is saved trimmed of leading and trailing spaces and line breaks (AC-49): "  Call bank " is saved and listed as "Call bank".
- Default bucket (new mode): the bucket of S-08 when opened there (AC-12); from S-07, the last used bucket (the bucket of the most recently created task), "Inbox" until a task has been created, or the first remaining bucket in creation order if that bucket was deleted (AC-41).
- Changing the bucket in edit mode moves the task on save; nothing else changes (AC-13). A task in a sprint keeps its sprint (Sprints FSD).
- Edits are saved on "Save" and kept after relaunch (AC-14).
- "Mark done" (no sprint): the sheet closes, O-1 "Marked done" (AC-35). "Mark done" (This sprint): the task goes to S-02 Done at once, no toast.
- "Delete": no question; the sheet closes; O-1 "Deleted “Call bank”" (AC-15).
- "Add to this sprint" / "Add to next sprint": the task joins that sprint; the sheet closes; the S-08 row shows the badge (AC-37). No toast (not listed in BT 3.2).
- "Cancel" or swipe down: closes at once when nothing was typed or changed; otherwise O-7 (swipe-to-dismiss blocked while there are unsaved changes, D-17 A).

**States.**
- **Default new:** title empty and focused; chips "1h", "Someday", default bucket.
- **Default edit:** fields show the saved values; action buttons for the task's location.
- **Title empty or only spaces on save:** footer message under the title field "Add a title to save." (AC-7). Focus returns to the field; the spaces stay as typed.
- **Title over 120 characters on save** (counted after trimming): "Titles can be up to 120 characters." (AC-23). The counter stays visible.
- **Firm or Soft with no date on save:** the deadline section opens on the calendar with the note "Pick a date for a Firm or Soft deadline." (AC-9).
- **Chosen date now in the past on save** (the day changed while open): "Pick today or a later date." The calendar limit moves to the new today (AC-24).
- **No bucket exists** (AC-30): the Bucket chip is replaced by a text field labelled "New bucket name", prefilled "Inbox", editable. Saving creates the bucket, then the task in it. S-09's rules, messages and counter apply, shown under that field. Validation order: title first, then bucket name.
- **Expired while open** (edit mode, AC-48): switches in place to S-12 (section 8).
- **Save error:** O-5 text variant; every field keeps its value (AC-20).
- **After save:** the sheet closes; O-2 when it applies (section 9).

**Accessibility.**
- Title field label "Title". Chips: "Effort, 1 hour", "Deadline, Someday", "Deadline, Firm, Thursday 10 January", "Bucket, Inbox", each with the hint "Double-tap to change".
- The inline deadline section is announced as expanded/collapsed on the Deadline chip (`accessibilityValue`). Unavailable calendar days are read as dimmed by the system. The Firm footer is read after the segmented control.
- Validation messages are announced when they appear and focus moves to the field they concern.
- The title counter is not announced as it changes; it is part of the title field's accessibility value, read on focus ("112 of 120 characters").
- Edit-mode buttons are full-width rows at least 44pt tall; "Delete" uses the destructive role (red, a standard component, APP-FLOW 6.2 item 1) and its label "Delete, Call bank".
- The sheet scrolls at accessibility sizes; chips wrap onto several lines.

---

## 7. S-02 My Sprint, rows this feature shares

Only the BT rules are restated here; the screen belongs to the Sprints UX doc.
- **Next sprint section** (AC-42): no done button, no "Mark done" in the context menu, custom actions or edit sheet until that sprint starts. When it starts, the task moves into This sprint and gets the done button.
- **Done section** (AC-46): tapping the filled checkmark un-does the task ("Mark not done, Call bank"); tapping elsewhere on the row opens S-05 edit mode with its done state unchanged.
- **Deleting a bucket** removes its tasks from This sprint, Next sprint and Done; Undo restores them where they were (AC-4, AC-33, AC-34).

---

## 8. S-12 "Switched in place" (shared, AC-48)

Defined in APP-FLOW S-12. For this feature: when the task open in S-05 edit mode expires, the same sheet changes to Expired task details; the typed title and chosen effort are kept and unsaved, the title field keeps focus, and nothing announces the expiry. A new-task sheet is never affected.

---

## 9. Overlays

### O-1 Undo toast (shared; AC-15, AC-27, AC-32, AC-33, AC-35, AC-43, AC-47, AC-51)
- Copy for this feature:
  - "Deleted “Call bank”" (task deleted from S-08 or S-05);
  - "Deleted “Work” and 5 tasks" / "Deleted “Work” and 1 task" / "Deleted “Work”" (bucket deleted);
  - "Marked done" (task in no sprint marked done).
  - Each with the button "Undo".
- Placement, stacking and timing: exactly as APP-FLOW O-1 (6 seconds; with VoiceOver or Switch Control until the next action that changes data; focus moves and screen changes do not end it).
- Bucket deleted while a task toast is showing (AC-51): when the deleted bucket is the bucket of a task whose "Deleted …" or "Marked done" toast is still showing, that task toast leaves at once (same exit as a timeout) and the bucket toast takes its place in the stack. Undo on the bucket toast restores the bucket with the tasks it held at deletion; a task already deleted or completed before is not brought back. Toasts for tasks of other buckets are not affected by this rule (they follow the normal timing; with VoiceOver the bucket deletion is itself a data change, as in APP-FLOW O-1).
- After Undo: the item returns to where it belongs today (APP-FLOW O-1 "Day change"). VoiceOver announces "Restored Call bank" or "Restored Work".

### O-2 "Add to this sprint?" offer, Task editor form (shared; AC-39, AC-40, AC-44, AC-45)
- Shown after S-05 closes on save, over the screen below (S-07 or S-08), above any live toasts.
- Copy: "Due Thu 10 Jan, inside this sprint." with the button "Add to this sprint".
- Shown only when the saved task is in no sprint and the save newly set or changed a Firm or Soft date from today to the sprint's last day. Not shown for Someday, a date after the last day, a task in a sprint, or a save that left the deadline date unchanged (AC-40). A new task with such a date counts as newly set. Changing only the type (Firm to Soft) on the same date does not count.
- Tapping "Add to this sprint": the task joins the current sprint; the bar goes; the S-08 row shows "This sprint" (AC-39).
- Ignored: the bar times out after 6 seconds, ends on the next data change, or is swiped away. The task stays in its bucket only. For that task and date it is not shown again (AC-44); after the date changes to another day inside the sprint it can show again (AC-45).
- Accessibility: announced as "Due Thursday 10 January, inside this sprint. Add to this sprint, button". Button at least 44pt.

### O-3 Pull-in choice (shared; AC-38)
- From the S-08 leading swipe: a confirmation dialog titled "Add to sprint", buttons "Add to this sprint", "Add to next sprint", system "Cancel".
- From the S-08 context menu and the S-05 edit sheet: the same two choices as a submenu / inline `Menu`, so no dialog stacks on a sheet.
- After a choice the row shows the badge "This sprint" or "Next sprint". A Next sprint task loses its done button (AC-42).

### O-4 Delete bucket confirmation (owned; AC-4, AC-5, AC-34)
- System `confirmationDialog`, title "Delete “Work”?".
- Message (examples; parts that are zero are left out):
  - open and expired: "This deletes 5 tasks: 3 in this bucket and 2 in Expired, including any in your sprint."
  - open only: "This deletes its 3 tasks, including any in your sprint." / one task: "This deletes its 1 task, including if it's in your sprint."
  - expired only: "This deletes its 2 tasks in Expired."
  - none: "It has no open tasks."
  - plus, when it has done tasks in the S-02 Done section: "Its done tasks leave your sprint's Done section."
- Buttons: "Delete Bucket and 5 Tasks" / "Delete Bucket and 1 Task" / "Delete Bucket" (destructive), and "Cancel".
- The counts are the tasks the bucket holds at that moment; a task with a pending undo toast is not counted (it is already deleted or done).
- Confirm: the bucket and its tasks go everywhere (S-07, S-08, S-02, S-10); pending task toasts of the bucket end; O-1 shows (AC-4, AC-34, AC-51). Cancel: nothing changes, and any pending task toast keeps running (AC-5).
- Works offline (AC-16).

### O-5 Save error alert (shared; AC-20)
- Title "Couldn't save"; buttons "Try Again" and "OK".
- S-05, S-09 and the inline bucket name: "Your changes are still here. Try again."
- Row actions in S-07 and S-08 (done, delete, add to sprint, delete bucket, undo): "Nothing was changed. Try again."
- "OK" returns to the screen with everything as it was.

### O-7 Discard typed text (shared)
- New task with a title typed or a chip changed: "Discard this task?", "Discard" (destructive), "Keep Editing".
- Edit mode with unsaved changes: "Discard your changes?", "Discard Changes" (destructive), "Keep Editing".

---

## 10. Flows

### 10.1 Bucket lifecycle

```mermaid
flowchart TD
    MB[S-07 My Buckets] -- New bucket --> BN[S-09 New bucket]
    BN -- Save, valid --> NEW[Row added at the end, highlighted,<br/>VoiceOver focus on it; stay on S-07]
    BN -- Save, invalid --> ERR[Inline message, text kept]
    ERR --> BN
    BN -- Cancel --> MB
    NEW --> MB
    MB -- Leading swipe Rename --> RN[S-09 Rename bucket]
    MB -- bucket row --> BD[S-08 Bucket detail]
    BD -- More, Rename bucket --> RN
    RN -- Save, valid incl. case-only --> UPD[Name updated everywhere]
    UPD --> MB
    MB -- Trailing swipe Delete --> DEL[O-4 Delete Work?]
    BD -- More, Delete bucket --> DEL
    DEL -- Cancel --> SAME([Nothing changes])
    DEL -- Delete Bucket and n Tasks --> GONE[Bucket and its tasks removed<br/>from S-07, S-02, S-10]
    GONE --> END1[Pending undo toasts of its tasks end]
    END1 --> T[O-1 Deleted Work and n tasks]
    T -- Undo --> BACK[Bucket, tasks, sprint membership<br/>and Done entries restored]
    T -- Window ends --> FINAL([Deletion stays])
    GONE --> NONE{Any bucket left?}
    NONE -- No --> EMPTY[S-07 No buckets state]
```

### 10.2 Task row actions in S-08

```mermaid
flowchart TD
    R[Task row in S-08] --> W{Where is the task?}
    W -- No sprint --> A1[Done button, Add to sprint, Delete, Edit]
    W -- This sprint --> A2[Done button, Delete, Edit]
    W -- Next sprint --> A3[Delete, Edit, no done]
    A1 -- Done --> D1[Leaves, O-1 Marked done]
    A2 -- Done --> D2[Leaves, to S-02 Done section, no toast]
    A1 -- Add to sprint --> O3[O-3 This or Next sprint]
    O3 --> BADGE[Badge This sprint or Next sprint]
    A1 -- Delete --> X[Leaves, O-1 Deleted]
    A2 -- Delete --> X
    A3 -- Delete --> X
    A1 -- Row tap --> ED[S-05 edit mode]
    A2 -- Row tap --> ED
    A3 -- Row tap --> ED
```

The add-task flow is APP-FLOW 4.1.

---

## 11. AC coverage

| AC | Covered by |
|---|---|
| AC-1 | S-09 new → S-07 row at the end; user stays on S-07 (DP-1 A) |
| AC-2 | S-09 "Add a name." (empty or only spaces) |
| AC-3 | S-09 rename; name updated in S-07, S-08, S-05, rows, S-10, O-4 |
| AC-4 | O-4 confirm; tasks removed from S-08, S-02, S-10; O-1 |
| AC-5 | O-4 Cancel; pending task toasts keep running |
| AC-6 | S-05 defaults 1h, Someday, default bucket |
| AC-7 | S-05 "Add a title to save." for an empty or spaces-only title |
| AC-8 | S-05 effort menu 1h–9h, 10h+; row meta line |
| AC-9 | S-05 deadline section; "Pick a date for a Firm or Soft deadline." |
| AC-10 | S-05 Someday hides the date; row shows no date |
| AC-11 | S-05 edit, change to Someday clears the date |
| AC-12 | S-08 "+" preselects the bucket; chip editable |
| AC-13 | S-05 bucket chip in edit mode; S-08 row leaves, appears in the other bucket |
| AC-14 | S-05 edit mode Save; persistence (global) |
| AC-15 | S-08 trailing swipe / context "Delete"; S-05 "Delete"; no question; O-1 |
| AC-16 | Global offline (O-4 and every action work offline) |
| AC-17 | S-07 first launch; S-08 empty Inbox |
| AC-18 | S-08 empty state "Nothing in Work yet" + "New task" |
| AC-19 | Global persistence |
| AC-20 | O-5 text variant in S-05, S-09 |
| AC-21 | S-09 duplicate message, ignoring case and spaces (also the S-05 inline bucket field) |
| AC-22 | S-09 reserved name message |
| AC-23 | S-09 40-character message and counter; S-05 120-character message and counter (DP-3 B) |
| AC-24 | S-05 calendar from today; past-date-on-save message |
| AC-25 | S-08 ordering |
| AC-26 | Task row "Firm" text; S-05 Firm footer (DP-2 B) |
| AC-27 | O-1 Undo for task and bucket deletion |
| AC-28 | S-08 done button; row leaves |
| AC-29 | Task row sprint badge |
| AC-30 | S-05 no-bucket state, inline "New bucket name" prefilled "Inbox" |
| AC-31 | S-07 No buckets state persists; Inbox created once (APP-FLOW 2.1) |
| AC-32 | O-1 timing, 6 s |
| AC-33 | O-1 after bucket delete restores sprint membership |
| AC-34 | O-4 Done-section sentence; S-02 Done updates; O-1 restores |
| AC-35 | S-08 / S-05 "Mark done" for a task in no sprint → O-1 "Marked done" |
| AC-36 | S-08 no done list; O-1 only way back |
| AC-37 | Task row badges "This sprint" / "Next sprint"; no carried marker (SC-D3) |
| AC-38 | O-3 from the S-08 swipe; submenu in the context menu and S-05 |
| AC-39 | O-2 after S-05 save |
| AC-40 | O-2 suppression rules |
| AC-41 | S-05 default bucket from S-07 (from S-02: Sprints UX doc) |
| AC-42 | Task row without done button; S-08 context menu; S-05 edit mode; S-02 Next sprint |
| AC-43 | O-1 timing with VoiceOver or Switch Control |
| AC-44 | O-2 not repeated for the same task and date |
| AC-45 | O-2 shown again after a change to another date in the sprint |
| AC-46 | S-02 Done section (section 7); S-05 "Mark not done" |
| AC-47 | O-1 timing: focus moves and screen changes keep the toast |
| AC-48 | S-05 "Expired while open" → S-12 switched in place (section 8) |
| AC-49 | S-05 title saved trimmed |
| AC-50 | S-09 case-only rename of the bucket's own name accepted; S-07 / S-08 show the new spelling |
| AC-51 | S-07 / S-08 after deleting a bucket; O-1 bucket-delete rule; O-4 confirm |

All 51 BT ACs are covered.

---

## 12. Decided

The earlier open choices and proposed FSD changes are settled; see `docs/DECISIONS.md`, 2026-12-28:
- "UX specs: choices": DP-1 A (stay on My Buckets after creating a bucket), DP-2 B (Firm footer in the editor), DP-3 B (live counter within 10 characters of the limit, plus the message on save), SC-D3 (carried marker only in My Sprint and the check).
- "FSD changes from the UX specs and TSDs": trimmed titles and spaces-only titles count as empty (former PF-1, now AC-7 and AC-49); case-only rename of a bucket's own name (former PF-2, now AC-50); deleting a bucket ends the pending undo toasts of its tasks (AC-51).
- "Technical points accepted": the last used bucket is the bucket of the most recently created task; the offer fires only when the deadline date changes; Done-section tasks have no "Send back to bucket".

No proposed FSD changes are open for this feature.
