# UX: Sprint Check

Status: Draft

Inputs (all verified "Status: Approved"): `docs/fsd/sprint-check.md` (SC), `docs/design/ux/APP-FLOW.md`, `docs/design/DESIGN.md`. For consistency of shared screens: `docs/design/ux/buckets-and-tasks.md` (Draft, "BT UX doc"), `docs/design/ux/sprints.md` (Draft, "Sprints UX doc") and `docs/design/ux/sprint-planning.md` (Draft, "Planning UX doc").

APP-FLOW.md is law for navigation, screen IDs, presentation rules, decided options (D-1 to D-19, P-1 to P-11, OP-1 to OP-3) and the copy it already defines (in particular S-03, S-03a, 4.3 and 4.5). This document adds per-screen detail and reopens nothing. AC IDs without a prefix are SC ACs (AC-1 = SC AC-1). Other FSDs keep their prefix (BT, SP, PL, EX).

**Not respecified here.** The wrap-up card (full and compact states, copy, counts, lifecycle, "Not now") and the S-03 container (sheet, Close, swipe down, start rule, closing by itself at sprint end) are owned by the Planning UX doc, sections 2 and 3. This document references them.

**Example data.** The APP-FLOW calendar: sprint 1 runs Sun 30 Dec to Sat 12 Jan (14 days); the check day (day 13) is Fri 11 Jan, which is "today" unless stated; the next sprint (sprint 2) runs Sun 13 Jan to Sat 26 Jan, check day Fri 25 Jan; sprint 3 runs Sun 27 Jan to Sat 9 Feb. Buckets "Inbox", "Work", "Home". Tasks in sprint 1:
- "Call bank": 2h, Firm, due Sat 12 Jan, Work, This sprint, not done.
- "Send invoice": 1h, Soft, due Sat 12 Jan, Work, This sprint, not done.
- "Draft report": 5h, Soft, due Tue 15 Jan, Work, This sprint, not done.
- "Plan trip": 2h, Soft, due Fri 15 Feb, Home, This sprint, not done.
- "Fix bike": 3h, Someday, Home, This sprint, not done.
- "Pay rent": 2h, Firm, due Sat 5 Jan, Home, done in this sprint.
- "Book dentist": 1h, Someday, Home, Next sprint section.
No task can be carried in sprint 1, so carried examples ("Carried once", "Carried 2 times") are from sprint 2 on. Dates use the device locale's format.

---

## 1. Screens and elements covered

| ID | Name | Ownership in this doc |
|---|---|---|
| S-03a | Sprint check: the list, the three choices per task, its states | Owned |
| Check row | The shared task row in its check variant, with the three choices | Owned |
| Carried marker | "Carried once" / "Carried 2 times" on task rows, and when the count changes | Owned (text and rules). Its place in the My Sprint rows is in the Sprints UX doc 3.3 to 3.5 |
| Rollover, check side | What the user sees of undecided tasks when the sprint ends, and after missed sprints | Owned for the check outcome. The rest of the S-02 rollover state: Sprints UX doc 3.6, APP-FLOW 4.5 |
| After the last choice | The "Nothing left to decide." state and what follows | Owned |
| O-5 | Save error alert, action variant | Shared |

Referenced only: the card and S-03 (Planning UX doc 2 and 3), S-03b (Planning UX doc 4), S-02 and its rows (Sprints UX doc 3), S-08 rows and badges (BT UX doc 2), O-1 (APP-FLOW O-1), S-10 to S-12 (Expired UX doc).

---

## 2. S-03a Sprint check

**Purpose.** Bring up every unfinished task of the active sprint near its end and let the user decide, task by task, whether it is done, carried into the next sprint, or sent back to its bucket. Nothing is decided for the user while the sprint is active, and leaving loses nothing (vision principles 1, 4 and 5). AC-3 to AC-6, AC-9 to AC-13, AC-16 to AC-20, AC-22 to AC-24, AC-28, AC-31 to AC-33, AC-36, AC-37, AC-42, AC-44, AC-45, AC-48.

### 2.1 How it is reached
- Only from the card, full or compact, by the S-03 start rule (Planning UX doc 3.2): it opens on S-03a when something is unfinished, and on S-03a's "Nothing left to decide." state when nothing is unfinished and planning has no suggestions (AC-1, AC-14, AC-41, AC-44).
- There is no other entry. The More menu opens planning only, and nothing offers the check before the check day (AC-2). S-03a is always the root of the sheet; it is never pushed.

### 2.2 Layout, top to bottom (populated)
1. **Navigation bar.** Inline title "Wrap up this sprint". No leading item. Trailing "Close" (container behaviour: Planning UX doc 3.1).
2. **Inset grouped `List`, one section.**
   - **Section header** (sentence case, `textCase(nil)`, `.subheadline`, secondary label colour, wraps, never truncated): "Choose what happens to each unfinished task. Carry moves it to the next sprint now. Anything you leave is carried when this sprint ends."
   - **Rows:** one check row per unfinished task (section 2.3), in this order (AC-32):
     1. by deadline date, soonest first;
     2. on the same date, Firm before Soft;
     3. Someday tasks last;
     4. then by creation date, oldest first (see PF-3).
     Example order: "Call bank" (Firm, Sat 12 Jan), "Send invoice" (Soft, Sat 12 Jan), "Draft report" (Tue 15 Jan), "Plan trip" (Fri 15 Feb), "Fix bike" (Someday).
   - **Section footer** (`.footnote`, secondary): "Done tasks need no decision."
   - No count, no total of hours, no progress, no effort warning (SC 3.2). The S-02 effort line is the only total.
3. **Bottom toolbar:** one system button, full width, standard (not prominent) style: "Next: plan next sprint". Always enabled; undecided tasks just remain (APP-FLOW S-03a). It pushes S-03b in next-sprint mode (Planning UX doc 3.2). In the "Nothing left to decide." state: Decision SC-D2.

What the list holds (AC-3, AC-31): exactly the tasks of the active sprint that are not done, that is, the rows of S-02's This sprint section. Not listed: done tasks; tasks in the Next sprint section (carried or added); tasks in no sprint; tasks in Expired (a task whose deadline passed has already left the sprint).

### 2.3 Check row
Top to bottom, leading aligned. It is the shared task row (Sprints UX doc 3.3) without the done button and without the sprint badge:
1. **Title**, `.body`, wraps fully, never truncated (DESIGN rule 6).
2. **Meta line**, `.subheadline`, secondary, joined with " · " (AC-4): effort, deadline type, "Due <date>" for Firm or Soft, bucket name, and the carried marker when the count is above zero (section 3).
   - "2h · Firm · Due Sat 12 Jan · Work"
   - "1h · Soft · Due Sat 12 Jan · Work"
   - "3h · Someday · Home"
   - Sprint 2 example: "2h · Soft · Due Fri 15 Feb · Home · Carried once"
   - "Firm" and "Soft" are text, never colour alone (BT AC-26). Tasks due just after the sprint ends get no highlight (SC 3.5).
3. **The three choices** (D-6 A), in this order: "Done", "Carry to next sprint", "Send back to bucket".
   - Three borderless system buttons, the same style, size, weight and tint (the system accent colour). None is preselected, emphasised, prominent or destructive; "Send back to bucket" is not red (AC-28). Symbols: Decision SC-D1.
   - Standard sizes: side by side, equal widths, each label may wrap to two lines. If the three do not fit, and always at accessibility text sizes, they stack vertically at full width in the same order (`ViewThatFits`). Each is at least 44pt tall.

The row itself does nothing: it is not tappable, has no swipe actions, no context menu and no edit custom action, so the check offers no way to change title, effort, deadline or bucket (AC-37). No sheet can open over the Wrap-up sheet (APP-FLOW 1.3).

### 2.4 Interactions
Each choice is one tap and applies at once, to that task only (AC-10, AC-12). There is no confirmation, no undo toast (AC-36) and no shortcut such as "carry all" (SC 3.3).

| Choice | What happens | Where the task is now | How to change it later (SC 3.3) |
|---|---|---|---|
| **Done** | Marked done, exactly as with the done button in S-02 (AC-5). | S-02 Done section; no longer in its bucket's list. | Tap its checkmark in Done: it is unfinished again and is listed in the check again (AC-34). |
| **Carry to next sprint** | Placed in the next sprint; carried count goes up by one, this carry included (AC-6, AC-29). Bucket, effort, deadline type and date unchanged (AC-19). | S-02 Next sprint section, "Carried once" (or the new count); the section header hours grow ("Next sprint · starts Sun 13 Jan · 6h"); in S-08 the badge "Next sprint" (AC-8). No done button there until it starts (AC-47). | "Send back to bucket" on its Next sprint row (AC-30); the count resets. |
| **Send back to bucket** | Taken out of the sprint; not done, not deleted; attributes unchanged; carried count reset to zero (AC-9, AC-19, AC-40). The same action as in S-02. | Its bucket (S-08), no badge, no "Carried" mark. Still subject to its deadline (SC 3.3). | Add it to a sprint again (S-04 or O-3); it starts with no mark. |

On every choice:
- The row leaves the list (system row removal; a cross-fade with Reduce Motion). Its buttons are disabled from the tap until it has gone, so a double tap applies one choice only. Other rows stay fully usable during the removal.
- Behind the sheet, the card's count, the S-02 sections, the effort line and the Next sprint header update live. If nothing is left to show, the card is compact next time it is seen (Planning UX doc 2.4).
- A choice is an action that changes data, so it ends any undo toast held by VoiceOver or Switch Control (APP-FLOW O-1 timing). Without assistive technology it does not end any toast.
- When the last row leaves, the screen changes in place to the "Nothing left to decide." state (section 2.5, section 5).

Other interactions:
- **"Next: plan next sprint":** pushes S-03b. Undecided rows stay undecided. Back returns to S-03a in its current state.
- **"Close" or swipe down:** closes the sheet; choices made stay applied; no warning (AC-13); the card becomes compact (Planning UX doc 2.4). Reopening the card shows the tasks still undecided (AC-14).
- Scrolling: the list scrolls; the bottom toolbar and the navigation bar stay.

Tap counts (DESIGN rule 3, from My Sprint on the check day): carry = card + "Carry to next sprint" = 2; done from the check = 2 (1 with the row's done button in S-02); send back from the check = 2.

### 2.5 States
- **Populated.** Section 2.2. One row or many; the list has no length limit and scrolls.
- **Partly decided.** Fewer rows. Decided tasks are not shown, greyed or summarised; there is no "decided" section (AC-24 "no summary").
- **Nothing left to decide** (AC-24, AC-44; SC 3.7). One shared state for "all decided now", "reopened when everything was decided" and "opened when nothing is unfinished". The header, rows and footer are replaced by a `ContentUnavailableView`:
  - symbol `checkmark.circle` (system, secondary colour; no animation, no colour, no celebration; DESIGN anti-goals);
  - title "Nothing left to decide.";
  - one button "Plan next sprint" (borderless), which pushes S-03b in next-sprint mode;
  - no description, no counts, no summary of outcomes.
  - "Close" stays in the navigation bar and leaves the sheet. Bottom toolbar: Decision SC-D2.
- **A task arrives while open** (AC-33): an unfinished task joins the active sprint while S-03a is shown or before it is shown again (for example the Undo of a deletion, or an un-done task when the user returns from S-02). It is listed at its ordered position. If the screen showed "Nothing left to decide.", it changes back to the populated layout. No prompt, no announcement beyond a layout change (the card already exists).
- **Live changes to listed tasks** (AC-16 to AC-18, AC-42, AC-45; SC 3.6). The list always shows current data:
  - edited title, effort, deadline or bucket: the row shows the new values and moves to its new ordered position (AC-18);
  - deleted, or its bucket deleted: the row leaves (AC-17); Undo of that deletion (O-1, hosted above the sheet and its bottom toolbar) brings it back at its position if it is still unfinished and in the sprint (AC-42, AC-45, AC-48);
  - marked done anywhere: the row leaves (AC-16);
  - expired at a date evaluation: the row leaves with no message, no banner and no announcement (AC-31, DESIGN rule 5).
  - When the last row leaves for any of these reasons, the state becomes "Nothing left to decide.".
  - Because the check offers no edit or delete, these changes come from outside S-03a: an O-1 Undo tapped while the sheet is open, a date evaluation, or changes made in S-02 between closing and reopening.
- **Day change, same sprint** (local midnight from the check day to the last day, or return from the background; AC-46): expired tasks leave; everything else stays as it was, including undecided rows.
- **Sprint ended while open:** the sheet closes (Planning UX doc 3.3). Undecided tasks are carried (section 4). No message.
- **Back from S-03b:** S-03a shows its live state, which may now be "Nothing left to decide.".
- **Save error** on a choice (AC-23): O-5 action variant, title "Couldn't save", message "Nothing was changed. Try again.", buttons "Try Again" and "OK". "Try Again" retries the same choice for the same task. "OK" closes the alert; the row stays in the list with its three buttons enabled. Every earlier choice stays applied.
- **Offline, permissions, relaunch:** works offline, the same as online (AC-20); in-app only, no permission, no notification (AC-21); choices made are still applied after relaunch, and reopening shows only the tasks still undecided (AC-22).
- **Nothing changes by itself** while the sprint is active: an undecided row stays undecided however long the screen is open or the check unopened (AC-11, AC-26).

### 2.6 Accessibility
- **Reading order:** navigation title "Wrap up this sprint", the section header text, then for each task the row element followed by its three buttons, then the footer, then "Next: plan next sprint", then "Close" (navigation bar order follows the system).
- **Row element** (title and meta line as one element, not a button): "Call bank. 2 hours, Firm, due Saturday 12 January. Work." For a carried task: "… Home. Carried once." For 10: "10 hours or more". For Someday: "Someday, no deadline".
- **Custom actions on the row element:** "Done", "Carry to next sprint", "Send back to bucket", so a VoiceOver user can decide from the row without moving to the buttons. No edit or delete action (AC-37).
- **Buttons** are separate elements, labelled with the title (APP-FLOW S-03a): "Done, Call bank", "Carry to next sprint, Call bank", "Send back to bucket, Call bank". Hints:
  - Done: "Moves it to Done in this sprint."
  - Carry: "Moves it to the next sprint now."
  - Send back: "Takes it out of the sprint. It stays in Work."
- **After a choice**, one announcement (normal priority): "Call bank, marked done" / "Call bank, carried to next sprint" / "Call bank, sent back to Work". After the last one: "Call bank, carried to next sprint. Nothing left to decide." Focus then moves to the next row element in the list (the one that took the place of the row that left); if none is left, to the "Nothing left to decide." title.
- **Live changes not made by the user** (a row added, edited or leaving at a date evaluation): a layout change is posted, no announcement. If the focused row leaves, focus moves to the next row, else the state title.
- **Bottom toolbar button:** label "Next: plan next sprint", hint "Undecided tasks stay in this sprint."
- **"Nothing left to decide." state:** the title has the header trait; "Plan next sprint" is a button with the hint "Opens planning for the next sprint".
- **Switch Control:** every choice is a plain button; nothing depends on a gesture.
- **Dynamic Type:** titles, meta lines, the header and the footer wrap at every size and are never truncated. The three choices stack at accessibility sizes (2.3). The screen scrolls.
- **Touch targets:** the three choices and the toolbar button are at least 44pt tall; stacked choices are full width.
- **Reduce Motion:** rows leave and arrive with a cross-fade; the change to "Nothing left to decide." is a cross-fade.
- **Increase Contrast and Reduce Transparency:** no glass in the list; text uses system label colours; the toolbar is the system one.
- **Colour:** the three choices differ by text only; Firm and Soft are text.

---

## 3. Carried marker and count

**Purpose.** Show, without judgement, that a task has been carried from one sprint to the next and how many times (SP AC-40, AC-29). DESIGN anti-goals: no guilt, no streaks.

### 3.1 Copy and style
- Count 1: "Carried once". Count 2 or more: "Carried 2 times", "Carried 3 times", and so on, with no upper limit and no different wording for high counts (AC-29).
- It is the last part of the meta line, after the bucket name: "2h · Soft · Due Fri 15 Feb · Home · Carried 2 times".
- Same font, size and secondary colour as the rest of the meta line. No symbol, no colour, no badge, no bold, no warning or message at any count (APP-FLOW 6.2 item 2).
- VoiceOver reads it at the end of the row element: "… Home. Carried 2 times."
- Count 0: nothing is shown.

### 3.2 Where it shows
- S-02: rows in This sprint, Next sprint and Done (Sprints UX doc 3.3 to 3.5).
- S-03a: check rows (2.3).
- My Buckets (S-08) rows and the Task editor: Decision SC-D3. Until decided, as the BT UX doc: the S-08 row shows only the sprint badge.
- Never in S-03b suggestions or S-04 (those tasks are in no sprint, so their count is zero) and never in Expired screens (S-10, S-12).

### 3.3 When the count changes

| Event | Count | Shown |
|---|---|---|
| "Carry to next sprint" in the check | +1, at the moment of the choice | The Next sprint row shows the new count at once (AC-6, AC-29) |
| Sprint ends, task unfinished and undecided | +1 | In the new sprint's This sprint section (AC-7, AC-27) |
| Opened after missed sprints, task unfinished and undecided | +1, once, however many sprints passed | In the current sprint (AC-35) |
| A task in the Next sprint section moves into the new sprint at rollover | unchanged (a carried task was counted at the choice; an added one has none) | As before |
| A task in a passed sprint's Next sprint section, after missed sprints | no new carry is added (AC-35, SP AC-57); an earlier count: see PF-1 | As before, per PF-1 |
| "Send back to bucket", from the check or from S-02 (This or Next sprint section) | reset to 0 | No mark; later added again, no mark (AC-40, SP AC-49) |
| Marked done, or un-done | unchanged | The Done row keeps the marker; un-done, the row returns with it |
| Edited (title, effort, deadline, bucket) | unchanged | Unchanged (AC-19) |
| Deleted, then Undo | restored with the count it had | As before (Sprints UX doc 3.3) |
| Expired while in a sprint | not defined by the FSD: see PF-2 | Not shown in Expired |

Example. Sprint 2, check day Fri 25 Jan: "Plan trip" was left undecided in sprint 1 and shows "Carried once". The user carries it again: its Next sprint row reads "2h · Soft · Due Fri 15 Feb · Home · Carried 2 times". Sent back later, it shows no mark; added to a sprint again, it still shows none (AC-40).

---

## 4. Undecided tasks at sprint end, and missed sprints

**Purpose.** Keep the promise that nothing is lost: undecided tasks are carried, and the user can see which ones and act on them, without being told off or interrupted (SC 3.4; vision principle 4; DESIGN "neutral about the past").

### 4.1 Sprint end with the app in use (AC-27, AC-7)
When the sprint ends (local midnight after the last day with the app open, or the first launch or return on or after the next sprint's first day; SP AC-54, AC-55), in the order of APP-FLOW 4.5:
1. Tasks whose deadline passed undone go to Expired. They are not carried (SC 3.5).
2. Every remaining unfinished task without a decision is carried into the new sprint: count +1 (section 3.3). None is marked done, deleted or dropped.
3. The Done section clears; Next sprint tasks join This sprint.
4. An open Wrap-up sheet closes; the card is gone (Planning UX doc 2.4, 3.3).

What the user sees, in S-02 (Sprints UX doc 3.6 "New sprint after rollover"):
- Header "Day 1 of 14, last day Sat 26 Jan".
- This sprint, in its normal order (SP AC-39): carried tasks mixed with the others, each with "Carried once" (or its new count); former Next sprint tasks without a new mark ("Book dentist" shows none; a task carried in the check shows the count it got then).
- Example from sprint 1, Sun 13 Jan, if on Fri 11 Jan the user marked "Call bank" done, carried "Fix bike" and left the rest: "Send invoice" (due Sat 12 Jan) is in Expired; "Draft report" "Carried once"; "Plan trip" "Carried once"; "Fix bike" "Carried once" (from the choice); "Book dentist" no mark.
- No screen, banner, alert, toast or summary about the rollover or about which tasks were carried automatically. The marker is the only sign, and it is the same whether the user chose carry or the app carried at sprint end.
- Each carried task can be sent back from its row at once (swipe, context menu, custom action, or "Send back to bucket" in its edit sheet; Sprints UX doc 3.3). It can be marked done, because it is now in the active sprint.
- VoiceOver: a layout change is posted, no announcement (Sprints UX doc 3.8). The rows read their marker as in 3.1.

### 4.2 Missed sprints (AC-35; SP AC-41, AC-57)
When the app was not opened until one or more sprints had ended:
- The check of a passed sprint is never shown, nor its card. Nothing asks the user to review the missed sprints.
- The current sprint is the one containing today. Undecided unfinished tasks of the last sprint the user had are carried into it once ("Carried once" for a task that had no count; a task that had "Carried once" now shows "Carried 2 times").
- Tasks that were in a passed sprint's Next sprint section are in This sprint with no new carry (see PF-1 for an earlier count).
- Tasks whose deadline passed during the absence are in Expired, not carried.
- The S-02 state is "Opened after missed sprints" (Sprints UX doc 3.6): it looks the same as a normal rollover. No banner or text about the missed sprints.

Example. On Fri 11 Jan the user marked "Call bank" done, carried "Fix bike" and left the rest; the app is next opened on Wed 30 Jan (day 4 of sprint 3):
- "Send invoice" (due Sat 12 Jan) and "Draft report" (due Tue 15 Jan) are in Expired, shown there as "Due 18 days ago" and "Due 15 days ago" (Expired UX doc).
- "Plan trip" (due Fri 15 Feb) is in This sprint, "Carried once".
- "Fix bike" is in This sprint; its count from the check choice, per PF-1.
- "Book dentist" is in This sprint, no mark.
- Header "Day 4 of 14, last day Sat 9 Feb". No card (sprint 3's check day is Fri 8 Feb).

---

## 5. After the last choice

**Purpose.** Make clear the check is finished, without a summary or celebration, and offer the next step.

1. The last row leaves; S-03a changes in place to "Nothing left to decide." (2.5). VoiceOver announces the last choice and "Nothing left to decide." (2.6).
2. The user can:
   - tap "Plan next sprint" (or, per SC-D2 B, the toolbar button) to go on to S-03b in next-sprint mode, which shows suggestions, "Nothing is due in the next sprint." or "All suggestions handled." (Planning UX doc 4.6); or
   - tap "Close" or swipe down to leave. No summary is shown after closing (AC-24).
3. The card behind the sheet:
   - if planning still has suggestions, it reads "Plan next sprint" (full, if it was never dismissed) and becomes compact on Close;
   - if nothing is left to show, it is compact: "Wrap up this sprint" / "Nothing left to decide" (AC-44). Opening it again shows S-03a "Nothing left to decide." (start rule 3).
   - It stays until the sprint ends (Planning UX doc 2.4).
4. If a task later becomes unfinished in the sprint (un-done, added, restored by Undo), the card's copy updates and S-03a lists it again when opened; no new prompt (AC-33).
5. The decided tasks are visible where they went: Done section, Next sprint section ("Carried …"), or their bucket. Nothing else changes before the sprint ends (AC-26).

---

## 6. Overlays used by this feature

- **No undo toast for a choice** (AC-36). The way to change a choice is the opposite action (2.4 table).
- **O-1 Undo toast**, only when raised elsewhere (for example "Deleted “Call bank”" from S-02 before the sheet opened): it stays above the sheet, just above the bottom toolbar, and tapping Undo restores the task into the list (AC-42). With VoiceOver or Switch Control it stays until the next action that changes data, which includes any check choice; closing the sheet or moving focus does not end it (AC-45, AC-48; APP-FLOW O-1 timing).
- **O-5 Save error alert**, action variant "Nothing was changed. Try again." (2.5, AC-23).
- O-2, O-3, O-6 and O-7 are not used in the check.

---

## 7. Time and open screens

| Open | At a date evaluation (launch, return from the background, local midnight; AC-46) |
|---|---|
| S-02, from the check day on | The card appears if something is unfinished or suggested (Planning UX doc 2.2). |
| S-03a, same sprint | Expired tasks leave silently; the rest unchanged; "Nothing left to decide." if none remain. |
| S-03a, sprint ended | The sheet closes; undecided tasks are carried (section 4); no message. |
| S-02 after the sprint ended | Rollover or missed-sprint state (section 4). |

The check day of the active sprint uses that sprint's own length, whatever length is pending in Sprint settings (AC-25, AC-38: day 6, 13, 19 or 26, always before the last day). Clock and time zone changes do not move sprint dates (SC 3.9).

---

## 8. Flows

### 8.1 The check

```mermaid
flowchart TD
    CARD([Card, full or compact]) --> R{Anything unfinished?}
    R -- Yes --> L[S-03a list<br/>ordered by deadline, Firm first]
    R -- No, no suggestions --> N[S-03a Nothing left to decide.]
    R -- No, suggestions --> PL[S-03b, Planning UX doc]
    L --> C{Per task, one tap}
    C -- Done --> D1[Row leaves<br/>task in Done section]
    C -- Carry to next sprint --> D2[Row leaves<br/>task in Next sprint, count +1]
    C -- Send back to bucket --> D3[Row leaves<br/>task in its bucket, count 0]
    C -- Save fails --> ER[O-5, row stays<br/>earlier choices kept]
    ER --> L
    D1 --> A{Rows left?}
    D2 --> A
    D3 --> A
    A -- Yes --> L
    A -- No --> N
    L -. task added or restored .-> L
    N -. unfinished task arrives .-> L
    L -- Next: plan next sprint --> PL
    N -- Plan next sprint --> PL
    PL -- Back --> L
    L -- Close or swipe down --> X([Sheet closes, choices kept<br/>undecided stay in the sprint, card compact])
    N -- Close --> X
    L -. sprint ends .-> E([Sheet closes, undecided carried])
```

### 8.2 Sprint end and missed sprints

```mermaid
flowchart TD
    S([Sprint ends: midnight, launch or return]) --> E1[Deadline passed undone: to Expired]
    E1 --> U[Undecided unfinished tasks<br/>carried once, count +1<br/>also after several missed sprints]
    U --> NS[Next sprint tasks join This sprint<br/>no new carry]
    NS --> DC[Done section clears<br/>sheet closes, card gone]
    DC --> V[S-02 This sprint<br/>Carried once or Carried n times<br/>no message, no screen]
    V --> ACT{User, optional}
    ACT -- Send back to bucket --> B[In its bucket, count 0]
    ACT -- Done --> D[Done section]
    ACT -- Nothing --> V
```

---

## 9. Exact copy

| Where | Copy |
|---|---|
| Title | "Wrap up this sprint" |
| Section header | "Choose what happens to each unfinished task. Carry moves it to the next sprint now. Anything you leave is carried when this sprint ends." |
| Section footer | "Done tasks need no decision." |
| Choices | "Done" · "Carry to next sprint" · "Send back to bucket" |
| Choice labels (VoiceOver) | "Done, Call bank" · "Carry to next sprint, Call bank" · "Send back to bucket, Call bank" |
| Choice hints | "Moves it to Done in this sprint." · "Moves it to the next sprint now." · "Takes it out of the sprint. It stays in Work." |
| Announcements | "Call bank, marked done" · "Call bank, carried to next sprint" · "Call bank, sent back to Work"; last: "… Nothing left to decide." |
| Bottom toolbar | "Next: plan next sprint"; hint "Undecided tasks stay in this sprint." |
| Complete state | "Nothing left to decide." with "Plan next sprint" |
| Navigation bar | "Close" |
| Carried marker | "Carried once" · "Carried 2 times" (and higher numbers) |
| Save error | "Couldn't save" / "Nothing was changed. Try again." / "Try Again", "OK" |

---

## 10. Decisions for the product owner

Undecided by APP-FLOW.md and the FSD. No option changes FSD behaviour. No option is picked.

**SC-D1. Symbols on the three choices.**
- A. Text only: "Done", "Carry to next sprint", "Send back to bucket".
  - Pro: calmest; the three look exactly equal (AC-28); nothing to learn.
  - Con: three text buttons under every row are slower to scan in a long list.
- B. Symbol and text, all three in the same style: `checkmark` "Done", `arrow.right` "Carry to next sprint", `arrow.uturn.backward` "Send back to bucket" (the same symbol as the S-02 swipe).
  - Pro: faster to scan; matches the S-02 send-back swipe.
  - Con: the checkmark may read as "the expected answer"; a little more visual noise per row.

**SC-D2. The bottom toolbar in the "Nothing left to decide." state.**
- A. Hide the bottom toolbar; the in-content "Plan next sprint" button is the only way on.
  - Pro: one button for one next step; calm empty state; matches APP-FLOW S-03a wording exactly.
  - Con: the "Next" position moves from the bottom to the middle of the screen when the last row leaves.
- B. Keep "Next: plan next sprint" in the toolbar as well as the in-content button.
  - Pro: the way on stays in the same place before and after the last choice.
  - Con: two buttons for the same step on one screen.

**SC-D3. Where the carried marker shows outside My Sprint and the check.**
- A. My Sprint and the check only (the BT UX doc as written): S-08 rows show the sprint badge only; the Task editor shows no count.
  - Pro: My Buckets stays an overview of what exists, not of history; less text on bucket rows.
  - Con: the same task looks different in My Sprint and My Buckets.
- B. Also at the end of the S-08 meta line ("2h · Soft · Due Fri 15 Feb · Carried once", before the badge) and as a read-only line in the Task editor's edit mode.
  - Pro: the count is visible wherever the task is; consistent rows.
  - Con: adds text to bucket rows; needs a change to the BT UX doc (Draft).

---

## 11. Proposed FSD changes

Not applied here; the screens follow the FSD as written until decided.

- **PF-1. Carried count of a task that was in a passed sprint's Next sprint section.** SC 3.4 and AC-35 (and SP AC-57) say such tasks move into the current sprint "without a 'carried' mark". For a task added to the next sprint this is clear. For a task carried in the check (it already shows "Carried once"), the text can be read as removing its mark. Proposal: "Tasks that were in the Next sprint section of a passed sprint move into the current sprint with no further carry; a task carried earlier keeps its count." Until decided, this document shows the count the task already had ("Fix bike" in 4.2) and adds nothing.
- **PF-2. Carried count when a task expires.** The FSDs reset the count only on "Send back to bucket" (SC 3.3, SP AC-49). A carried task whose deadline passes leaves the sprint for Expired; if it is extended and later added to a sprint again, the FSD does not say whether it shows its old "Carried…" mark. Proposal: "When a task leaves a sprint by expiring, its carried count is reset to zero, as when it is sent back." Until decided, no Expired screen shows the count, and this document makes no claim about the count after extending.
- **PF-3. Order of check tasks with the same deadline date and type, and of Someday tasks.** SC 3.2 and AC-32 order by date and Firm before Soft, with Someday last, but give no further tie-break. Proposal: "then by creation date, oldest first", the tie-break My Sprint already uses (SP AC-39). Until decided, this document uses it (2.2).

---

## 12. AC coverage

| AC | Covered by |
|---|---|
| AC-1 | 2.1; card per Planning UX doc 2.2 |
| AC-2 | 2.1 only entry is the card; no early start |
| AC-3 | 2.2 "What the list holds" |
| AC-4 | 2.3 meta line with "Firm" |
| AC-5 | 2.4 Done |
| AC-6 | 2.4 Carry; 3.3 |
| AC-7 | 4.1 "Carried once" in the new sprint |
| AC-8 | 2.4 Carry: S-08 badge "Next sprint" |
| AC-9 | 2.4 Send back |
| AC-10 | 2.4 "to that task only" |
| AC-11 | 2.5 "Nothing changes by itself" |
| AC-12 | 2.4 per-task choices |
| AC-13 | 2.4 Close; Planning UX doc 3.1 |
| AC-14 | 2.4 Close and reopen; card per Planning UX doc 2.4 |
| AC-15 | 2.1 start rule; card per Planning UX doc 2.2 |
| AC-16 | 2.5 live changes: done elsewhere leaves |
| AC-17 | 2.5 live changes: deleted leaves |
| AC-18 | 2.5 live changes: current values |
| AC-19 | 2.4 table; 3.3 edited |
| AC-20 | 2.5 offline |
| AC-21 | 2.5 in-app only; 2.1 |
| AC-22 | 2.5 relaunch |
| AC-23 | 2.5 save error |
| AC-24 | 2.5 "Nothing left to decide."; section 5 |
| AC-25 | Section 7 |
| AC-26 | 2.5; section 5 item 5 |
| AC-27 | 4.1 |
| AC-28 | 2.3 item 3; SC-D1 keeps equality in both options |
| AC-29 | 3.1; 3.3 carry +1 |
| AC-30 | 2.4 table, Carry: change later |
| AC-31 | 2.2 not listed; 2.5 expired leaves |
| AC-32 | 2.2 order |
| AC-33 | 2.5 "A task arrives while open"; section 5 item 4 |
| AC-34 | 2.4 table, Done: change later |
| AC-35 | 4.2; 3.3 |
| AC-36 | 2.4; section 6 |
| AC-37 | 2.3 row does nothing; 2.6 no edit action |
| AC-38 | Section 7 |
| AC-39 | Card per Planning UX doc 2.3; 2.1 start rule |
| AC-40 | 2.4 Send back; 3.3 |
| AC-41 | 2.1; card per Planning UX doc 2.4 |
| AC-42 | 2.5 live changes; section 6 O-1 |
| AC-43 | Card per Planning UX doc 2.2 |
| AC-44 | 2.5 "Nothing left to decide."; section 5 item 3 |
| AC-45 | 2.5; section 6 O-1 timing |
| AC-46 | Section 7; 2.5 day change |
| AC-47 | 2.4 table, Carry: no done button in Next sprint |
| AC-48 | Section 6 O-1: closing the sheet keeps the toast, a data change ends it |

All 48 SC ACs are covered. AC-1, AC-14, AC-15, AC-39, AC-41 and AC-43 rely on the card defined in the Planning UX doc section 2.
