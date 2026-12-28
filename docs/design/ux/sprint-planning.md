# UX: Sprint Planning

Status: Draft

Inputs (all verified "Status: Approved"): `docs/fsd/sprint-planning.md` (PL), `docs/design/ux/APP-FLOW.md`, `docs/design/DESIGN.md`. For consistency of shared screens: `docs/design/ux/buckets-and-tasks.md` (Draft, "BT UX doc") and `docs/design/ux/sprints.md` (Draft, "Sprints UX doc"). The Sprint check UX doc (not yet written, "Check UX doc") will own S-03a and reference the card defined here.

APP-FLOW.md is law for navigation, screen IDs, presentation rules, decided options (D-1 to D-19, P-1 to P-11, OP-1 to OP-3) and the copy it already defines (in particular S-03, S-03b, S-04 and 4.3). This document adds per-screen detail and reopens nothing. AC IDs without a prefix are PL ACs (AC-1 = PL AC-1). Other FSDs keep their prefix (BT, SP, SC, EX).

**Example data.** The APP-FLOW calendar: sprint 1 runs Sun 30 Dec to Sat 12 Jan (14 days); the check day (day 13) is Fri 11 Jan, which is "today" unless stated; the next sprint runs Sun 13 Jan to Sat 26 Jan. Buckets "Inbox", "Work", "Home". Tasks:
- "Call bank": 2h, Firm, due Thu 10 Jan, Work, This sprint, not done (unfinished).
- "Draft report": 5h, Soft, due Mon 7 Jan, Work, This sprint, not done (unfinished).
- "Book dentist": 1h, Someday, Home, Next sprint.
- "Renew passport": 3h, Soft, due Wed 16 Jan, Home, no sprint (a suggestion).
- "Tax return": 4h, Firm, due Wed 16 Jan, Work, no sprint (a suggestion; listed before "Renew passport", Firm first on the same date).
- "Order glasses": 1h, Soft, due Mon 28 Jan, Home, no sprint (due after the next sprint, not suggested).
Dates use the device locale's format.

---

## 1. Screens and overlays covered

| ID | Name | Ownership in this doc |
|---|---|---|
| Card | "Wrap up this sprint" / "Plan next sprint" card in S-02, full and compact states, lifecycle | Owned, for both the check and planning. Its slot in S-02 is defined in the Sprints UX doc 3.1 item 3 |
| S-03 | Wrap-up flow sheet: container, start rule, Close, sprint-end close | Owned for the container and S-03b. S-03a content: Check UX doc |
| S-03b | Sprint planning, next-sprint mode and this-sprint mode | Owned |
| S-04 | Add tasks picker, planning variant (pushed inside S-03, destination fixed) | Owned for this variant. List, rows and empty states: Sprints UX doc section 4 |
| O-1 | Undo toast, "Added to next sprint" / "Added to this sprint" | Shared. Placement, stacking and timing as APP-FLOW O-1 |
| O-5 | Save error alert, action variant | Shared |

Referenced only: S-02 and its More menu entries (Sprints UX doc 3.1), S-03a (Check UX doc), shared task row (Sprints UX doc 3.3), S-05, S-07, S-08 (BT UX doc), S-10 to S-12 (Expired UX doc).

---

## 2. The card (shared by the check and planning)

**Purpose.** The one in-app prompt per sprint for the "Wrap up this sprint" flow: it tells the user, from the check day on, that unfinished tasks need a decision or tasks are due in the next sprint, and opens the flow. It is optional and never blocks (vision principles 1 and 2). AC-12, AC-14, AC-32, AC-33, AC-35, AC-40, AC-41, AC-43; SC AC-1, AC-14, AC-15, AC-21, AC-33, AC-38, AC-39, AC-41, AC-43, AC-44, AC-46; SP AC-51, AC-58, AC-59.

### 2.1 What the card counts
- **Unfinished** (the check's part): tasks of the active sprint that are not done and have no decision yet, that is, the not-done tasks in S-02's This sprint section. Carried tasks are already in the next sprint and sent-back tasks are out of the sprint, so neither counts. Expired tasks have left the sprint (SC AC-31).
- **Suggestions** (planning's part): the next-sprint suggestions as defined by the data rule in section 4.4, excluding skipped tasks.
- "Something to show" means at least one unfinished task or at least one suggestion.

### 2.2 When the card exists
- From the start of the check day (day min(ceil(0.9 × days), days − 1): day 6, 13, 19 or 26; AC-33, SC AC-38) until the sprint ends.
- It appears on the check day when there is something to show (SC AC-1, AC-15; AC-32). If there is nothing to show, no card appears (AC-14).
- If no card exists yet and something to show arrives later in the check period, the card appears at that moment in its full state (AC-40, SC AC-43, SP AC-58). Triggers: an unfinished task added to the sprint (created with "+" in My Sprint, pulled in, or an un-done task), a deadline edited into the next sprint, a task extended out of Expired to a date inside the next sprint, an Undo that restores such a task, or a date evaluation (launch, return from the background, local midnight; SC AC-46, AC-43 of PL).
- Once a card exists for the sprint, it exists until the sprint ends, whatever happens (AC-35, AC-41).
- The sprint's own length decides the check day; a pending length change does not move it (SC AC-25).
- There is never a card for this-sprint planning (AC-27, AC-38, SP AC-60), never one at the end of onboarding (AC-29), and never one before the check day (SC AC-2).

### 2.3 States and copy

Title rule (applies to both states): "Wrap up this sprint" when at least one task is unfinished; "Plan next sprint" when nothing is unfinished and planning has suggestions (AC-32, SC AC-39).

**Full state**, a section of its own, directly below the S-02 header and above the This sprint section (and above the `ContentUnavailableView` in S-02's full-screen empty states, Sprints UX doc 3.6). A plain inset grouped row, not glass (APP-FLOW S-02 item 3). Two sibling buttons:
1. **Main area** (leading, fills the row; opens the flow):
   - Title, `.headline`: "Wrap up this sprint" or "Plan next sprint".
   - Detail, `.subheadline`, secondary label colour, wraps:
     - Wrap variant: "3 tasks to decide · 2 tasks due in the next sprint". Each part is shown only when non-zero: "3 tasks to decide"; "1 task to decide · 1 task due in the next sprint".
     - Plan variant: "2 tasks are due in the next sprint." / "1 task is due in the next sprint."
2. **"Not now"** (trailing, borderless system button, at least 44 × 44pt). At accessibility text sizes it moves below the detail, leading aligned, so neither the title nor the detail is truncated.
- No symbol, no colour, no badge, no count bubble (DESIGN anti-goals).

**Compact state** (D-5 A), the first row of the S-02 list, in its own section at the same place:
- One `NavigationLink`-style row (title, detail, system chevron), at least 44pt tall. No "Not now".
- Title by the title rule; detail is the same text as the full state's detail.
- When nothing is left to show: title "Wrap up this sprint", detail "Nothing left to decide" (APP-FLOW 4.3).
- Examples: "Wrap up this sprint" / "3 tasks to decide"; "Plan next sprint" / "2 tasks are due in the next sprint."; "Wrap up this sprint" / "Nothing left to decide".

### 2.4 Lifecycle
- **Full → Compact** on any of: "Not now"; closing the Wrap-up sheet (S-03) opened from any entry, including the More menu, while a card exists (APP-FLOW S-03 "closing at any point counts as dismissal"); or nothing left to show (every unfinished task decided, by the check or elsewhere, and every suggestion added or skipped).
- **Full → Full** with the other title, live: "Wrap up this sprint" becomes "Plan next sprint" when the last unfinished task is done or decided elsewhere and suggestions remain; the reverse when an unfinished task is added to the sprint.
- **Compact** never returns to full for that sprint (APP-FLOW 4.3). Its title and detail update live when things change, including new arrivals; nothing new raises a new prompt (SC AC-33).
- **Sprint ends** (local midnight after the last day, or the first launch or return on or after the next sprint's first day): the card is gone in any state; undecided tasks are carried (SC AC-27, AC-41; AC-35). No message.
- **Missed sprints:** no card is ever shown for a sprint that has already ended (SP AC-41).
- Dismissal (the compact state) is kept after the app is closed and reopened (PL 3.7, SC 3.7 persistence).

### 2.5 Interactions
- **Tap the main area or the compact row:** opens S-03 by the start rule (section 3.2). This is 1 tap (carry is then 2 taps, APP-FLOW 4.3 tap counts).
- **Tap "Not now":** the card changes to its compact state in place. No toast, no message, no confirmation (AC-12, SC AC-13). It is not an action that changes task data, so it does not end an undo toast held by VoiceOver or Switch Control (APP-FLOW O-1 timing).
- No swipe actions and no context menu on the card or the compact row.
- What the card does for the check: it is the only way into S-03a (SC AC-2: the More menu has no check entry). When something is unfinished, tapping it (full or compact) opens S-03a first; the check's own content, choices and "Nothing left to decide." state are defined in the Check UX doc.

### 2.6 States summary
| Situation | Card |
|---|---|
| Before the check day | None |
| Check day or later, nothing to show, no card yet | None |
| Something unfinished, no dismissal | Full, "Wrap up this sprint" |
| Nothing unfinished, suggestions, no dismissal | Full, "Plan next sprint" |
| Dismissed or flow closed, something left | Compact, title by the rule |
| Everything decided and handled (card exists) | Compact, "Wrap up this sprint" / "Nothing left to decide" |
| Days 1 and 2 of any sprint, sprint 1 included | None (no card for this-sprint planning) |
| Save error on "Not now" | O-5 action variant "Nothing was changed. Try again."; the card stays full |

### 2.7 Accessibility
- Full state: the main area is one element, read "Wrap up this sprint, 3 tasks to decide, 2 tasks due in the next sprint, button" (APP-FLOW 4.3), hint "Opens the sprint check" (Wrap variant) or "Opens planning for the next sprint" (Plan variant). "Not now" is a separate element, label "Not now", hint "Keeps this as a row at the top of My Sprint".
- Compact row: "Wrap up this sprint, Nothing left to decide, button"; the same hints.
- After "Not now", VoiceOver focus moves to the compact row.
- When the card appears, changes title or changes state without the user's action (live updates, midnight), the app posts a layout change, not an announcement, so the prompt is never pushed at the user (vision principle 2).
- Reduce Motion: the card appears and changes state without movement (cross-fade).
- Dynamic Type: title and detail wrap; never truncated; "Not now" stacks below at accessibility sizes.
- Nothing relies on colour; the two variants differ by text.

---

## 3. S-03 Wrap-up flow (sheet), container

**Purpose.** One sheet with one NavigationStack for the check and planning, so the user wraps up and plans in one pass, and can leave at any moment.

### 3.1 Container
- Presented as a sheet at the large detent from S-02. Never on top of another sheet (APP-FLOW 1.3).
- Every step has "Close" in the navigation bar, trailing (system close role; label "Close"). A pushed step also has the system Back button, leading.
- Swipe down closes the sheet like "Close". There is nothing typed to discard, so no O-7.
- Closing at any point counts as dismissal: decisions already made stay applied, no warning, and the card (if it exists) becomes compact (AC-11, AC-12, SC AC-13).
- No summary is shown after closing (PL 3.1).

### 3.2 Start rule (APP-FLOW S-03)
| Entry | Opens on |
|---|---|
| Card (full or compact), something unfinished | S-03a (Check UX doc) |
| Card, nothing unfinished, suggestions exist | S-03b, next-sprint mode, as the root |
| Card, nothing unfinished, no suggestions | S-03a "Nothing left to decide." (Check UX doc) |
| More menu "Plan next sprint" (any day except days 1 and 2 of a sprint after the first) | S-03b, next-sprint mode, as the root |
| More menu "Plan this sprint" (days 1 and 2 of a sprint after the first) | S-03b, this-sprint mode, as the root |

- From S-03a, "Next: plan next sprint" and the "Plan next sprint" button of the "Nothing left to decide." state push S-03b (next-sprint mode) onto the sheet's stack. Back returns to S-03a, which shows its live state.
- When the More menu opens S-03b and something is unfinished, the check is not shown first; the card stays the way to the check.

### 3.3 Closing by itself
- If the sprint the flow is about ends while the sheet is open, the sheet closes at local midnight, or on return to the app if it was in the background. Choices stay applied; undecided tasks are carried. No message (APP-FLOW S-03, SP AC-41).
- S-03b also closes when the mode for the day changes (APP-FLOW Global states): at the rollover (next-sprint mode on the last day becomes this-sprint mode, or simply the next mode) and at the end of day 2 in this-sprint mode. No message.
- Any undo toast raised in the sheet stays after it closes (O-1 hosting and timing).

---

## 4. S-03b Sprint planning

**Purpose.** Suggest the tasks whose deadlines fall inside the sprint being planned and let the user add or skip each one, or add any other task, with the running total in view. Nothing is added unless the user adds it (vision principles 1, 4 and 5). AC-1 to AC-10, AC-14, AC-17 to AC-28, AC-30, AC-31, AC-34, AC-36 to AC-39, AC-42 to AC-44.

### 4.1 Modes
| | Next-sprint mode | This-sprint mode |
|---|---|---|
| When | Every day except days 1 and 2 of a sprint after the first | Days 1 and 2 of a sprint after the first only (AC-27, AC-38) |
| Reached from | Card (start rule) from the check day; More menu "Plan next sprint" any of those days; S-03a | More menu "Plan this sprint" only; no card |
| Planned sprint | The next sprint, with its own length (a pending length change applies, SP AC-7) | The active sprint, from today to its last day |
| Destination of Add and the picker | Next sprint (S-02 Next sprint section) | Active sprint (S-02 This sprint section) (AC-37) |

The mode is fixed while the screen is open; if the day changes the mode, the sheet closes (3.3).

### 4.2 Layout, top to bottom
Copy is shown as next-sprint mode / this-sprint mode.

1. **Navigation bar.** Inline title "Plan next sprint" / "Plan this sprint" (the same words as the More menu entry). Leading: Back when pushed from S-03a, otherwise nothing. Trailing: "Close".
2. **Summary section** (first section of an inset grouped `List`, non-interactive). Placement while scrolling: Decision PL-D3.
   - Range line, `.headline`: "Sun 13 Jan – Sat 26 Jan" / "Today – Sat 26 Jan".
   - Total line, `.subheadline`, secondary: "Next sprint: 6h" / "This sprint: 6h". Zero reads "Next sprint: 0h".
     - Next-sprint mode: the sum of efforts of the tasks already in the next sprint (added by the user, accepted, or carried), the same number as the S-02 "Next sprint" section header. Undecided unfinished tasks of the active sprint are not counted (AC-25, AC-39).
     - This-sprint mode: the sum of efforts of every task in the active sprint, done ones included, the same number as the total of the S-02 effort line ("of 18h"). See PF-2.
     - An effort of 10 ("10h+") follows Decision DS-4 of the Sprints UX doc, so the total looks the same as in S-02.
     - No limit, no warning, no colour, no progress bar (AC-25).
     - Updates live after Add, Undo, the picker and changes made elsewhere.
3. **Section "Due in the next sprint" / "Due in this sprint"** (header text, heading trait). The suggestions, ordered by deadline date, then Firm before Soft on the same date, then creation date (AC-22, AC-36). No count limit (PL 3.2). Each suggestion (section 4.3).
   - When the list is empty, the section is replaced by one of the states in 4.6.
   - There is no "Add all" anywhere (AC-24).
4. **"Add other tasks"** (system button with symbol `text.badge.plus`). It pushes the planning variant of S-04 (section 5). Placement: Decision PL-D2. Shown in every state except "No tasks at all".
5. Nothing to create a task: no "+", no "New task" (AC-30).

### 4.3 Suggestion row
Top to bottom, leading aligned:
1. Title, `.body`, wraps fully, never truncated.
2. Meta line, `.subheadline`, secondary, joined with " · ": effort, deadline type, "Due <date>", bucket name. Examples: "4h · Firm · Due Wed 16 Jan · Work"; "3h · Soft · Due Wed 16 Jan · Home" (AC-5). "Firm" and "Soft" are text, never colour alone (BT AC-26). No done button, no sprint badge (a suggestion is never in a sprint), no "Carried" mark (sending back resets it, SP AC-49).
3. Two buttons, "Add" and "Skip", equal in size and style, neither preselected. Style and position: Decision PL-D1. Each at least 44pt tall.

The row itself is not tappable and has no swipe actions or context menu: no edit sheet may open over the Wrap-up sheet (APP-FLOW 1.3), and planning only adds existing tasks.

### 4.4 Data rule (APP-FLOW S-03b, PL 3.2)
A task is listed only when all hold: not done (AC-4); Firm or Soft deadline, never Someday (AC-3); deadline date inside the planned sprint, last day included (AC-1, AC-2, AC-31): in next-sprint mode the next sprint's dates, so a deadline inside the current sprint is not listed (AC-34) and "Order glasses", due the day after the next sprint, is not listed (AC-2); in this-sprint mode today to the active sprint's last day (AC-36); not in any sprint, carried and accepted tasks included (AC-10); not in Expired (AC-26); not skipped for this planned sprint (AC-7, AC-20).

A skip belongs to the planned sprint, not to the screen: a task skipped in next-sprint planning for sprint 2 is also not suggested in this-sprint planning on days 1 and 2 of sprint 2, because it is the same sprint (PL 3.3 "for that sprint").

### 4.5 Interactions
- **Add** (1 tap): the task joins the planned sprint and keeps its bucket, effort, deadline type and date (AC-6); in My Buckets it shows the badge "Next sprint" or "This sprint" (PL 3.3). The row leaves the list (cross-fade with Reduce Motion), the total updates, and O-1 shows "Added to next sprint" / "Added to this sprint" with "Undo" (AC-23). A task added to the next sprint has no done button until that sprint starts (SP AC-52).
- **Undo** on that toast: the task leaves the sprint it was added to and returns to the suggestions at its ordered position (AC-23), while the sheet is open or after it closed. If the task is no longer eligible when Undo is tapped (for example its deadline has passed and it is now in Expired), it returns to where it belongs today and is not listed (APP-FLOW O-1 "Day change"). The card's counts update.
- **Several Adds in a row:** each has its own toast and its own Undo (D-12 A). With VoiceOver or Switch Control running, the next action that changes data (another Add, a Skip, the picker's Add) ends every live toast; closing the sheet, going Back or moving focus does not (AC-42, AC-44).
- **Skip** (1 tap): the row leaves the list; nothing about the task changes; it stays in its bucket (AC-7). It is not suggested again for this planned sprint, but it can still be added through "Add other tasks", the S-02 picker or O-3, like any other task (AC-20, PL 3.3). No toast (APP-FLOW lists none; see PF-1).
- **Leaving** with suggestions untouched ("Close", swipe down, Back to S-03a): nothing is added, nothing is skipped by record; untouched suggestions are listed again next time (AC-8, PL 3.3 "leaving untouched counts as ignoring"). See note below.
- **"Add other tasks":** pushes section 5.
- **"Done"** in the "All suggestions handled." state: closes the sheet, as "Close".

Note on "leaving untouched counts as ignoring": PL 3.3 and AC-8 require only that nothing is added. This document reads it as "not added", not as a recorded skip, so the suggestions reappear when planning is reopened and the card keeps counting them. This keeps the reopen path of AC-12 and AC-35 useful and changes no FSD outcome.

Tap counts: add a suggestion 1 tap after opening; open from the card 1 tap, so 2 taps from My Sprint when the card opens S-03b directly.

### 4.6 States
- **Suggestions.** As in 4.2.
- **Nothing due** (no suggestion, and none was added from or skipped in the list for this planned sprint): the section is replaced by a message row (`ContentUnavailableView`, symbol `calendar`): "Nothing is due in the next sprint." / "Nothing else is due in this sprint.", with "Add other tasks" (AC-14). Also used when every task with a deadline in the planned sprint is already in a sprint (PL 3.6). Summary section stays.
- **All suggestions handled** (the list is empty and at least one suggestion was added or skipped for this planned sprint): message row "All suggestions handled." with a button "Done" (closes the sheet). "Add other tasks" stays available. No summary of what was done (PL 3.1). If a card exists it is compact; opened again from the card it follows the start rule and shows "Nothing left to decide." (AC-41).
- **No tasks at all** (the app holds no task anywhere: no open task, nothing in Done, nothing in Expired): the summary section is hidden; a full-height `ContentUnavailableView` (symbol `tray`) "No tasks yet. Create tasks with + in My Sprint or My Buckets." The only control is "Close" (PL 3.6, AC-30). This state cannot be reached from the card, because the card needs something to show.
- **Live updates** (AC-18, AC-19, AC-43): the list always reflects current data, including changes made while the sheet is open through an undo toast or at a date evaluation.
  - A deleted task leaves the list; Undo of the deletion brings it back if still eligible (PL 3.8).
  - A task whose deadline moved outside the planned sprint, or to Someday, leaves the list (AC-18); one moved into it appears at its ordered position.
  - A task added to a sprint elsewhere leaves the list.
  - A task accepted earlier whose deadline later moves outside the sprint stays in the sprint and in the total (AC-19).
  - At local midnight or on return: tasks whose deadline passed leave (they are in Expired, AC-26); in this-sprint mode "Today" moves on. If the mode for the day changed, the sheet closes (3.3).
  - When the last suggestion leaves for one of these reasons, the state becomes "Nothing due" or "All suggestions handled" by the rule above. VoiceOver is not interrupted: a layout change is posted, no announcement.
- **Save error** on Add, Skip or Undo: O-5 action variant, title "Couldn't save", message "Nothing was changed. Try again.", buttons "Try Again" and "OK". The row stays as it was; every earlier choice in planning is kept (AC-21).
- **Offline, permissions, relaunch:** identical offline (AC-15); in-app only, no permission (AC-16); added tasks are still in their sprint after relaunch (AC-17), and skips are kept (PL 3.7).

### 4.7 Accessibility
- The navigation title is read first; the summary section is one element with the header trait: "Sunday 13 January to Saturday 26 January. Next sprint: 6 hours." / "Today to Saturday 26 January. This sprint: 6 hours."
- When the total changes, its new value is part of the Add announcement (below); it is not announced separately.
- Each suggestion row is one element: "Tax return. 4 hours, Firm, due Wednesday 16 January. Work." Custom actions on the row: "Add", "Skip".
- The buttons are separate elements labelled with the title: "Add, Tax return", "Skip, Tax return" (APP-FLOW S-03b). Hint for Add: "Adds to the next sprint" / "Adds to this sprint".
- After Add: one high-priority announcement "Tax return, added to next sprint. Next sprint: 10h. Undo available." (combining the row announcement and the O-1 announcement, so VoiceOver speaks once). After Skip: "Tax return, skipped."
- Focus after a row leaves: the next suggestion's row; if it was the last, the state message.
- The section header has the heading trait; the rotor moves between summary, the section and "Add other tasks".
- Dynamic Type: titles, meta lines, the summary and messages wrap and are never truncated; the two buttons stack vertically at full width at accessibility sizes. Every control is at least 44pt.
- Reduce Motion: rows leave with a cross-fade. Increase Contrast and Reduce Transparency: no glass is used in the list; O-1 follows APP-FLOW.
- Everything is reachable with VoiceOver alone and with Switch Control; there is no gesture-only action.

---

## 5. S-04 Add tasks picker, planning variant (pushed)

**Purpose.** Add any other open task, with or without a deadline, to the sprint being planned, without leaving the flow. AC-9, AC-10, AC-20, AC-30, AC-37.

Everything not listed here is as the Sprints UX doc section 4 (list, grouping, ordering, rows, multi-select, empty states, live changes, save error).

Differences:
- Pushed onto the Wrap-up sheet's NavigationStack (no sheet on a sheet). Leading: system Back ("Plan next sprint" / "Plan this sprint"), which acts as Cancel: nothing is added and the selection is dropped, without a question. Trailing: "Close", which closes the whole sheet (3.1) and adds nothing.
- No segmented control. In its place, a caption pinned below the navigation bar, `.footnote`, secondary: "Adds to the next sprint" / "Adds to this sprint" (APP-FLOW S-04). VoiceOver reads it first after the title.
- The list includes current suggestions and skipped tasks, because they are in no sprint (AC-20). It excludes every task already in a sprint, so nothing can be added twice (AC-10).
- Bottom toolbar button as in the Sprints UX doc: "Add tasks" (disabled), "Add 1 task", "Add 3 tasks".
- On "Add n tasks": the tasks join the planned sprint (next sprint, or the active sprint in this-sprint mode, AC-9, AC-37); the picker pops back to S-03b; any added task that was a suggestion leaves the list; the total updates. No toast (as the S-02 picker, SP AC-34). VoiceOver: "3 tasks added to next sprint. Next sprint: 13h." / "… added to this sprint. This sprint: 21h."
- A picker Add is an action that changes data, so it ends undo toasts held by VoiceOver or Switch Control (APP-FLOW O-1).
- If the sheet closes by itself (3.3) while the picker is open, nothing is added.

---

## 6. Overlays used by this feature

- **O-1 Undo toast** (APP-FLOW O-1): "Added to next sprint" / "Added to this sprint" with "Undo", after Add only. Hosted above the sheet, just above the sheet's bottom-most bar (the bottom toolbar if Decision PL-D2 A is chosen, otherwise the bottom safe area), and it stays when the sheet closes, the user goes Back or switches tabs. Timing: 6 seconds; with VoiceOver or Switch Control until the next action that changes data (AC-42, AC-44). Skip has no toast.
- **O-5 Save error alert**, action variant "Nothing was changed. Try again." for Add, Skip, Undo, the picker's Add and the card's "Not now".
- No other overlay appears in planning. O-2 is never raised here (planning adds only to a sprint), O-3 and O-7 are not used.

---

## 7. Time and open screens

| Open | At a date evaluation (launch, return from the background, local midnight; AC-43) |
|---|---|
| S-02 with the card | The card appears, changes title or state, or goes (section 2). |
| S-03b, same mode | Suggestions re-evaluated; expired tasks leave; "Today" moves in this-sprint mode. |
| S-03b, mode changed or sprint ended | The sheet closes; no message (3.3). |
| S-04 planning variant | As S-03b; tasks that expired leave the list and the selection. |
| O-1 after Add | Stays; Undo restores to where the task belongs today. |

Clock or time zone changes are evaluated against the new today; no task returns from Expired (PL 3.2).

---

## 8. Flows

### 8.1 Card lifecycle (detail of APP-FLOW 4.3)

```mermaid
stateDiagram-v2
    [*] --> Hidden: sprint starts
    Hidden --> Hidden: before the check day, or nothing to show
    Hidden --> FullWrap: check day or later, something unfinished
    Hidden --> FullPlan: check day or later, nothing unfinished, suggestions
    FullWrap --> FullPlan: last unfinished task decided elsewhere, suggestions remain
    FullPlan --> FullWrap: unfinished task added to the sprint
    FullWrap --> Compact: Not now, or flow closed
    FullPlan --> Compact: Not now, or flow closed
    FullWrap --> CompactNothing: nothing left to show
    FullPlan --> CompactNothing: nothing left to show
    Compact --> CompactNothing: everything decided and handled
    CompactNothing --> Compact: something new arrives, title by the rule
    Hidden --> [*]: sprint ends
    FullWrap --> [*]: sprint ends, undecided carried
    FullPlan --> [*]: sprint ends
    Compact --> [*]: sprint ends, undecided carried
    CompactNothing --> [*]: sprint ends
```

### 8.2 Planning

```mermaid
flowchart TD
    C([Card, start rule 2]) --> NM[S-03b next-sprint mode]
    K([S-03a Next or Plan next sprint]) -- push --> NM
    M1([More menu, Plan next sprint]) --> NM
    M2([More menu, Plan this sprint<br/>days 1-2, sprint 2 or later]) --> TM[S-03b this-sprint mode]
    NM --> L{Suggestions?}
    TM --> L
    L -- Yes --> S[Suggestion rows, Add and Skip]
    L -- None, none handled --> ND[Nothing due message<br/>Add other tasks]
    L -- None, some handled --> AH[All suggestions handled<br/>Done, Add other tasks]
    L -- No tasks in the app --> NT[No tasks yet, Close only]
    S -- Add --> AD[Task joins the planned sprint<br/>row leaves, total updates<br/>O-1 Added to ... sprint]
    AD -- Undo --> S
    S -- Skip --> SK[Row leaves, not suggested again<br/>for this sprint, no toast]
    AD --> L
    SK --> L
    S -- Add other tasks --> P[S-04 pushed, destination fixed]
    ND -- Add other tasks --> P
    AH -- Add other tasks --> P
    P -- Add n tasks --> L
    P -- Back --> L
    S -- Close or swipe down --> X([Sheet closes, choices kept<br/>untouched suggestions not added<br/>card compact if it exists])
    AH -- Done --> X
    ND -- Close --> X
    NT -- Close --> X
    S -. day changes mode or sprint ends .-> X
```

---

## 9. Exact copy

| Where | Copy |
|---|---|
| Card title | "Wrap up this sprint" · "Plan next sprint" |
| Card detail, Wrap | "3 tasks to decide · 2 tasks due in the next sprint" · "1 task to decide" · "1 task due in the next sprint" (each part only when non-zero) |
| Card detail, Plan | "2 tasks are due in the next sprint." · "1 task is due in the next sprint." |
| Card button | "Not now" |
| Compact, nothing left | "Wrap up this sprint" / "Nothing left to decide" |
| S-03b title | "Plan next sprint" · "Plan this sprint" |
| Range | "Sun 13 Jan – Sat 26 Jan" · "Today – Sat 26 Jan" |
| Total | "Next sprint: 6h" · "This sprint: 6h" |
| Section header | "Due in the next sprint" · "Due in this sprint" |
| Row buttons | "Add" · "Skip" |
| Picker entry | "Add other tasks" |
| Nothing due | "Nothing is due in the next sprint." · "Nothing else is due in this sprint." |
| All handled | "All suggestions handled." with "Done" |
| No tasks | "No tasks yet. Create tasks with + in My Sprint or My Buckets." |
| Toast | "Added to next sprint" · "Added to this sprint", with "Undo" |
| Picker caption | "Adds to the next sprint" · "Adds to this sprint" |
| Toolbar | "Close" |
| Save error | "Couldn't save" / "Nothing was changed. Try again." / "Try Again", "OK" |

---

## 10. Decisions for the product owner

Undecided by APP-FLOW.md and the FSD. No option changes FSD behaviour. No option is picked.

**PL-D1. Style and position of "Add" and "Skip" on a suggestion.**
- A. Two equal borderless buttons below the meta line, side by side, stacking at accessibility sizes: the same pattern as the check's three buttons (D-6 A).
  - Pro: one pattern across the whole Wrap-up flow; full-width targets; the title gets the full row width.
  - Con: each suggestion is taller, so fewer fit on screen; "Add" does not stand out from "Skip".
- B. Two compact bordered buttons (system `.bordered`, "Add" with symbol `plus`, "Skip" text only) trailing on the title's first line; below the meta line at accessibility sizes.
  - Pro: compact rows, more suggestions visible at once; looks like familiar "Get" style row actions.
  - Con: a different pattern from the check one screen earlier; long titles wrap into a narrower column next to the buttons.

**PL-D2. Where "Add other tasks" sits.**
- A. In a bottom toolbar of S-03b, as a full-width borderless button, always visible (the check has its "Next" button in the same place).
  - Pro: reachable without scrolling past a long list; consistent position across the flow; the undo toast sits just above it.
  - Con: a permanent bar uses vertical space; it competes visually with the suggestion buttons.
- B. As the last row of the list, below the suggestions section (or inside the empty-state message).
  - Pro: calmer; reads as "and also…" after the suggestions, matching the FSD order of thought.
  - Con: with many suggestions the user must scroll to the end to find it.

**PL-D3. Whether the range and total stay in view while scrolling.**
- A. As the first list section; it scrolls away with the list (same as Decision DS-1 A of the Sprints UX doc).
  - Pro: two full lines at every text size, never clipped; simplest.
  - Con: the running total (US-7) is out of sight after scrolling, exactly when the user is adding tasks further down; the VoiceOver announcement still says it.
- B. As the navigation subtitle (`navigationSubtitle`): "Sun 13 Jan – Sat 26 Jan · Next sprint: 6h", always visible.
  - Pro: the total is always in view while adding; very native in iOS 26.
  - Con: one line, which may clip at accessibility sizes (not a task title, so DESIGN rule 6 is not broken); if DS-1 B is not chosen for S-02, the two screens differ.

---

## 11. Proposed FSD changes

Not applied here; the screens follow the FSD as written until decided.

- **PF-1. Undo after "Skip".** PL 3.3 defines an undo toast for accept only, and a skipped task is not suggested again for that sprint. A mistaken tap on "Skip" (next to "Add") cannot be reversed in planning; the task can still be added through the picker, but it never returns to the suggestions. Proposal: show an O-1 undo toast "Skipped “Tax return”" with "Undo", which returns the task to the suggestions; same timing as every undo toast. If kept as written, nothing in this document changes (no toast).
- **PF-2. Total in this-sprint planning.** PL 3.2 and AC-25 define the total for next-sprint planning only ("tasks already in the next sprint"). For this-sprint planning the FSD says only "the total effort of the planned sprint". Proposal: state that in this-sprint planning the total counts every task in the active sprint, done ones included, the same total as My Sprint's effort line. Until decided, this document uses that reading (4.2).
- **PF-3. "Leaving untouched counts as ignoring."** PL 3.3 says untouched suggestions count as ignored, and ignored tasks are "not suggested again for that sprint". Read together, closing planning once would remove every untouched suggestion for good, which would empty the card's reopen path (AC-12, AC-35) and make the card go to "Nothing left to decide" on the first Close. Proposal: state that leaving untouched means "not added" (AC-8) and that only an explicit Skip stops a task from being suggested again for that sprint. Until decided, this document uses that reading (4.5 note). If the product owner reads it the other way, closing S-03b records every listed suggestion as skipped and the card counts drop to zero.

---

## 12. AC coverage

| AC | Covered by |
|---|---|
| AC-1 | 4.4 data rule; 4.2 item 3 |
| AC-2 | 4.4 (last day included; "Order glasses" not listed) |
| AC-3 | 4.4 Someday never listed |
| AC-4 | 4.4 not done |
| AC-5 | 4.3 meta line with "Firm" |
| AC-6 | 4.5 Add, attributes kept, S-02 Next sprint section |
| AC-7 | 4.5 Skip; 4.4 not listed again |
| AC-8 | 4.5 Leaving; PF-3 |
| AC-9 | Section 5, destination fixed |
| AC-10 | 4.4; section 5 excludes tasks in a sprint |
| AC-11 | 3.1 Close; 3.3 sprint end |
| AC-12 | 2.4 Full → Compact; 2.5 "Not now" no warning |
| AC-13 | 2.2 card optional; S-02 and S-04 per Sprints UX doc |
| AC-14 | 2.2 no card when nothing to show; 4.6 "Nothing due" |
| AC-15 | 4.6 offline |
| AC-16 | 4.6; 2.2 in-app only |
| AC-17 | 4.6 relaunch |
| AC-18 | 4.6 live updates |
| AC-19 | 4.6 live updates (stays in the sprint) |
| AC-20 | 4.5 Skip; section 5 lists skipped tasks |
| AC-21 | 4.6 save error |
| AC-22 | 4.2 item 3 ordering |
| AC-23 | 4.5 Add and Undo; section 6 |
| AC-24 | 4.2 item 3, no "Add all" |
| AC-25 | 4.2 total line, next-sprint mode |
| AC-26 | 4.4 not in Expired; 4.6 midnight |
| AC-27 | 4.1 modes; 3.2 More menu "Plan this sprint"; 2.2 no card |
| AC-28 | 3.2 More menu entries open the same S-03b |
| AC-29 | 2.2 no card after onboarding |
| AC-30 | 4.2 item 5; 4.6 "No tasks yet", Close only |
| AC-31 | 4.4 last day included |
| AC-32 | 2.3 title rule; 3.2 start rule |
| AC-33 | 2.2 check day |
| AC-34 | 4.4 next-sprint mode excludes current-sprint deadlines |
| AC-35 | 2.4 compact until sprint end, gone after |
| AC-36 | 4.1; 4.4 this-sprint range; 4.2 ordering |
| AC-37 | 4.1; section 5 destination active sprint |
| AC-38 | 4.1; 2.2 no card for this-sprint planning |
| AC-39 | 4.2 total excludes undecided tasks |
| AC-40 | 2.2 card appears later, full state |
| AC-41 | 2.4 compact "Nothing left to decide"; 4.6 "All suggestions handled" |
| AC-42 | 4.5 several Adds; section 6 timing |
| AC-43 | Section 7; 4.6 live updates; 3.3 |
| AC-44 | 4.5; section 6: Close and Back keep the toast, a data change ends it |

All 44 PL ACs are covered. Card ACs of other FSDs covered in section 2: SC AC-1, AC-2, AC-13, AC-14, AC-15, AC-21, AC-25, AC-27, AC-33, AC-38, AC-39, AC-41, AC-43, AC-44, AC-46; SP AC-41, AC-51, AC-58, AC-59, AC-60.
