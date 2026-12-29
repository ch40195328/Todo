# UX: Sprint Check

Status: Draft

Inputs (all verified "Status: Approved"): `docs/fsd/sprint-check.md` (SC, AC-1 to AC-50), `docs/design/ux/APP-FLOW.md`, `docs/design/DESIGN.md`, `docs/DECISIONS.md` (entries of 2026-12-28). For consistency of shared screens (all Draft): `docs/design/ux/buckets-and-tasks.md` ("BT UX doc"), `docs/design/ux/sprints.md` ("Sprints UX doc"), `docs/design/ux/sprint-planning.md` ("Planning UX doc") and `docs/design/ux/expired-bucket.md` ("Expired UX doc").

APP-FLOW.md is law for navigation, screen IDs, presentation rules, decided options (D-1 to D-19, P-1 to P-11, OP-1 to OP-3) and the copy it already defines (S-03, S-03a, 4.3, 4.5). This document adds per-screen detail and reopens nothing, including the decided SC-D1 to SC-D3 (section 9). AC IDs without a prefix are SC ACs. Other FSDs keep their prefix (BT, SP, PL, EX).

**Not respecified here.** The wrap-up card (full and compact states, copy, counts, lifecycle, "Not now") and the S-03 container (sheet, Close, swipe down, start rule, closing by itself) are owned by the Planning UX doc, sections 2 and 3.

**Example data.** The same as the Planning UX doc. Sprint 1 runs Sun 30 Dec to Sat 12 Jan (14 days); its check day (day 13) is Fri 11 Jan, "today" unless stated. Sprint 2 runs Sun 13 Jan to Sat 26 Jan (check day Fri 25 Jan); sprint 3 Sun 27 Jan to Sat 9 Feb; sprint 4 Sun 10 Feb to Sat 23 Feb (check day Fri 22 Feb). Buckets "Inbox", "Work", "Home". Nothing is due before Fri 11 Jan, so no example task is in Expired on that day.
- "Call bank": 2h, Firm, due Sat 12 Jan, Work, This sprint, unfinished.
- "Send invoice": 1h, Soft, due Sat 12 Jan, Work, This sprint, unfinished.
- "Draft report": 5h, Soft, due Tue 15 Jan, Work, This sprint, unfinished.
- "Book dentist": 1h, Someday, Home, Next sprint section (added, not carried).
- No-sprint tasks ("Tax return", "Renew passport" and others) as in the Planning UX doc; they matter here only for the card.

The card on Fri 11 Jan reads "Wrap up this sprint" / "3 tasks to decide · 2 tasks due in the next sprint". A task can only be carried from sprint 1 on, so "Carried…" marks appear from sprint 2 on. Dates use the device locale's format.

---

## 1. Screens and elements covered

| ID | Name | Ownership |
|---|---|---|
| S-03a | Sprint check: list, three choices per task, states | Owned |
| Check row | The shared task row, check variant | Owned |
| Carried marker | "Carried once" / "Carried 2 times" and when the count changes | Owned (text and rules); its place in My Sprint rows: Sprints UX doc 3.3 |
| Rollover, check side | Undecided tasks at sprint end and after missed sprints | Owned for the check outcome; rest of S-02 rollover: Sprints UX doc 3.6, APP-FLOW 4.5 |
| O-5 | Save error alert, action variant | Shared |

Referenced only: card and S-03 (Planning UX doc 2, 3), S-03b (Planning UX doc 4), S-02 and its rows (Sprints UX doc 3), S-08 (BT UX doc 2), O-1 (APP-FLOW O-1), S-10 to S-12 (Expired UX doc).

---

## 2. S-03a Sprint check

**Purpose.** Bring up every unfinished task of the active sprint near its end and let the user decide, task by task: done, carried into the next sprint, or sent back to its bucket. Nothing is decided for the user while the sprint is active, and leaving loses nothing (vision principles 1, 4, 5).

### 2.1 How it is reached
- Only from the card, full or compact, by the S-03 start rule (Planning UX doc 3.2): S-03a when something is unfinished; S-03a "Nothing left to decide." when nothing is unfinished and planning has no suggestions; S-03b directly when nothing is unfinished and suggestions exist (AC-1, AC-14, AC-15, AC-39, AC-41, AC-44).
- No other entry: the More menu opens planning only, and nothing offers the check before the check day (AC-2). It is in-app only, with no notification and no permission (AC-21). S-03a is always the root of the sheet.

### 2.2 Layout, top to bottom (populated)
1. **Navigation bar.** Inline title "Wrap up this sprint". No leading item. Trailing "Close".
2. **Inset grouped `List`, one section.**
   - **Header** (sentence case, `textCase(nil)`, `.subheadline`, secondary, wraps): "Choose what happens to each unfinished task. Carry moves it to the next sprint now. Anything you leave is carried when this sprint ends."
   - **Rows:** one check row per unfinished task (2.3), ordered (AC-32): deadline date, soonest first; Someday last; on the same date Firm before Soft; on the same date and type, oldest created first. Example: "Call bank" (Firm, Sat 12 Jan), "Send invoice" (Soft, Sat 12 Jan), "Draft report" (Tue 15 Jan).
   - **Footer** (`.footnote`, secondary): "Done tasks need no decision."
   - No count, no hours total, no progress, no effort warning (SC 3.2).
3. **Bottom toolbar:** one full-width system button, standard style: "Next: plan next sprint". Always enabled; undecided tasks just remain. Pushes S-03b in next-sprint mode. Hidden in the "Nothing left to decide." state (SC-D2).

What the list holds (AC-3, AC-31): exactly the not-done tasks of the active sprint (S-02's This sprint section). Not listed: done tasks, Next sprint tasks, tasks in no sprint, tasks in Expired.

### 2.3 Check row
The shared task row (Sprints UX doc 3.3) without the done button and without a sprint badge:
1. **Title**, `.body`, wraps, never truncated.
2. **Meta line**, `.subheadline`, secondary, joined with " · " (AC-4): effort, deadline type, "Due <date>" for Firm or Soft, bucket, and the carried marker when the count is above zero (section 3). Examples: "2h · Firm · Due Sat 12 Jan · Work"; "1h · Soft · Due Sat 12 Jan · Work"; sprint 4: "1h · Someday · Home · Carried once". "Firm" and "Soft" are text, never colour alone. Tasks due just after the sprint ends get no highlight (SC 3.5).
3. **The three choices** (D-6 A), in this order: "Done", "Carry to next sprint", "Send back to bucket". Text only, no symbols (SC-D1). Three borderless system buttons with the same style, size, weight and accent tint; none preselected, emphasised, prominent or destructive; "Send back to bucket" is not red (AC-28). Side by side at equal widths (labels may wrap to two lines); if they do not fit, and always at accessibility sizes, they stack full width in the same order (`ViewThatFits`). Each at least 44pt tall.

The row itself is not tappable: no swipe actions, no context menu, no edit or delete (AC-37). No sheet opens over the Wrap-up sheet.

### 2.4 Interactions
Each choice is one tap, applies at once, to that task only (AC-10, AC-12). No confirmation, no undo toast (AC-36), no "carry all".

| Choice | What happens | Where the task is now | Changing it later |
|---|---|---|---|
| **Done** | Marked done, as with the S-02 done button (AC-5). | S-02 Done section. | Tap its checkmark in Done: unfinished again and listed in the check again (AC-34). Tapping the row opens its details; it stays done. |
| **Carry to next sprint** | Placed in the next sprint; count +1, this carry included (AC-6, AC-29). Bucket, effort, deadline type and date unchanged (AC-19). | S-02 Next sprint section with its marker; the header hours grow ("Next sprint · starts Sun 13 Jan · 2h" after carrying "Send invoice"; "+" when a 10h+ task is included, DS-4); S-08 badge "Next sprint" (AC-8). No done button until that sprint starts (AC-47). | "Send back to bucket" on its Next sprint row (AC-30); count resets. |
| **Send back to bucket** | Out of the sprint; not done, not deleted, attributes unchanged; count reset to 0 (AC-9, AC-19, AC-40). | Its bucket (S-08), no badge, no mark. Still subject to its deadline. | Add it to a sprint again; it starts with no mark. |

On every choice:
- The row leaves (system row removal; cross-fade with Reduce Motion). Its buttons are disabled from the tap until it has gone, so a double tap applies one choice. Other rows stay usable.
- Behind the sheet the card count, S-02 sections, effort line and Next sprint header update live.
- A choice changes data, so it ends any undo toast held by VoiceOver or Switch Control (APP-FLOW O-1). Without assistive technology it ends no toast.
- When the last row leaves, the screen changes in place to "Nothing left to decide." (2.5).

Other interactions:
- **"Next: plan next sprint":** pushes S-03b; Back returns to S-03a in its live state.
- **"Close" or swipe down:** closes the sheet; choices stay applied; no warning (AC-13); the card becomes compact. Reopening shows the tasks still undecided (AC-14).
- Tap counts from My Sprint on the check day: carry, done or send back = card + choice = 2.

### 2.5 States
- **Populated:** 2.2; no length limit, scrolls.
- **Partly decided:** fewer rows; decided tasks are not shown, greyed or summarised.
- **Nothing left to decide** (AC-24, AC-44; SC 3.7): one state for "all decided now", "reopened when all was decided" and "opened when nothing is unfinished". Header, rows and footer are replaced by a `ContentUnavailableView`: symbol `checkmark.circle` (secondary, no animation, no celebration), title "Nothing left to decide.", one borderless button "Plan next sprint" that pushes S-03b in next-sprint mode. No description, counts or summary. The bottom toolbar is hidden (SC-D2). "Close" stays.
- **A task arrives** (AC-33): an unfinished task joins the sprint (Undo of a deletion, an un-done task, a task added in S-02 before reopening). It appears at its ordered position; "Nothing left to decide." returns to the populated layout. No new prompt.
- **Live changes** (AC-16 to AC-18, AC-42, AC-45, AC-48; SC 3.6), always current data:
  - edited title, effort, deadline or bucket: new values, moved to its new position (AC-18);
  - deleted, or its bucket deleted: the row leaves (AC-17); Undo of that deletion (O-1, above the sheet) brings it back if still unfinished and in the sprint (AC-42, AC-45);
  - marked done elsewhere: leaves (AC-16);
  - expired at a date evaluation: leaves silently (AC-31);
  - the last row leaving for any reason gives "Nothing left to decide.".
  These come from outside S-03a: an O-1 Undo, a date evaluation, or changes in S-02 between closing and reopening.
- **Day change, same sprint** (AC-46): expired tasks leave; the rest stays as it was.
- **Sprint ended while open:** the sheet closes (Planning UX doc 3.3); undecided tasks are carried (section 4). No message.
- **Save error** (AC-23): O-5 action variant, "Couldn't save" / "Nothing was changed. Try again." with "Try Again" (retries the same choice for the same task) and "OK" (the row stays, buttons enabled). Earlier choices stay applied.
- **Offline and relaunch:** works offline exactly as online (AC-20); choices survive relaunch, and reopening lists only the undecided tasks (AC-22).
- **Nothing changes by itself** while the sprint is active, however long the check stays open or unopened (AC-11, AC-26).

### 2.6 Accessibility
- **Reading order:** title, header, then per task the row element and its three buttons, then the footer, "Next: plan next sprint" (when shown), "Close".
- **Row element** (title and meta line, not a button): "Call bank. 2 hours, Firm, due Saturday 12 January. Work." Carried: "… Home. Carried once." Effort 10: "10 hours or more". Someday: "Someday, no deadline".
- **Custom actions on the row element:** "Done", "Carry to next sprint", "Send back to bucket". No edit or delete (AC-37).
- **Buttons**, separate elements labelled with the title: "Done, Call bank", "Carry to next sprint, Call bank", "Send back to bucket, Call bank". Hints: "Moves it to Done in this sprint." / "Moves it to the next sprint now." / "Takes it out of the sprint. It stays in Work."
- **After a choice**, one announcement: "Call bank, marked done" / "Call bank, carried to next sprint" / "Call bank, sent back to Work"; after the last: "… Nothing left to decide." Focus moves to the next row element, or to the state title if none is left.
- **Changes not made by the user:** layout change, no announcement; if the focused row leaves, focus moves to the next row or the state title.
- **Toolbar button:** hint "Undecided tasks stay in this sprint." **State title** has the header trait; "Plan next sprint" hint "Opens planning for the next sprint".
- Switch Control: every choice is a plain button. Dynamic Type: all text wraps; choices stack at accessibility sizes; the screen scrolls. Targets at least 44pt. Reduce Motion: cross-fades. No glass in the list; system label colours. The choices differ by text only.

---

## 3. Carried marker and count

**Purpose.** Show without judgement that a task was carried and how many times (AC-29, SP AC-40). No guilt, no streaks.

### 3.1 Copy and style
- Count 1 "Carried once"; 2 or more "Carried 2 times", "Carried 3 times", with no limit and no other wording at high counts. Count 0: nothing.
- Last part of the meta line, after the bucket, same font, size and secondary colour. No symbol, colour, badge, bold or message. VoiceOver reads it at the end of the row element.

### 3.2 Where it shows (SC-D3)
- My Sprint (S-02 rows in This sprint, Next sprint and Done) and the check rows. Nowhere else: not on My Buckets (S-08) rows, which show the sprint badge only, not in the Task editor, S-03b, S-04, or Expired screens.

### 3.3 When the count changes

| Event | Count |
|---|---|
| "Carry to next sprint" in the check | +1 at the choice; the Next sprint row shows it at once (AC-6, AC-29) |
| Sprint ends, task unfinished and undecided | +1, shown in the new This sprint section (AC-7, AC-27) |
| Opened after missed sprints, task unfinished and undecided | +1 once, however many sprints passed (AC-35) |
| Task moves into the new sprint from the Next sprint section, at rollover or after missed sprints | unchanged: no new carry; a carried task keeps its count, an added one has none (AC-35, AC-49) |
| "Send back to bucket", from the check or S-02 | reset to 0 (AC-40, SP AC-49) |
| Expires (leaves a sprint for Expired) | reset to 0; no mark if it later returns to a sprint (AC-50) |
| Done, un-done, edited | unchanged (AC-19) |
| Deleted, then Undo (task or bucket) | restored with its count |

---

## 4. Undecided tasks at sprint end, and missed sprints

**Purpose.** Keep the promise that nothing is lost, without telling the user off or interrupting (SC 3.4; DESIGN "neutral about the past").

### 4.1 Sprint end (AC-7, AC-27, AC-50)
At local midnight after the last day, or the first launch or return on or after the next sprint's first day, in the APP-FLOW 4.5 order:
1. Tasks whose deadline passed undone go to Expired, count reset to 0; not carried.
2. Every remaining unfinished undecided task is carried: count +1. None is marked done, deleted or dropped.
3. Done clears; Next sprint tasks join This sprint with their count unchanged.
4. An open Wrap-up sheet closes; the card is gone.

Example. On Fri 11 Jan the user marks "Call bank" done, carries "Send invoice" ("Carried once", Next sprint) and leaves "Draft report". On Sun 13 Jan S-02 shows header "Day 1 of 14, last day Sat 26 Jan" and in This sprint:
- "Draft report", "5h · Soft · Due Tue 15 Jan · Work · Carried once" (carried by the app);
- "Book dentist", "1h · Someday · Home", no mark.
"Send invoice" (due Sat 12 Jan) is in Expired, with no mark; its count is 0, so if extended and added to a sprint again it shows no mark (AC-50).

No screen, banner, alert, toast or summary about the rollover. The marker is the only sign, and it reads the same whether the user or the app carried. Each carried task can be sent back from its row at once (Sprints UX doc 3.3) or marked done. VoiceOver: layout change, no announcement.

### 4.2 Missed sprints (AC-35, AC-49; SP AC-41, AC-57)
- The check and card of a passed sprint are never shown; nothing asks the user to review missed sprints.
- The current sprint is the one containing today. Undecided unfinished tasks of the last sprint the user had are carried into it once.
- Tasks that were in a passed sprint's Next sprint section are in This sprint with no new carry; a carried one keeps its count (AC-49).
- Tasks whose deadline passed meanwhile are in Expired, count 0.
- S-02 looks the same as a normal rollover (Sprints UX doc 3.6). No text about missed sprints.

Example. In sprint 2 "Book dentist" is in This sprint. On its check day, Fri 25 Jan, the user carries it ("Carried once", Next sprint) and leaves any other task undecided. The app is next opened on Wed 13 Feb (day 4 of sprint 4; sprints 2 and 3 passed unseen):
- "Book dentist" is in This sprint, "1h · Someday · Home · Carried once": no new carry, count still 1 (AC-49).
- A task left undecided in sprint 2 with no earlier count shows "Carried once", not "Carried 2 times".
- Header "Day 4 of 14, last day Sat 23 Feb". No card (sprint 4's check day is Fri 22 Feb).

---

## 5. After the last choice

1. The last row leaves; S-03a shows "Nothing left to decide." with the bottom toolbar hidden (2.5, SC-D2). VoiceOver announces the last choice and the state.
2. The user taps "Plan next sprint" to go to S-03b (suggestions, "Nothing is due in the next sprint." or "All suggestions handled."; Planning UX doc 4.6), or "Close" / swipe down to leave. No summary (AC-24).
3. The card behind the sheet (Planning UX doc 2.3, 2.4):
   - suggestions remain: it reads "Plan next sprint" / "2 tasks are due in the next sprint."; it becomes compact on Close. Closing planning decides nothing: untouched suggestions stay suggestions and the card keeps counting them; only an explicit Skip removes one.
   - nothing left to show: compact "Wrap up this sprint" / "Nothing left to decide"; opening it shows S-03a "Nothing left to decide." (AC-44).
   - It stays until the sprint ends.
4. A task that later becomes unfinished in the sprint updates the card copy and is listed when S-03a is opened; no new prompt (AC-33).
5. Decided tasks are where they went: Done, Next sprint ("Carried …") or their bucket. Nothing else changes before the sprint ends (AC-26).

---

## 6. Overlays and time

- **No undo toast for a choice** (AC-36); the opposite action changes it (2.4).
- **O-1 Undo toast** raised elsewhere (for example "Deleted “Call bank”" from S-02): it stays above the sheet, above the bottom toolbar; Undo restores the task into the list (AC-42). With VoiceOver or Switch Control it stays until the next action that changes data, including any check choice; closing the sheet or moving focus does not end it (AC-45, AC-48). Deleting a bucket ends the pending undo toasts of its tasks, so such a task cannot return to the check; the bucket deletion's own Undo restores its tasks with their sprint membership, and unfinished ones are listed again.
- **O-5** action variant (2.5, AC-23). O-2, O-3, O-6 and O-7 are not used.

| Open at a date evaluation (launch, return, local midnight; AC-46) | Result |
|---|---|
| S-02, from the check day on | The card appears if there is something to show |
| S-03a, same sprint | Expired tasks leave silently; "Nothing left to decide." if none remain |
| S-03a, sprint ended | Sheet closes; undecided carried (section 4) |
| S-02 after the sprint ended | Rollover or missed-sprint state (section 4) |

The check day uses the active sprint's own length, whatever length is pending (AC-25, AC-38: day 6, 13, 19 or 26, always before the last day). Clock and time zone changes do not move sprint dates.

---

## 7. Flows

### 7.1 The check

```mermaid
flowchart TD
    CARD([Card, full or compact]) --> R{Anything unfinished?}
    R -- Yes --> L[S-03a list<br/>by date, Firm first, oldest first]
    R -- No, no suggestions --> N[S-03a Nothing left to decide.<br/>no bottom bar]
    R -- No, suggestions --> PL[S-03b, Planning UX doc]
    L --> C{Per task, one tap}
    C -- Done --> D1[Row leaves<br/>task in Done]
    C -- Carry to next sprint --> D2[Row leaves<br/>Next sprint, count plus 1]
    C -- Send back to bucket --> D3[Row leaves<br/>in its bucket, count 0]
    C -- Save fails --> ER[O-5, row stays<br/>earlier choices kept]
    ER --> L
    D1 --> A{Rows left?}
    D2 --> A
    D3 --> A
    A -- Yes --> L
    A -- No --> N
    N -. unfinished task arrives .-> L
    L -- Next: plan next sprint --> PL
    N -- Plan next sprint --> PL
    PL -- Back --> L
    L -- Close or swipe down --> X([Sheet closes, choices kept<br/>card compact])
    N -- Close --> X
    L -. sprint ends .-> E([Sheet closes, undecided carried])
```

### 7.2 Sprint end and missed sprints

```mermaid
flowchart TD
    S([Sprint ends: midnight, launch or return]) --> E1[Deadline passed undone:<br/>to Expired, count 0]
    E1 --> U[Undecided unfinished tasks<br/>carried once, count plus 1<br/>also after missed sprints]
    U --> NS[Next sprint tasks join This sprint<br/>no new carry, count kept]
    NS --> DC[Done clears<br/>sheet closes, card gone]
    DC --> V[S-02 This sprint<br/>Carried once or Carried n times<br/>no message]
    V --> ACT{User, optional}
    ACT -- Send back to bucket --> B[In its bucket, count 0]
    ACT -- Done --> D[Done section]
```

---

## 8. Exact copy

| Where | Copy |
|---|---|
| Title | "Wrap up this sprint" |
| Section header | "Choose what happens to each unfinished task. Carry moves it to the next sprint now. Anything you leave is carried when this sprint ends." |
| Section footer | "Done tasks need no decision." |
| Choices | "Done" · "Carry to next sprint" · "Send back to bucket" |
| VoiceOver labels | "Done, Call bank" · "Carry to next sprint, Call bank" · "Send back to bucket, Call bank" |
| Hints | "Moves it to Done in this sprint." · "Moves it to the next sprint now." · "Takes it out of the sprint. It stays in Work." · toolbar "Undecided tasks stay in this sprint." · "Opens planning for the next sprint" |
| Announcements | "Call bank, marked done" · "Call bank, carried to next sprint" · "Call bank, sent back to Work"; last: "… Nothing left to decide." |
| Bottom toolbar | "Next: plan next sprint" |
| Complete state | "Nothing left to decide." with "Plan next sprint" |
| Navigation bar | "Close" |
| Carried marker | "Carried once" · "Carried 2 times" (and higher) |
| Save error | "Couldn't save" / "Nothing was changed. Try again." / "Try Again", "OK" |

---

## 9. Decided

The earlier open choices and proposed FSD changes are settled; see `docs/DECISIONS.md`, 2026-12-28:
- "UX specs: choices": SC-D1 (text-only choices; 2.3), SC-D2 (bottom bar hidden in "Nothing left to decide."; 2.5), SC-D3 (marker in My Sprint and the check only; 3.2), DS-4 ("+" on totals with a 10h+ task; 2.4).
- "FSD changes from the UX specs and TSDs": a carried task keeps its count after a passed Next sprint section (former PF-1, now AC-49); the count resets on expiry (former PF-2, now AC-50); same date and type ordered Firm first, then oldest created first (former PF-3, now AC-32); closing planning leaves untouched suggestions alone (section 5); deleting a bucket ends the pending undo toasts of its tasks (section 6).
- "Technical points accepted": the example data matches the corrected Planning UX doc data.

No proposed FSD changes are open for this feature.

---

## 10. AC coverage

| AC | Covered by |
|---|---|
| AC-1 | 2.1; card per Planning UX doc 2.2 |
| AC-2 | 2.1 only entry is the card; no early start |
| AC-3 | 2.2 what the list holds |
| AC-4 | 2.3 meta line, "Firm" |
| AC-5 | 2.4 Done |
| AC-6 | 2.4 Carry; 3.3 |
| AC-7 | 4.1; 3.3 |
| AC-8 | 2.4 Carry, S-08 badge |
| AC-9 | 2.4 Send back |
| AC-10 | 2.4 one task only |
| AC-11 | 2.5 nothing changes by itself |
| AC-12 | 2.4 per-task choices |
| AC-13 | 2.4 Close |
| AC-14 | 2.4 Close and reopen; 2.1 |
| AC-15 | 2.1 start rule; Planning UX doc 2.2 |
| AC-16 | 2.5 done elsewhere leaves |
| AC-17 | 2.5 deleted leaves |
| AC-18 | 2.5 current values |
| AC-19 | 2.4 table; 3.3 |
| AC-20 | 2.5 offline |
| AC-21 | 2.1 in-app only |
| AC-22 | 2.5 relaunch |
| AC-23 | 2.5 save error; section 6 |
| AC-24 | 2.5 Nothing left to decide; section 5 |
| AC-25 | Section 6 check day |
| AC-26 | 2.5; section 5 item 5 |
| AC-27 | 4.1 |
| AC-28 | 2.3 item 3 |
| AC-29 | 3.1; 3.3 |
| AC-30 | 2.4 Carry, changing later |
| AC-31 | 2.2 not listed; 2.5 expired leaves |
| AC-32 | 2.2 order |
| AC-33 | 2.5 a task arrives; section 5 item 4 |
| AC-34 | 2.4 Done, changing later |
| AC-35 | 4.2; 3.3 |
| AC-36 | 2.4; section 6 |
| AC-37 | 2.3; 2.6 |
| AC-38 | Section 6 check day |
| AC-39 | 2.1; card per Planning UX doc 2.3 |
| AC-40 | 2.4 Send back; 3.3 |
| AC-41 | 2.1; card per Planning UX doc 2.4 |
| AC-42 | 2.5 live changes; section 6 |
| AC-43 | Card per Planning UX doc 2.2; section 6 |
| AC-44 | 2.5; section 5 item 3 |
| AC-45 | 2.5; section 6 |
| AC-46 | 2.5 day change; section 6 |
| AC-47 | 2.4 Carry, no done button |
| AC-48 | Section 6 O-1 timing |
| AC-49 | 3.3; 4.2 example ("Book dentist") |
| AC-50 | 3.3; 4.1 example ("Send invoice") |

All 50 SC ACs are covered. AC-1, AC-14, AC-15, AC-39, AC-41 and AC-43 rely on the card in the Planning UX doc section 2.
