# APP-FLOW.md — TodoSprint

Status: Approved

Inputs (all verified "Status: Approved"): `docs/vision/VISION.md`, `docs/roadmap/V1.md`, `docs/design/DESIGN.md`, `docs/DECISIONS.md` (all entries; it wins on conflicts) and the five FSDs in `docs/fsd/`: Buckets and Tasks (BT, 51 ACs), Sprints (SP, 67), Sprint Planning (PL, 47), Sprint Check (SC, 50), Expired Bucket (EX, 52). Per-screen detail lives in the five feature UX docs (Draft), cited by section as **BT UX** (`buckets-and-tasks.md`), **SP UX** (`sprints.md`), **PL UX** (`sprint-planning.md`), **SC UX** (`sprint-check.md`) and **EX UX** (`expired-bucket.md`), all in `docs/design/ux/`.

Revisions:
- Revision 1: one fix pass against `docs/reviews/app-flow-ac-coverage.md`, `docs/reviews/app-flow-design-compliance.md` and `docs/reviews/app-flow-walkthrough.md` (see "Review disposition").
- Revision 2: applies DECISIONS 2026-12-28 "UX decisions D-1 to D-19" and "FSD changes P-1 to P-11" (section 7). DESIGN.md rule 3 reads "create a task"; rule 4 has the undo toast exception.
- Revision 3: applies DECISIONS 2026-12-28 "Open points OP-1 to OP-3". DESIGN.md rule 4 also allows the short confirmation bar after extending (O-6). New ACs BT AC-47, AC-48; SP AC-61, AC-62; PL AC-44; SC AC-48; EX AC-47 to AC-49.
- Revision 4: brings this document in line with DECISIONS 2026-12-28 "UX specs: choices", "FSD changes from the UX specs and TSDs", "Technical points accepted" and "Firm footer wording, deleted bucket name, clock set back", the FSDs at 267 ACs, and the five feature UX docs. Changes:
  - Scope: per-screen detail removed from section 3 and replaced by references to the feature UX docs; app-level rules (navigation, presentation, O-1 to O-7, Global states, accessibility, flows) kept here.
  - Launch: "Can't open your tasks" launch alert with "Try Again" only (SP AC-66) added to 1.1, 1.2, 1.3, 1.5, 2.1 and the inventory; no screen shows and no date evaluation runs until the data opens (the store is opened on first use).
  - PL AC-8 rewritten: closing or leaving planning decides nothing; untouched suggestions stay suggestions and the card keeps counting them; only an explicit Skip removes one, and Skip shows an undo toast "Skipped “Tax return”" (PL AC-45, AC-47). S-03b, O-1, 4.3 text and diagrams updated.
  - Totals: any total that includes a 10h+ task shows "+" ("2 of 12h+ done", "10+ of 12h+ done", "Next sprint: 11h+", "· 11h+") (DS-4).
  - This-sprint planning total counts done tasks, matching the My Sprint effort line (PL AC-46).
  - S-05: Firm footer "Firm deadlines are labelled." while Firm or Soft is chosen (replaces the DP-2 copy); live character counters from 110 of 120 (title) and 30 of 40 (bucket name) (DP-3); titles trimmed, spaces-only titles count as empty (BT AC-7, AC-49); O-7 also asks when a chip was changed on a new task.
  - S-02 header and S-03b range and total are the first list section and scroll away; they are not a navigation subtitle (DS-1, PL-D3). Done section always expanded (DS-2); done in This sprint moves to Done at once, no toast (DS-3). Next sprint section ordered by deadline then creation date (SP AC-63). No undo toast after "Send back to bucket" (SP AC-64). No "Send back to bucket" on Done tasks (SP AC-65).
  - S-03a: choice buttons are text only (SC-D1); in "Nothing left to decide." the bottom "Next: plan next sprint" bar is hidden and only the in-content button stays (SC-D2). Same-date, same-type tie-break: oldest created first (SC AC-32, EX AC-29).
  - S-03b: Add and Skip are equal borderless text buttons below each suggestion (PL-D1); "Add other tasks" sits in an always-visible bottom toolbar (PL-D2). Toolbar map (1.4) now lists bottom toolbars.
  - Expired: S-12 shows deadline and bucket as read-only labelled rows (DX-1); the Extend sheet names the task ("Submit expenses · was due Mon 7 Jan") (DX-2); after the clock is set back, a label with a day count of zero or less shows the date ("Due Mon 7 Jan") (EX AC-51); a failed move into Expired shows a retry alert worded about saving (EX AC-52, O-5 evaluation variant).
  - Bucket deletion ends the pending undo toasts of its tasks, including "Added to …" and "Skipped …" toasts (BT AC-51, EX AC-50). Creating or renaming a bucket to the name of a bucket whose deletion can still be undone ends that deletion's undo toast (DECISIONS, "deleted bucket name").
  - Carried count: kept when a task moves in from a passed Next sprint section (SC AC-49), reset to 0 on expiry (SC AC-50), reset on send back; the marker shows only in My Sprint and the check (SC-D3). Rules collected in 4.5.
  - Clock set back: the sprint never moves back and the header shows Day 1 (SP AC-67); "Plan this sprint" then follows the normal days-1-and-2 rule (DECISIONS, "clock set back"). Added to 1.4 and Global states.
  - Card dismissal is recorded even if My Sprint is never opened; "Not now" does not end an undo toast held by assistive technology.
  - Inventory now lists every screen, row variant and overlay of the feature UX docs (launch alert, card, More menu, row variants, carried marker, Expired row).
  - Diagrams updated: navigation (launch alert, bottom toolbars), onboarding (data open), add task (trimming, chip change), card lifecycle (aligned with PL UX 8.1), card flow (Skip toast, close decides nothing), Expired (task line, date label, retry alert).
  - Section 5 now maps all 267 ACs; section 6.1 adds resolved items 15 to 18; section 7 adds the later decision sets; "Open points" replaces the closing "Decided" section and holds one point (OP-4).

AC references use the FSD prefix: `BT AC-1`, `SP AC-1`, `PL AC-1`, `SC AC-1`, `EX AC-1`.

**Example dates.** One calendar, as in SP AC-5 and EX AC-37: sprint 1 runs Sun 30 Dec to Sat 12 Jan (14 days); day 5 is Thu 3 Jan; Wed 9 Jan is day 11; the check day (day 13) is Fri 11 Jan; the next sprint runs Sun 13 Jan to Sat 26 Jan. Dates use the device locale's format.

---

## 1. Navigation structure

### 1.1 Top level
- Two core views, **My Sprint** (home) and **My Buckets** (DESIGN rule 1), are the two tabs of an iOS 26 Liquid Glass `TabView` (D-1 A).
  - Tab 1 "My Sprint" (`checklist`), tab 2 "My Buckets" (`folder`).
  - Each tab keeps its own NavigationStack; tapping the active tab pops it to its root (system). My Buckets is one tap from anywhere.
- **Launch.** The app first opens its stored data. If that fails, the launch alert "Can't open your tasks" shows over a plain launch background, with no tab bar and no screen, until "Try Again" succeeds (SP AC-66). Then: Onboarding (no tab bar) until it is confirmed (SP 3.7), otherwise the My Sprint tab.
- No other top-level destinations. Sprint settings are reached from My Sprint (SP 3.2).
- No red badges anywhere. The Expired count is a standard List row badge on the Expired row only, never on a tab or the app icon (EX AC-8).

### 1.2 Hierarchy

```
App launch
├── Launch alert "Can't open your tasks" (only if the data cannot be opened; Try Again)
├── Onboarding (first launch only, until confirmed; no tab bar)
└── Tab bar
    ├── Tab "My Sprint"  [home]
    │   ├── Wrap-up card (full or compact) -> Wrap-up flow sheet (one NavigationStack)
    │   │      ├── Sprint check (bottom toolbar "Next: plan next sprint")
    │   │      └── Sprint planning (bottom toolbar "Add other tasks") -> Add tasks picker (pushed, destination fixed)
    │   ├── + New task -> Task editor sheet (new, lands in this sprint)
    │   ├── Add tasks -> Add tasks picker sheet (This sprint / Next sprint)
    │   ├── More menu -> "Plan next sprint", or "Plan this sprint" on days 1-2 of a sprint after the first
    │   │             -> "Sprint settings" -> Sprint settings sheet
    │   └── Task row -> Task editor sheet (edit mode)
    └── Tab "My Buckets"
        ├── + New task -> Task editor sheet (new, last used bucket)
        ├── New bucket -> Bucket name sheet
        ├── Expired row (only when it holds tasks, always first) -> Expired
        │   ├── Expired task row -> Expired task details sheet (title and effort editable)
        │   │      └── Extend… -> Extend (pushed inside that sheet)
        │   └── Extend -> Extend sheet
        └── Bucket row -> Bucket detail
            ├── + New task -> Task editor sheet (this bucket preselected)
            ├── Task row -> Task editor sheet (edit mode)
            ├── Add to sprint -> pull-in choice (This / Next sprint)
            └── More: Rename bucket / Delete bucket
```

### 1.3 Presentation rules
- **Sheets** for focused, short tasks: Task editor (new and edit), Expired task details, Add tasks picker (from My Sprint), Wrap-up flow, Sprint settings, Bucket name, Extend. Every sheet has Cancel, Close or Done. Only Onboarding cannot be skipped (SP AC-1).
- **No sheet opens on top of another sheet.** A further step is pushed onto the sheet's own NavigationStack (the picker inside the Wrap-up flow; Extend inside Expired task details) or shown inline (the deadline calendar in the Task editor; the "Add to sprint" menu in edit mode). A task that expires while its edit sheet is open switches that sheet in place to Expired task details (OP-3, S-12).
- **Push** for browsing: My Buckets to Bucket detail and to Expired.
- **Confirmation dialog** (system `confirmationDialog`) for exactly three things: the pull-in choice from the Bucket detail swipe (O-3, a system action chooser); deleting a bucket (O-4); discarding unsaved input in the Task editor or Expired task details (O-7, D-17 A). Nothing else asks: deleting a task never does (BT 3.2, EX 3.7); Bucket name, the picker, Extend and the Wrap-up flow close without asking. The system "Cancel" is not an extra choice.
- **Alerts** only for: save failures (O-5, including the failed automatic move into Expired, EX AC-52), the onboarding start failure (2.1 step 6) and the launch alert (SP AC-66). Typed text always stays.
- **Transient bars.** Three kinds, only system glass, type and `Button`s, hosted in one app-level overlay above every screen and sheet: O-1 undo toast (first DESIGN rule 4 exception, D-16 A); O-2 "Add to this sprint?" offer (sprint-specific, D-4 A); O-6 extend confirmation, no Undo (second rule 4 exception, D-19 B, OP-1).
- **Expired tasks:** nothing announces that a task expired: no red, banner, alert, modal or spoken announcement (DESIGN rule 5). Sheets on Expired screens are only ones the user opens, plus the edit sheet that switches in place without a message. The only alerts are save failures worded about saving, never about expiry (EX 3.11). No control on an Expired screen is red (6.2 item 1).

### 1.4 Toolbar map
| View | Leading | Trailing | Bottom toolbar |
|---|---|---|---|
| My Sprint | (none) | "Add tasks" (`text.badge.plus`, label "Add existing tasks"), "+" (`plus`, "New task"), More (`ellipsis`, "More"): "Plan next sprint" or "Plan this sprint", "Sprint settings" | (tab bar) |
| My Buckets | (none) | "New bucket" (`folder.badge.plus`, "New bucket"), "+" (`plus`, "New task") | (tab bar) |
| Bucket detail | Back | "+" (`plus`, "New task"), More (`ellipsis`, "More"): "Rename bucket", "Delete bucket" | (tab bar) |
| Expired | Back | (none; no creating tasks here, EX 3.1) | (tab bar) |
| S-03a Sprint check | (none) | "Close" | "Next: plan next sprint"; hidden in "Nothing left to decide." (SC-D2) |
| S-03b Sprint planning | Back when pushed from S-03a | "Close" | "Add other tasks", always visible; hidden only in "No tasks yet" (PL-D2) |
| S-04 Add tasks picker | "Cancel" (sheet) or Back (pushed) | "Close" when pushed | "Add tasks" (disabled) / "Add 1 task" / "Add 3 tasks" |
| S-05 / S-12 editor sheets | "Cancel" | "Save" | (none) |
| S-06 Sprint settings, S-09 Bucket name, S-11 Extend | S-09 and S-11 "Cancel" | S-06 "Done", S-09 "Save" | (none) |

- "+" always opens the Task editor directly, so creating a task stays at 2 taps ("+", "Save") (DESIGN rules 2 and 3).
- Every icon-only button has the label shown and supports the Large Content Viewer; the tab bar is the system one.
- The More menu always has exactly one "Plan" entry (PL 3.1, PL AC-28, SP AC-60): "Plan this sprint" on days 1 and 2 of a sprint after the first; "Plan next sprint" on every other day, including days 1 and 2 of sprint 1. When the clock is set back and the header shows Day 1, that day counts as day 1 of the sprint, so the normal rule applies (DECISIONS, "clock set back").

### 1.5 Navigation diagram

```mermaid
flowchart TD
    Launch([App launch]) --> Data{Data opens?}
    Data -- No --> LA[Launch alert<br/>Can't open your tasks, Try Again]
    LA -- Try Again --> Data
    Data -- Yes --> OnbDone{Onboarding confirmed?}
    OnbDone -- No --> Onb[S-01 Onboarding]
    Onb -- Start my first sprint --> MS
    OnbDone -- Yes --> MS[S-02 My Sprint tab, home]

    MS -- tab bar --> MB[S-07 My Buckets tab]
    MB -- tab bar --> MS

    MS -- card --> WF[S-03 Wrap-up flow sheet]
    MS -- More menu, Plan --> PLN[S-03b Planning]
    MS -- More menu, Sprint settings --> SET[S-06 Sprint settings sheet]
    MS -- Add tasks --> PICK[S-04 Add tasks picker sheet]
    MS -- plus --> ED[S-05 Task editor sheet]
    MS -- task row --> EDE[S-05 Task editor sheet, edit mode]

    WF --> CHK[S-03a Sprint check]
    WF --> PLN
    CHK -- Next, plan next sprint --> PLN
    PLN -- Add other tasks, bottom toolbar --> PICKP[S-04 pushed inside the flow]

    MB -- plus --> ED
    MB -- New bucket --> BN[S-09 Bucket name sheet]
    MB -- Expired row --> EXP[S-10 Expired]
    MB -- bucket row --> BD[S-08 Bucket detail]

    BD -- plus --> ED
    BD -- task row --> EDE
    BD -- Add to sprint swipe --> CH[O-3 Pull-in choice]
    BD -- More, Rename bucket --> BN
    BD -- More, Delete bucket --> DEL[O-4 Delete confirmation]

    EXP -- Extend --> EXT[S-11 Extend sheet]
    EXP -- task row --> EXD[S-12 Expired task details sheet]
    EXD -- Extend, pushed --> EXTP[S-11 Extend inside S-12]
    EDE -. task expires while open, same sheet .-> EXD
```

---

## 2. Onboarding flow

Decided inputs: one question only; 1 to 4 whole weeks, 2 preselected; cannot be skipped; sprint 1 starts the day onboarding finishes; it ends in My Sprint with no planning offer, card or extra view (SP 3.1, SP AC-1 to AC-4, AC-46, PL AC-29). Detail: SP UX 2.

### 2.1 Steps
0. **Data opens.** If the stored data cannot be opened, the launch alert shows first (S-L) and nothing else happens until "Try Again" succeeds (SP AC-66).
1. **Very first launch only.** The app creates the "Inbox" bucket once (BT 3.1). It is never created again, including on later launches before onboarding is finished and after the user deletes it (BT AC-31).
2. **S-01 Onboarding**, full screen, no Close, Skip or tab bar:
   - Title "How long are your sprints?"
   - Body "A sprint is a short stretch of time you commit to. Your tasks live in buckets, starting with Inbox, and you choose which ones go into each sprint."
   - Checkmark list (D-9 B): "1 week · last day Sat 5 Jan", "2 weeks · last day Sat 12 Jan" (checked), "3 weeks · last day Sat 19 Jan", "4 weeks · last day Sat 26 Jan".
   - Footer "Today is day 1 of your first sprint. You can change the length later in Sprint settings."
   - Primary button (glass prominent) "Start my first sprint".
3. **Accept the default (one tap):** "Start my first sprint"; 2 weeks, sprint 1 starts today (SP AC-2).
4. **Or another length:** tap the 1, 3 or 4 weeks row, then "Start my first sprint" (SP AC-3).
5. **Lands on S-02** with the tab bar, empty state (2.2). No card, tip or extra view (SP AC-46, PL AC-29). Sprint 1 never offers "Plan this sprint" (SP AC-60, PL AC-38).
6. **Saving fails:** alert "Couldn't start your sprint", "Your choice is still selected. Try again.", buttons "Try Again" and "OK"; "OK" leaves S-01 with the selection kept.
7. **Interrupted** before step 3 or 4 completes: the next launch shows S-01 with 2 weeks checked; nothing saved, no sprint started (SP AC-4); Inbox not created again.
8. **Day change on S-01:** row dates recompute (Global states). The sprint starts on the day of the tap (SP 3.1).

Works offline, needs no account and asks for no permission (SP AC-26, AC-27).

### 2.2 First My Sprint state (after onboarding)
- Header "Day 1 of 14, last day Sat 12 Jan"; the effort line is hidden because This sprint and Done are empty.
- `ContentUnavailableView`: "Nothing in this sprint yet", "Add the tasks you're committing to for this sprint.", button "New task". "Add existing tasks" is not shown because no open tasks exist (SP AC-18).

### 2.3 Onboarding diagram

```mermaid
flowchart TD
    L([App launch]) --> DO{Data opens?}
    DO -- No --> LA[Launch alert, Try Again only]
    LA --> DO
    DO -- Yes, very first launch --> B[Create Inbox bucket, once]
    DO -- Yes, onboarding not confirmed --> C
    B --> C[S-01 Onboarding<br/>checkmark list, 2 weeks checked<br/>no Skip, no Close, no tab bar]
    C --> D{User action}
    D -- Taps the 1, 3 or 4 weeks row --> C2[Checkmark moves to that row]
    C2 --> D
    D -- Taps Start my first sprint --> E[Save length]
    D -- Leaves the app --> R([Next launch, Inbox not created again])
    R --> DO
    E --> F{Saved?}
    F -- No --> G[Start error alert<br/>Try Again or OK]
    G --> C
    F -- Yes --> H[Sprint 1 starts today, today is day 1]
    H --> I[S-02 My Sprint, empty state<br/>no planning offer, no card, no extra view]
```

---

## 3. Screen inventory

IDs are used throughout the feature UX docs and in section 5. "S" is a screen, "O" an overlay or transient element. Each entry gives the app-level facts and main copy; the full layout, states, copy and accessibility are in the cited section.

| ID | Element | Detail |
|---|---|---|
| S-L | Launch alert "Can't open your tasks" | SP UX 7 |
| S-01 | Onboarding | SP UX 2 |
| S-02 | My Sprint (header, sections, More menu, card slot) | SP UX 3 |
| Card | "Wrap up this sprint" / "Plan next sprint" card, full and compact | PL UX 2; 4.3 here |
| S-03 | Wrap-up flow sheet (container, start rule, closing) | PL UX 3 |
| S-03a | Sprint check | SC UX 2 |
| S-03b | Sprint planning, next-sprint and this-sprint modes | PL UX 4 |
| S-04 | Add tasks picker: My Sprint sheet / planning variant pushed | SP UX 4 / PL UX 5 |
| S-05 | Task editor, new and edit; My Sprint variants | BT UX 6; SP UX 5 |
| S-06 | Sprint settings | SP UX 6 |
| S-07 | My Buckets; its Expired row | BT UX 3; EX UX 3 |
| S-08 | Bucket detail | BT UX 4 |
| S-09 | Bucket name (new, rename) | BT UX 5 |
| S-10 | Expired | EX UX 4 |
| S-11 | Extend (sheet, or pushed in S-12) | EX UX 5 |
| S-12 | Expired task details, incl. "Switched in place" | EX UX 6; BT UX 8 |
| Rows | Task row variants: My Sprint (This sprint, Next sprint, Done), My Buckets, picker, check, suggestion, Expired; carried marker | SP UX 3.3 to 3.5; BT UX 2; SP UX 4.1; SC UX 2.3; PL UX 4.3; EX UX 2; SC UX 3 |
| O-1 | Undo toast | this section; feature copy in BT UX 9, SP UX 7, PL UX 6, SC UX 6, EX UX 7.1 |
| O-2 | "Add to this sprint?" offer (editor and Extend forms) | BT UX 9; EX UX 7.2 |
| O-3 | Pull-in choice | BT UX 9 |
| O-4 | Delete bucket confirmation | BT UX 9 |
| O-5 | Save error alert (text, action, date and evaluation variants) | BT UX 9; SP UX 7; PL UX 6; SC UX 2.5; EX UX 8 |
| O-6 | Extend confirmation | EX UX 7.3 |
| O-7 | Discard unsaved input | BT UX 9; EX UX 6.2 |

### S-L Launch alert
- System alert "Can't open your tasks", no message, nothing about lost data; one button "Try Again" (no Cancel or OK). On success the app continues as a normal launch (S-01 or S-02, with date evaluation); on failure the same alert shows again (SP AC-66). No date evaluation runs and nothing moves into Expired until the data opens.

### S-01 Onboarding
- Purpose: choose the sprint length and start sprint 1. Layout and copy: 2.1 step 2.
- States: default (2 weeks); another length checked; save error (2.1 step 6); resumed; day change.
- Accessibility: each row is a button with the selected trait ("2 weeks, last day Saturday 12 January, selected"), at least 44pt, wrapping. The screen scrolls at accessibility sizes and the primary button moves to the end of the scroll content.

### S-02 My Sprint (home)
Top to bottom:
1. Large title "My Sprint", no subtitle. Toolbar as in 1.4.
2. **Header**, the first list section, non-interactive; it scrolls away with the list and is not a navigation subtitle (DS-1). Position line "Day 5 of 14, last day Sat 12 Jan" (SP AC-5, AC-45); effort line "9 of 18h done" (SP AC-38), hidden when This sprint and Done are both empty. Next sprint tasks are not counted. Any total including a 10h+ task gets "+": "2 of 12h+ done", "10+ of 12h+ done" (DS-4). No limit, warning, bar or colour. Clock set back before the sprint's first day: "Day 1 of 14, last day Sat 12 Jan" (SP AC-67).
3. **Wrap-up card**, when it applies (4.3): full state, or compact row at the top of the list (D-5 A). A plain inset grouped row, not glass.
4. **This sprint:** not-done tasks, ordered by deadline (soonest first, Someday last), then creation date (SP AC-39).
5. **Next sprint**, only when it has tasks. Header "Next sprint · starts Sun 13 Jan · 6h" ("· 11h+" with a 10h+ task); footer "You can mark these done once the next sprint starts." Ordered by deadline, then creation date (SP AC-63).
6. **Done**, only when it has tasks, always expanded (DS-2).

No card for this-sprint planning on any day (SP AC-60, PL AC-38); it is reached from the More menu only.

**Shared task row:** leading done button (`circle` / `checkmark.circle.fill`, 44pt, "Mark done, Call bank"); title, trimmed, wraps, never truncated; meta line "2h · Firm · Due Thu 10 Jan · Work" ("Firm", "Soft" or "Someday" as text, BT AC-26; "10h+"). A carried task ends the meta line with "Carried once" / "Carried 2 times" in the same secondary style (SP AC-40, 6.2 item 2), **only in My Sprint and the check** (SC-D3). My Buckets rows show the sprint badge "This sprint" / "Next sprint" instead (BT AC-37). Row variants: see the inventory.

**Row actions** (all also VoiceOver custom actions; full swipe off everywhere):
- This sprint: done button moves the task to Done at once, no toast (DS-3, SP AC-24). Trailing swipe "Send back to bucket" and "Delete" (outer edge). Context menu "Edit", "Mark done", "Send back to bucket", "Delete". Send back: no undo toast, carried count reset (SP AC-25, AC-49, AC-64). Delete: O-1. No "Move to next sprint" (SP AC-44). Row tap opens S-05 edit (D-3 A).
- Next sprint: no done button and no "Mark done" anywhere until that sprint starts (BT AC-42, SP AC-52, SC AC-47); swipe and menu "Send back to bucket", "Delete"; row tap opens S-05.
- Done: the checkmark un-does the task (SP AC-31, SC AC-34, BT AC-46); row tap opens S-05 with the done state unchanged (D-8 A); swipe "Delete"; menu "Edit", "Mark not done", "Delete". No "Send back to bucket" (SP AC-65).

**States** (SP UX 3.6): empty with no open tasks ("Nothing in this sprint yet", "New task"); empty with open tasks (adds "Add existing tasks" and "Tasks you create in My Buckets join a sprint only when you add them.") (SP AC-18); full-screen empty only when all three sections are empty, otherwise an inline "Nothing in this sprint yet." row; populated; all done ("Everything in this sprint is done. The next sprint starts Sun 13 Jan.", sprint does not end early); card present (above everything, including the empty view); last day; clock set back; days 1 and 2 of a sprint after the first ("Plan this sprint" in More); new sprint after rollover and opened after missed sprints (4.5; no message, SP AC-41); a task expired (row leaves silently, SP AC-36; an open edit sheet switches to S-12, SP AC-62); deleted elsewhere; undo toast live; save error (O-5).

### S-03 Wrap-up flow (sheet, one NavigationStack)
- **Start rule** (PL AC-32, SC AC-39, SC AC-41, SP AC-59, SC 3.7), from the card, full or compact:
  1. Something unfinished: S-03a.
  2. Nothing unfinished, planning has suggestions: S-03b, next-sprint mode.
  3. Nothing unfinished, no suggestions (card compact, P-8): S-03a "Nothing left to decide.".
- From the More menu the sheet opens directly on S-03b in the mode for the day (1.4), even when something is unfinished; the card stays the way to the check (SC AC-2).
- "Close" on every step; swipe down acts the same. Closing counts as dismissing the card: decisions made stay applied, no warning (SC AC-13, PL AC-12), and closing decides nothing about untouched suggestions (PL AC-8, AC-47).
- Closes by itself, with no message, when the sprint it is about ends (at local midnight, or on return to the app), and S-03b also when its mode for the day changes (PL UX 3.3). Undecided tasks are carried (SC 3.4). Undo toasts raised in the sheet stay.

#### S-03a Sprint check
- Title "Wrap up this sprint". List header "Choose what happens to each unfinished task. Carry moves it to the next sprint now. Anything you leave is carried when this sprint ends." Footer "Done tasks need no decision."
- Rows: the unfinished tasks of the active sprint (SC AC-3, AC-31), ordered by deadline, Someday last, Firm before Soft on the same date, then oldest created first (SC AC-32). The row cannot be tapped and has no edit actions (SC AC-37).
- Three equal borderless **text-only** buttons per task (D-6 A, SC-D1): "Done", "Carry to next sprint", "Send back to bucket"; none preselected or red (SC AC-28); labels include the title; they stack at accessibility sizes.
- A choice applies at once with no undo toast (SC AC-36); it is changed by the opposite action elsewhere (SC 3.3).
- Bottom toolbar "Next: plan next sprint", always enabled.
- **Nothing left to decide.** (one state for all decided, reopened and opened with nothing unfinished): `ContentUnavailableView` "Nothing left to decide." with the in-content button "Plan next sprint"; the bottom toolbar is hidden (SC-D2); no summary (SC AC-24, AC-44).
- Other states: populated, partly decided, a task arrives, live changes, save error (O-5): SC UX 2.5.

#### S-03b Sprint planning
| | Next-sprint mode | This-sprint mode |
|---|---|---|
| When | Every day except days 1 and 2 of a sprint after the first | Days 1 and 2 of a sprint after the first only (PL AC-27, AC-38) |
| Reached from | Card (start rule), More "Plan next sprint", S-03a | More "Plan this sprint" only; no card |
| Title / range | "Plan next sprint" / "Sun 13 Jan – Sat 26 Jan" (next sprint's own length, SP AC-7) | "Plan this sprint" / "Today – Sat 26 Jan" |
| Total | "Next sprint: 6h": tasks already in the next sprint; undecided tasks not counted (PL AC-25, AC-39) | "This sprint: 9h": every task in the active sprint, done ones included (PL AC-46) |
| Section | "Due in the next sprint" | "Due in this sprint" |
| Add and picker go to | Next sprint | Active sprint (PL AC-37) |

- Range and total are the first list section and scroll away; not a navigation subtitle (PL-D3). Totals with a 10h+ task show "+" ("Next sprint: 11h+", DS-4). No limit or warning.
- Suggestions ordered by date, Firm first on the same date, then creation date (PL AC-22, AC-36). Each row: shared row without done button, plus equal borderless text buttons "Add" and "Skip" below it (PL-D1). No "Add all" (PL AC-24). No way to create a task (PL AC-30).
- Bottom toolbar "Add other tasks" (PL-D2) pushes S-04 with the destination fixed (PL AC-9, AC-37).
- **Data rule** (PL 3.2): not done (PL AC-4); Firm or Soft, never Someday (PL AC-3); deadline inside the planned sprint, last day included (PL AC-1, AC-2, AC-31) — next-sprint mode excludes current-sprint deadlines (PL AC-34), this-sprint mode is today to the last day (PL AC-36); in no sprint (PL AC-10); not in Expired (PL AC-26); not explicitly skipped for this planned sprint (PL AC-7, AC-20, AC-45).
- **Add:** task joins the planned sprint; O-1 "Added to next sprint" / "Added to this sprint" with Undo, which returns it to the suggestions (PL AC-23, AC-42, AC-44).
- **Skip:** row leaves, task unchanged; O-1 "Skipped “Tax return”" with Undo, which lists it again. When the toast's time passes, the skip stays for that sprint (PL AC-7, AC-45).
- **Leaving** (Close, swipe down, Back, or closing by itself) adds nothing and skips nothing. Untouched suggestions are listed again whenever planning is reopened while they qualify, and the card keeps counting them (PL AC-8, AC-47).
- States: suggestions; "Nothing is due in the next sprint." / "Nothing else is due in this sprint." (PL AC-14); "All suggestions handled." with "Done" (PL AC-41); "No tasks yet. Create tasks with + in My Sprint or My Buckets." with "Close" only, toolbar hidden (PL AC-30); live updates (PL AC-18, AC-19, AC-43); save error (PL AC-21). Detail: PL UX 4.6.

### S-04 Add tasks picker (the only multi-select in V1)
- Sheet from My Sprint; pushed inside the Wrap-up sheet from planning (no sheet on a sheet). Title "Add tasks". No search (D-14 B).
- Lists every task that is not done, in no sprint and not in Expired, grouped by bucket in creation order, ordered as in buckets (SP AC-12, AC-16, AC-17, AC-37; PL AC-10). Skipped and current suggestions are listed (PL AC-20). System checkmark selection.
- Destination: from My Sprint a pinned segmented control "This sprint" / "Next sprint", starting on "This sprint" (D-7 A, SP AC-43); from planning a caption "Adds to the next sprint" / "Adds to this sprint".
- Bottom toolbar button "Add tasks" (disabled) / "Add 1 task" / "Add 3 tasks". No toast or hint after adding (SP AC-34, D-18 A).
- Tap count: "Add tasks", select, "Add 1 task" = 3 taps for This sprint, 4 for Next sprint; pulling is outside rule 3, which names "create a task" (D-13 A).
- Empty states, each with "Close": "No open tasks yet. Create one with + in My Sprint or My Buckets."; "Nothing to add. Every open task is already in a sprint."; "Nothing to add. Tasks in Expired need a new deadline first."; "Nothing to add. Your open tasks are already in a sprint or in Expired." Save error: O-5, selection kept. Detail: SP UX 4, PL UX 5.

### S-05 Task editor (sheet; new and edit)
- Toolbar "Cancel" / "Save"; title "New task" or "Edit task" (D-3 A).
- Title field: multi-line, placeholder "What needs doing?", return key "Done" saves, focused in new mode (DESIGN rule 2). Saved trimmed; empty or spaces-only shows "Add a title to save." (BT AC-7, AC-49, SP AC-20); over 120 after trimming "Titles can be up to 120 characters." (BT AC-23). **Live counter** "110 of 120" from 110 characters, kept counting above the limit; typing is never blocked (DP-3).
- Chips (bordered glass, 44pt, wrap): Effort "1h" … "9h", "10h+" (BT AC-8); Deadline "Someday" / "Firm · Pick a date" / "Firm · Thu 10 Jan"; Bucket. The Deadline chip expands an inline section: "Firm" / "Soft" / "Someday", the **Firm footer "Firm deadlines are labelled."** while Firm or Soft is chosen (DECISIONS, "Firm footer wording"), and a system calendar with no day selected and days before today unavailable (D-15 A, BT AC-9, AC-24). Someday clears the date (BT AC-10, AC-11).
- Default bucket: the bucket of S-08 when opened there (BT AC-12); otherwise the last used bucket (the bucket of the most recently created task), "Inbox" at first, or the first remaining bucket in creation order if it was deleted (BT AC-6, AC-41, SP AC-19, AC-56).
- Caption, new mode: "Adds to this sprint" from My Sprint (the task joins the active sprint, no O-2); "Saved to the bucket. Add it to a sprint whenever you like." from My Buckets or Bucket detail.
- Edit-mode buttons by location: no sprint "Mark done", "Add to sprint" (inline `Menu`), "Delete"; This sprint "Mark done", "Send back to bucket", "Delete"; Next sprint "Send back to bucket", "Delete"; Done "Mark not done", "Delete". Unsaved edits are saved first. No carried marker in the editor.
- Cancel or swipe down with unsaved input (a typed title or a changed chip on a new task; any change in edit mode) shows O-7; swipe is blocked meanwhile (D-17 A).
- Other states: no bucket exists (inline "New bucket name" prefilled "Inbox", S-09 rules and counter apply, BT AC-30); Firm or Soft with no date ("Pick a date for a Firm or Soft deadline."); chosen date now past ("Pick today or a later date."); expired while open (switches to S-12, BT AC-48); save error (O-5 text); after save (O-2 when it applies). Detail: BT UX 6, SP UX 5.

### S-06 Sprint settings (sheet)
- One section "Sprint length", checkmark rows "1 week" … "4 weeks"; a tap saves at once and is the confirmation (SP AC-8); the latest wins (SP AC-9). "Done" closes.
- Footer: "Sprints are 2 weeks. This sprint's last day is Sat 12 Jan."; after a change "From the next sprint, starting Sun 13 Jan, sprints are 3 weeks. This sprint keeps its last day, Sat 12 Jan." (SP AC-6), announced by VoiceOver. A length change is a data change (O-1 timing). Detail: SP UX 6.

### S-07 My Buckets
- List you drill into (D-2 A): the **Expired row** first, only when it holds tasks, with a standard count badge, no swipe, rename or delete (EX AC-16, AC-21, AC-24, AC-38; EX UX 3); then user buckets in creation order, each with its count ("5 tasks": open, not in Expired, including those in a sprint) (BT AC-1). Leading swipe "Rename", trailing swipe "Delete" (O-4).
- States: first launch (Inbox row and "Inbox is ready for your first task." with "New task", BT AC-17); populated; no buckets ("No buckets", "Buckets keep your tasks organised. Every task lives in one.", "New bucket"); after creating a bucket the user stays here and the new row is highlighted (DP-1); after renaming, including a case-only rename (BT AC-50); after deleting (O-1, and pending toasts of its tasks end, BT AC-51); day change (EX AC-44). Detail: BT UX 3.

### S-08 Bucket detail
- Title is the bucket name. Tasks ordered by deadline, then creation date (BT AC-25), with sprint badges (BT AC-29, AC-37); no expired or done tasks (EX AC-31). No carried marker.
- Done button: task in no sprint gives O-1 "Marked done" (BT AC-35); task in This sprint goes to S-02 Done, no toast; none on Next sprint rows (BT AC-42). Leading swipe "Add to sprint" (no sprint only, O-3); trailing swipe "Delete" (O-1, BT AC-15); context menu adds "Edit" and an "Add to sprint…" submenu; row tap opens S-05.
- Empty: "Nothing in Work yet", "Add a task to keep it here.", "New task" (BT AC-18). Detail: BT UX 4.

### S-09 Bucket name (sheet, new / rename)
- Medium detent (D-10 B); "Cancel" / "Save"; one focused field; trimmed. Messages on save, in this order: "Add a name." (BT AC-2); "Names can be up to 40 characters." (BT AC-23); "“Expired” is used by the app. Pick another name." (BT AC-22); "You already have a bucket called “Work”." (BT AC-21). A case-only rename of the bucket's own name is accepted (BT AC-50). **Live counter** "30 of 40" from 30 characters (DP-3).
- Creating or renaming a bucket to the name of a bucket whose deletion can still be undone is accepted and ends that deletion's undo toast, so undo can never create a duplicate name (DECISIONS, "deleted bucket name").
- Save error: O-5 text variant. Detail: BT UX 5.

### S-10 Expired
- Title "Expired", caption "Tasks whose deadline has passed." Rows most overdue first, Firm before Soft on a date, then oldest created; no limit (EX AC-29).
- Row: title; plain label "Due yesterday" / "Due 3 days ago" in whole days (EX AC-5, AC-22, AC-36), or the date ("Due Mon 7 Jan") when the count would be zero or negative after the clock was set back (EX AC-51); meta "2h · Firm · Mon 7 Jan · from Work" (EX AC-6). No colour, badge or carried marker.
- Actions: done button (O-1 "Marked done", EX AC-28); leading swipe "Extend" (S-11); trailing swipe "Delete" with a neutral tint, no question (O-1, EX AC-11); row tap S-12; context menu "Extend…", "Edit", "Mark done", "Delete" (not red). No "Add to sprint" or bucket change (EX AC-30, AC-40).
- Last task handled: pop to S-07, the Expired row goes, toasts and bars stay (EX AC-34, AC-47). Detail: EX UX 4.

### S-11 Extend
- Sheet from S-10 (medium, large for the calendar or accessibility sizes), or pushed inside S-12. Title "Extend deadline". Sheet only: task line "Submit expenses · was due Mon 7 Jan" (DX-2).
- Type control "Firm" / "Soft" / "Someday", starting on the current type (EX AC-27); quick options "+1 day" ("Thu 10 Jan") and "+1 week" ("Wed 16 Jan") counted from today, applying at once (EX AC-37); "Choose a date" with a calendar, no day selected, days before today unavailable, and "Save" disabled until a day is tapped (EX AC-10, AC-25); footer "New dates count from today. Pick today or a later date."; Someday shows "Save as Someday" (EX AC-26).
- On success the task returns to its original bucket, not a sprint (EX AC-9), and one bar shows: O-2 Extend form when the new Firm or Soft date is inside the current sprint and the offer was not ignored for it (EX AC-46), otherwise O-6. No undo for extending. Detail: EX UX 5.

### S-12 Expired task details (sheet)
- The Task editor in its expired variant (D-3 A), title "Edit task". Title and effort editable; the task stays in Expired after saving (EX AC-39). Deadline and bucket are **read-only labelled rows** ("Deadline" "Firm · Mon 7 Jan" with "Due 2 days ago"; "Bucket" "Work") (DX-1, EX AC-40). Buttons "Extend…" (pushes S-11; the only way to change the deadline, EX AC-49), "Mark done", "Delete" (neutral tint). Validation as S-05; unsaved changes show O-7 on Cancel.
- After "Mark done" or "Delete" the sheet closes and the toast shows over the screen below (or S-07 if it was the last task).

**Switched in place** (OP-3; BT AC-48, SP AC-62, EX AC-48, AC-49). When the task open in S-05 edit mode expires (at local midnight, or on return to the app with the sheet open):
- The same sheet changes its content to S-12; it does not close, reopen or slide, and no second sheet opens. Reduce Motion: cross-fade.
- Kept: the typed title and effort, unsaved; focus and keyboard if the title field had them.
- Not kept: unsaved deadline and bucket changes; those rows show the saved values, read-only. An open inline calendar collapses.
- The edit-mode buttons are replaced by "Extend…", "Mark done", "Delete". "Save" saves title and effort; "Cancel" with unsaved changes shows O-7 "Discard your changes?".
- Nothing announces the expiry (DESIGN rule 5): a layout change is posted, not an announcement; focus stays on the same element if it still exists.
- Closing returns to the screen it was opened from (S-02, S-07 or S-08); the task is now in S-10.
- An O-5 or O-7 showing at that moment stays; after it is dismissed the sheet shows S-12. A new-task sheet is never affected. Detail: EX UX 6.3.

### Overlays
- **O-1 Undo toast** (D-16 A, DESIGN rule 4 exception):
  - System glass material, system type, system `Button` "Undo".
  - Copy: "Deleted “Call bank”"; "Deleted “Work” and 5 tasks" / "… and 1 task" / "Deleted “Work”"; "Marked done" (task in no sprint, including Expired); "Added to next sprint" / "Added to this sprint" (planning Add); "Skipped “Tax return”" (planning Skip). Never after "Send back to bucket" (SP AC-64), marking done in This sprint (DS-3), a check choice (SC AC-36), extending, saving an edit, a picker Add or an O-2 Add.
  - Text wraps at every size; titles never truncated; the capsule becomes a rounded rectangle when it wraps.
  - **Placement:** app-level overlay above every screen and sheet, just above the frontmost bottom bar (the tab bar, or a sheet's bottom toolbar: "Next: plan next sprint", "Add other tasks", "Add n tasks"), or the bottom safe area when there is none (as in "Nothing left to decide."). It stays when the user switches tabs, pushes or pops, or opens or closes a sheet (SC AC-42, AC-45).
  - **Several at once (D-12 A):** each action gets its own toast and window; without assistive technology a later action never ends an earlier window (BT AC-32). Newest nearest the bottom bar; at most three visible; older live ones collapse into "2 more", which expands on tap.
  - **Timing** (BT 3.2, P-3, OP-2): normally 6 seconds (BT AC-32, SP AC-53). While VoiceOver or Switch Control is running, every live toast stays until the user's next action that changes data, which ends them all; the action's own toast, if any, then shows alone (BT AC-43, AC-47; SP AC-53, AC-61; PL AC-42, AC-44; SC AC-45, AC-48; EX AC-43, AC-47).
    - Data changes: creating, editing and saving, deleting, marking done or not done, adding to a sprint, sending back, carrying, skipping a suggestion, extending, creating, renaming or deleting a bucket, changing the sprint length, and tapping another toast's "Undo".
    - Not data changes: moving focus, scrolling, switching tabs, pushing or popping, opening or closing a sheet (including the Wrap-up flow and planning), opening and cancelling a menu or dialog, typing before saving, the card's "Not now", and a date evaluation.
  - **Bucket deletion** ends at once every live toast for one of that bucket's tasks ("Deleted …", "Marked done", "Added to …", "Skipped …"), with no separate announcement; only the bucket toast remains, and its Undo restores the tasks it held at deletion with their sprint membership (BT AC-51, EX AC-50). Creating or renaming a bucket to a deleted bucket's name ends that bucket toast (S-09).
  - **Accessibility:** announced with "Undo available" (high priority); Undo reachable by swiping, at least 44pt.
  - **Day change:** Undo restores the item to where it belongs today; a task whose deadline has passed goes to Expired (EX 3.2).
- **O-2 "Add to this sprint?" offer** (D-4 A): glass bar after saving. Editor form "Due Thu 10 Jan, inside this sprint."; Extend form "Back in Work, due Thu 10 Jan, inside this sprint."; button "Add to this sprint".
  - Shown only when the save newly set or changed a Firm or Soft deadline **date** (a type-only change does not count) from today to the sprint's last day, and the task is in no sprint (BT AC-39, AC-40; SP AC-50; EX AC-46). Never raised from My Sprint.
  - Ignored (timeout, next data change, swipe away) changes nothing; not shown again for the same task and date (BT AC-44); can show again after a change to another date inside the sprint (BT AC-45).
  - Timing as O-1; shown above live toasts, never replacing one; sprint-specific, so rule 4 allows it.
- **O-3 Pull-in choice:** from the Bucket detail swipe, a dialog "Add to sprint" with "Add to this sprint", "Add to next sprint" and system "Cancel" (BT AC-38, SP AC-43). From the context menu and the edit sheet, the same two choices as a submenu or inline `Menu`.
- **O-4 Delete bucket confirmation:** "Delete “Work”?"; message "This deletes 5 tasks: 3 in this bucket and 2 in Expired, including any in your sprint." (zero parts left out; "It has no open tasks." when empty), plus "Its done tasks leave your sprint's Done section." when it applies (BT AC-4, AC-34, EX AC-32). Buttons "Delete Bucket and 5 Tasks" / "Delete Bucket" (destructive) and "Cancel" (BT AC-5). Tasks with a pending undo are not counted. Full copy: BT UX 9.
- **O-5 Save error alert:** title "Couldn't save", buttons "Try Again" and "OK". Messages:
  - typed text (S-05, S-09, S-12, inline bucket name): "Your changes are still here. Try again.";
  - an action with no typed text (done, delete, undo, send back, carry, add, skip, picker add, extend quick option, "Save as Someday", length change, "Not now"): "Nothing was changed. Try again." (EX 3.11);
  - a chosen date (Extend "Choose a date"): "Your date is still selected. Try again." (EX AC-20);
  - evaluation: the automatic move of tasks into Expired failed: "Some tasks couldn't be updated for today. Try again." One per evaluation, above any sheet, worded about saving, never expiry; tasks stay where they were and nothing is lost; the next evaluation tries again (EX AC-52, EX UX 8).
- **O-6 Extend confirmation** (D-19 B, OP-1): short glass bar, no button. "Back in Work, due Wed 16 Jan." / "Back in Work, no deadline." Timing and placement as O-2; swipe down dismisses early; announced once.
- **O-7 Discard unsaved input** (D-17 A): new task with a title typed or a chip changed: "Discard this task?", "Discard" (destructive), "Keep Editing". Edit mode or S-12 with unsaved changes: "Discard your changes?", "Discard Changes" (destructive), "Keep Editing". After a switch in place, only title and effort count as changes.

### Global states
- **Offline:** no difference anywhere; no offline indicator. **Permissions:** none requested. **Persistence:** identical after relaunch.
- **Launch and data:** the data is opened on first use at launch; until it opens, only the launch alert shows and no evaluation runs (SP AC-66).
- **Date evaluation** (P-7; SP 3.3, EX 3.2, SC 3.9, PL 3.2): at every launch, every return from the background (SP AC-54, EX AC-7, AC-45) and at local midnight while open (SP AC-55, EX AC-44, PL AC-43, SC AC-46). Every visible screen updates in place (header, lists, Expired row, labels and count, card) with a layout change, never an announcement.
- **Clock or time zone change:** evaluated against the new today; no task returns from Expired (SP AC-42, EX AC-33). Set back before the active sprint's first day: the sprint never moves back, the header shows "Day 1" (SP AC-67) and the More menu follows the days-1-and-2 rule (1.4). Expired labels with a zero or negative count show the date (EX AC-51).
- **Open screens at evaluation** (per-feature tables: SP UX 8, PL UX 7, SC UX 6, EX UX 10):
  - S-01: row dates recompute.
  - S-03: closes if its sprint ended; S-03b also if its mode for the day changed; otherwise lists update.
  - S-04: expired tasks leave the list and the selection.
  - S-05 and S-12: the calendar limit becomes the new today; a past date is caught on save. S-05 edit whose task just expired: switches in place to S-12.
  - S-11: quick option dates and calendar limit recompute.
  - O-1: stays (an evaluation is not a data change); Undo follows "Day change".

### App-wide accessibility (DESIGN rule 6)
Feature UX docs inherit these rules.
- **Dynamic Type:** every screen scrolls at accessibility sizes. Task titles are never truncated in rows, the check, the picker, suggestions, toasts, bars, the Extend task line or the editor. Chips, card, check choices, Add and Skip, onboarding rows and section headers wrap; button groups stack vertically.
- **VoiceOver:** every control has a label; repeated per-row buttons include the title ("Carry to next sprint, Call bank"; "Add, Call bank"). Swipe and context actions are custom actions. Rows leaving a list after a user action are announced ("Call bank, marked done"). Changes the user did not make post a layout change only. Character counters are part of the field's value, not announced as they change.
- **Touch targets:** at least 44 × 44pt for the done button, the card and "Not now", the compact row, "Add" and "Skip", the three check choices, chips, onboarding and settings rows, Extend quick options, toast "Undo", "2 more", the O-2 button and every toolbar button.
- **Reduce Motion:** toasts and bars fade; rows leaving cross-fade; the card changes state without movement; a sheet switching to S-12 cross-fades.
- **Increase Contrast and Reduce Transparency:** glass elements (toasts, O-2, O-6, chips, the onboarding button) use system glass; with Reduce Transparency an opaque grouped background with a separator outline. System label colours throughout.
- **Colour:** nothing relies on colour alone (Firm and Soft are text, done is a symbol change, badges are text, selection is a checkmark, check and planning choices differ by text).
- **Glass layering:** glass only for controls and transient bars, never content rows; bars sit above the bottom bar, never over it.

---

## 4. Key flows

### 4.1 Add task

```mermaid
flowchart TD
    S([Tap plus in My Sprint, My Buckets or Bucket detail]) --> B{Any bucket exists?}
    B -- No --> NB[S-05 with inline bucket name field<br/>prefilled Inbox]
    B -- Yes --> E[S-05 Task editor<br/>title focused<br/>chips 1h, Someday, default bucket]
    NB --> T[User types title, optionally changes chips]
    E --> T
    T -- Cancel or swipe down --> CX{Title typed or chip changed?}
    CX -- No --> GONE([Sheet closes, nothing saved])
    CX -- Yes --> DC[O-7 Discard this task]
    DC -- Keep Editing --> T
    DC -- Discard --> GONE
    T -- Save or Done key --> V{Valid after trimming?}
    V -- Empty, spaces only or over 120 --> VE[Inline message, text kept]
    VE --> T
    V -- Firm or Soft without date --> VD[Deadline section opens on the calendar]
    VD --> T
    V -- Bucket name invalid --> VB[Inline bucket name message]
    VB --> T
    V -- Yes --> P{Saved?}
    P -- No --> ER[O-5 alert, text kept]
    ER --> T
    P -- Yes --> W{Created from My Sprint?}
    W -- Yes --> IN([Task in this sprint, no offer])
    W -- No --> O{Firm or Soft date newly set or changed<br/>today to sprint last day<br/>task in no sprint<br/>offer not ignored for this date}
    O -- No --> DONE([Sheet closes, task in bucket])
    O -- Yes --> OF[O-2 Add to this sprint bar]
    OF -- Add to this sprint --> CUR([Task in this sprint, badge This sprint])
    OF -- Ignored, swiped away or timed out --> DONE
```

Editing uses the same flow (S-05 edit); O-2 then appears only if the save changed the deadline date (BT AC-39, AC-44, AC-45). A task that expires while its edit sheet is open switches the sheet to S-12 (4.4).

### 4.2 Pull existing tasks in

```mermaid
flowchart TD
    A([My Sprint, Add tasks]) --> P[S-04 picker sheet<br/>segmented This sprint or Next sprint]
    B([Planning, Add other tasks in the bottom toolbar]) --> P2[S-04 pushed in the flow<br/>destination fixed to the planned sprint]
    C([Bucket detail, Add to sprint]) --> CH[O-3 Add to this sprint or Add to next sprint]
    P --> SEL[Select one or more]
    P2 --> SEL
    SEL --> ADD[Add n tasks, no toast]
    ADD --> R{Destination}
    CH --> R
    R -- This sprint --> T[My Sprint, This sprint section<br/>bucket badge This sprint]
    R -- Next sprint --> N[My Sprint, Next sprint section, by deadline<br/>bucket badge Next sprint, no done button]
```

Tap counts: picker 3 taps for This sprint, 4 for Next sprint; Bucket detail swipe + choice. Pulling is outside DESIGN rule 3 (D-13 A). A task due before the next sprint starts can be added to Next sprint and moves to Expired when its deadline passes (PL 3.8); no hint (D-18 A).

### 4.3 "Wrap up this sprint" card

Rules (detail: PL UX 2):
- The check day is min(ceil(0.9 × days), days − 1): day 6, 13, 19 or 26, from the active sprint's own length (SC AC-25, AC-38, PL AC-33).
- The card appears on the check day when the check or planning has something to show: an unfinished task, or a suggestion (SC AC-1, AC-15). Untouched suggestions count; only explicitly skipped ones do not (PL AC-47).
- If something to show arrives later in the check period and no card exists yet, the card appears then, in its full state, including at a date evaluation (SP AC-58, PL AC-40, SC AC-43, AC-46).
- Title: "Wrap up this sprint" when something is unfinished; "Plan next sprint" when only planning has suggestions (PL AC-32, SC AC-39).
- A dismissal ("Not now", or closing the flow) is remembered, also if My Sprint is never opened, and the card stays reachable at the top until the sprint ends (SP AC-51, PL AC-35, SC AC-41). "Not now" is not a data change (O-1 timing).
- When everything is decided and every suggestion added or skipped, the card stays compact until the sprint ends, and opening it shows "Nothing left to decide." (SP AC-59, PL AC-41, SC AC-44).
- Once a card exists, nothing new raises a new prompt; its copy updates (SC AC-33).
- No card for this-sprint planning (SP AC-60, PL AC-38), after onboarding (PL AC-29), before the check day (SC AC-2) or for a sprint that already ended (SP AC-41).
- Carry exists only in the check, from the check day on (SC AC-2). Before that, a task reaches the next sprint only by "Send back to bucket" and "Add to next sprint" (SP AC-44). DESIGN rule 3's 2-tap carry is measured from the check day.

Full state: main area (title and detail "3 tasks to decide · 2 tasks due in the next sprint", each part only when non-zero; plan variant "2 tasks are due in the next sprint.") and a trailing "Not now", two sibling buttons, each 44pt. Compact state (D-5 A): one row with a chevron, same title and detail; "Wrap up this sprint" / "Nothing left to decide" when nothing is left; never returns to full for that sprint; tapping follows the S-03 start rule.

Card lifecycle (as PL UX 8.1):

```mermaid
stateDiagram-v2
    [*] --> Hidden: sprint starts
    Hidden --> Hidden: before the check day, or nothing to show
    Hidden --> FullWrap: check day or later, something unfinished
    Hidden --> FullPlan: check day or later, nothing unfinished, suggestions
    FullWrap --> FullPlan: last unfinished task decided elsewhere, suggestions remain
    FullPlan --> FullWrap: unfinished task added to the sprint
    FullWrap --> Compact: Not now, or flow closed
    FullPlan --> Compact: Not now, or flow closed, untouched suggestions still counted
    FullWrap --> CompactNothing: nothing left to show
    FullPlan --> CompactNothing: every suggestion added or skipped
    Compact --> CompactNothing: everything decided and handled
    CompactNothing --> Compact: something new arrives or an Undo restores a suggestion
    Hidden --> [*]: sprint ends
    FullWrap --> [*]: sprint ends, undecided carried
    FullPlan --> [*]: sprint ends
    Compact --> [*]: sprint ends, undecided carried
    CompactNothing --> [*]: sprint ends
```

Flow from the card:

```mermaid
flowchart TD
    MS([My Sprint]) --> K{Card visible?}
    K -- No --> MENU[More menu, Plan next sprint]
    MENU --> PL
    K -- Yes --> TAP[Tap card, full or compact]
    TAP --> U{Anything unfinished?}
    U -- Yes --> CK[S-03a Sprint check]
    U -- No --> SG{Planning has suggestions?}
    SG -- Yes --> PL[S-03b Planning, next-sprint mode]
    SG -- No --> CPL[S-03a Nothing left to decide<br/>bottom bar hidden]
    CK --> CH{Per task, user choice}
    CH -- Done --> D1[Task to Done section]
    CH -- Carry to next sprint --> D2[Task to Next sprint, count plus 1]
    CH -- Send back to bucket --> D3[Task out of sprint, count reset]
    D1 --> L{All decided?}
    D2 --> L
    D3 --> L
    L -- No --> CH
    L -- Yes --> CPL
    CK -- Next, plan next sprint --> PL
    CPL -- Plan next sprint --> PL
    PL --> S{Per suggestion}
    S -- Add --> AD[To Next sprint, O-1 Added, Undo]
    S -- Skip --> IG[O-1 Skipped, Undo<br/>skip stays when the toast ends]
    PL -- Add other tasks --> PK[S-04 pushed, fixed to Next sprint]
    PK --> PL
    AD --> AL{All handled?}
    IG --> AL
    AL -- No --> S
    AL -- Yes --> PDONE[All suggestions handled]
    PDONE -- Done --> CLOSE
    CK -- Close --> CLOSE([Sheet closes, card compact, choices kept<br/>untouched suggestions stay suggestions])
    PL -- Close --> CLOSE
    CPL -- Close --> CLOSE
    CLOSE --> SE{Sprint ended?}
    SE -- No --> MS
    SE -- Yes --> CARRY[Undecided tasks carried, marked Carried<br/>card gone]
```

Tap counts against DESIGN rule 3: create a task "+", "Save" (2); done, the done button (1); carry, card + "Carry to next sprint" (2), from the check day on; send back, swipe + "Send back to bucket", or row tap + "Send back to bucket" (2).

### 4.4 Expired task

```mermaid
flowchart TD
    A([Deadline day ends, task not done]) --> B[At midnight, launch or return to the app<br/>task moves to Expired, leaves any sprint<br/>carried count reset to 0]
    B -- Move cannot be saved --> RA[O-5 Some tasks couldn't be updated for today<br/>tasks stay, Try Again or OK]
    B --> C[My Buckets, Expired row first, count badge]
    C --> D[S-10 Expired, Due 3 days ago in plain text<br/>or the date after a clock set back]
    D --> E{User action, all optional}
    E -- Nothing --> D
    E -- Extend --> X[S-11 Extend sheet<br/>names the task and its old date]
    X --> XT{Type and date}
    XT -- Plus 1 day or plus 1 week from today --> OK[Task returns to original bucket<br/>not to a sprint]
    XT -- Choose a date, today or later --> OK
    XT -- Someday --> OK2[Returns to bucket, no deadline]
    XT -- Save fails --> XE[O-5 alert, choice kept]
    XE --> X
    OK --> OF{New date inside current sprint<br/>and offer not ignored for it}
    OF -- Yes --> O2[O-2 bar, Back in Work, inside this sprint<br/>button Add to this sprint]
    OF -- No --> O6[O-6 bar, Back in Work, due date]
    OK2 --> O6N[O-6 bar, Back in Work, no deadline]
    O2 --> Z{Last expired task?}
    O6 --> Z
    O6N --> Z
    E -- Edit title or effort --> ED[S-12, read-only deadline and bucket<br/>stays in Expired]
    ED --> D
    E -- Mark done --> MD[Leaves view, undo toast]
    E -- Delete --> DL[Deleted at once, undo toast]
    MD --> Z
    DL --> Z
    MD -- Undo --> D
    DL -- Undo --> D
    Z -- Yes --> POP[Pop to My Buckets, Expired row hidden<br/>toasts and bars stay visible]
    Z -- No --> D
    B -- Its edit sheet was open --> SW[Same sheet switches in place to S-12<br/>typed title and effort kept<br/>no message]
    SW -- Extend --> X
    SW -- Save title or effort --> ED
```

### 4.5 Sprint rollover and missed sprints (no screens)
At local midnight with the app open, or at the first launch or return on or after the new sprint's first day (SP AC-54, AC-55), in this order (SC UX 4):
1. Tasks whose deadline passed undone go to Expired and leave all sprints, with their carried count reset to 0 (SC AC-50). An open edit sheet of such a task switches in place to S-12 (SP AC-62). A failed save of this move shows O-5 evaluation variant (EX AC-52).
2. Undecided unfinished tasks are carried once, count +1, marked "Carried" (SC AC-7, AC-27). After missed sprints they are carried once, however many sprints passed (SC AC-35).
3. The Done section clears (SP AC-32).
4. Next sprint tasks become This sprint with no new carry: an added task has no mark, a carried task keeps its count. The same holds for a passed sprint's Next sprint section after missed sprints (SP AC-57, SC AC-35, AC-49).
5. The header restarts at "Day 1 of …", with a new length if one was chosen (SP AC-7).
6. From sprint 2 on, the More menu reads "Plan this sprint" through day 2 (PL AC-27, SP AC-60). No card.
7. An open Wrap-up sheet closes and the card is gone; untouched suggestions are not recorded as skipped (PL AC-47).

No screen, banner, toast or text about the rollover or missed sprints (SP AC-41).

**Carried count rules** (detail: SC UX 3.3). +1 on "Carry to next sprint" and on an undecided task at sprint end (once after missed sprints); unchanged when moving in from a Next sprint section, and on done, un-done or edit; reset to 0 on "Send back to bucket" (SP AC-49, SC AC-40) and on expiry (SC AC-50); restored with Undo of a deletion. The marker "Carried once" / "Carried n times" shows only in My Sprint rows and check rows (SC-D3).

---

## 5. AC coverage table

All 267 ACs of the five FSDs map to a screen, overlay, state or global behaviour. "Global" means an app-wide behaviour with no dedicated UI, verified by tests rather than a screen. Each feature UX doc has the per-section detail in its own AC coverage table (BT UX 11, SP UX 11, PL UX 11, SC UX 10, EX UX 12).

### 5.1 Buckets and Tasks (BT, 51)
| AC | Covered by |
|---|---|
| 1 | S-09 new → S-07, end of list; user stays on S-07 |
| 2 | S-09 "Add a name." |
| 3 | S-09 rename; name updates in S-07, S-08, S-05, rows, S-10, O-4 |
| 4 | O-4 confirm → S-07, O-1; tasks leave S-02, S-08, S-10 |
| 5 | O-4 Cancel; pending task toasts keep running |
| 6 | S-05 defaults 1h, Someday, default bucket |
| 7 | S-05 "Add a title to save." (empty or only spaces) |
| 8 | S-05 effort menu 1h–9h, 10h+ |
| 9 | S-05 deadline section: Firm or Soft needs a date |
| 10 | S-05 Someday hides the date |
| 11 | S-05 edit: Someday clears the date |
| 12 | S-08 "+" preselects the bucket |
| 13 | S-05 bucket chip in edit mode; S-08 lists update |
| 14 | S-05 edit save; Global persistence |
| 15 | S-08, S-02, S-05 Delete, no question, O-1 |
| 16 | Global offline |
| 17 | S-07 first launch invitation |
| 18 | S-08 empty state |
| 19 | Global persistence |
| 20 | O-5 text variant (S-05, S-09) |
| 21 | S-09 duplicate message (also the S-05 inline bucket field) |
| 22 | S-09 reserved name message |
| 23 | S-09 40-character and S-05 120-character messages and counters |
| 24 | S-05 calendar from today; past date on save |
| 25 | S-08 ordering |
| 26 | Shared row "Firm" text; S-05 Firm footer |
| 27 | O-1 Undo; stacked toasts |
| 28 | S-08 done button, row leaves |
| 29 | S-08 sprint badge |
| 30 | S-05 no-bucket state, inline name prefilled "Inbox" |
| 31 | 2.1 step 1; S-07 no-buckets state |
| 32 | O-1 timing, 6 s, independent windows |
| 33 | O-1 bucket undo restores sprint membership |
| 34 | O-4 Done sentence; S-02 Done; O-1 restores |
| 35 | S-08, S-05 "Mark done" in no sprint → O-1 "Marked done" |
| 36 | Global: no done list; S-02 Done holds sprint tasks only |
| 37 | S-08 badges; no carried marker |
| 38 | O-3 from the S-08 swipe; submenu and S-05 menu |
| 39 | O-2 after S-05 save |
| 40 | O-2 suppression rules |
| 41 | S-05 default bucket after deletion |
| 42 | S-08, S-05, S-02 Next sprint: no done |
| 43 | O-1 timing with VoiceOver or Switch Control |
| 44 | O-2 not repeated for the same task and date |
| 45 | O-2 again after a change to another date |
| 46 | S-02 Done: checkmark un-does, row opens S-05 |
| 47 | O-1 timing: focus moves and screen changes keep the toast |
| 48 | S-05 expired while open → S-12 switched in place |
| 49 | S-05 title saved trimmed |
| 50 | S-09 case-only rename accepted |
| 51 | O-1 bucket deletion ends its tasks' toasts; O-4; S-07, S-08 |

### 5.2 Sprints (SP, 67)
| AC | Covered by |
|---|---|
| 1 | S-01, 2 weeks checked, no Skip |
| 2 | S-01 "Start my first sprint" with the default |
| 3 | S-01 other row + "Start my first sprint" |
| 4 | S-01 resumed; 2.1 step 7 |
| 5 | S-02 header position line |
| 6 | S-06 footer: this sprint keeps its last day |
| 7 | S-06; S-03b range; S-02 after rollover |
| 8 | S-06 tap confirms; footer says when it applies |
| 9 | S-06 latest wins |
| 10 | 4.5; S-02 new sprint state |
| 11 | Global: one header, one This sprint section |
| 12 | S-04 across buckets, multi-select |
| 13 | S-02 row meta line |
| 14 | S-08 badge, attributes unchanged |
| 15 | S-02 empty states; Global no auto-add |
| 16 | S-04 excludes tasks in a sprint |
| 17 | S-04 excludes done tasks |
| 18 | S-02 empty states, full-screen and inline |
| 19 | S-05 from My Sprint: defaults, lands in This sprint |
| 20 | S-05 title required, spaces only counts as empty |
| 21 | S-08 shows the task with "This sprint" |
| 22 | S-05 bucket chip; caption "Adds to this sprint" |
| 23 | S-05 edit from S-02, stays in its section |
| 24 | S-02 done button → Done at once |
| 25 | S-02, S-05 "Send back to bucket", no toast |
| 26 | Global offline |
| 27 | Global, no permissions |
| 28 | Global persistence |
| 29 | O-5 text variant from S-05 |
| 30 | "+" in S-02, S-07, S-08 |
| 31 | S-02 Done: checkmark un-does, row opens details |
| 32 | 4.5 step 3, Done cleared |
| 33 | S-02 Next sprint section; S-04 segment |
| 34 | S-04, O-3: no message for later deadlines |
| 35 | S-02, S-08 Delete; O-4; row leaves S-02 |
| 36 | S-02 expired row leaves silently |
| 37 | S-04 excludes Expired; S-10 no "Add to sprint" |
| 38 | S-02 effort line, "+" totals |
| 39 | S-02 section order and sorting |
| 40 | Shared row carried marker |
| 41 | S-02 opened after missed sprints, no screen |
| 42 | Global date evaluation; clock change |
| 43 | O-3; S-04 segmented destination |
| 44 | S-02 no move-to-next action |
| 45 | S-02 last-day header |
| 46 | 2.1 step 5 |
| 47 | O-4 + O-1 with S-02 Done |
| 48 | O-1 "Marked done" for tasks in no sprint (S-08, S-10) |
| 49 | S-02 send back resets the count; 4.5 rules |
| 50 | O-2 after save; not repeated |
| 51 | 4.3 compact card at the top |
| 52 | S-02 Next sprint rows, S-08, S-05: no done until it starts |
| 53 | O-1 timing |
| 54 | Global evaluation on return; 4.5 |
| 55 | Global evaluation at midnight; 4.5 |
| 56 | S-05 default bucket after deletion |
| 57 | 4.5 step 4 |
| 58 | 4.3 card appears later |
| 59 | 4.3 compact with "Nothing left to decide."; S-03 start rule 3 |
| 60 | 1.4 More menu "Plan" entry; no card |
| 61 | O-1 timing: tab switches keep toasts |
| 62 | S-02 expired state; S-12 switched in place; 4.5 step 1 |
| 63 | S-02 Next sprint ordering |
| 64 | S-02, S-05 send back: no undo toast; O-1 copy |
| 65 | S-02 Done and S-05 done set: no "Send back to bucket" |
| 66 | S-L launch alert; 1.1; 2.1 step 0 |
| 67 | S-02 header Day 1 after clock set back; Global clock |

### 5.3 Sprint Planning (PL, 47)
| AC | Covered by |
|---|---|
| 1 | S-03b data rule |
| 2 | S-03b data rule: inside the planned sprint only |
| 3 | S-03b data rule: no Someday |
| 4 | S-03b data rule: not done |
| 5 | S-03b row "Firm" text |
| 6 | S-03b Add → S-02 Next sprint |
| 7 | S-03b Skip with O-1; skipped not listed again |
| 8 | S-03b Leaving and S-03: closing adds and skips nothing |
| 9 | S-04 pushed, destination fixed |
| 10 | S-03b data rule; S-04 excludes tasks in a sprint |
| 11 | S-03 Close; 4.5 |
| 12 | 4.3 compact card; no warning |
| 13 | S-02, S-04, O-3 still work without planning |
| 14 | 4.3 no card; S-03b "Nothing is due in the next sprint." |
| 15 | Global offline |
| 16 | Global, in-app only |
| 17 | Global persistence; S-02 Next sprint |
| 18 | S-03b live updates |
| 19 | S-03b live updates: accepted task stays |
| 20 | S-03b Skip; S-04 lists skipped tasks |
| 21 | O-5 action variant in S-03b |
| 22 | S-03b ordering |
| 23 | O-1 "Added to …" + Undo |
| 24 | S-03b no "Add all" |
| 25 | S-03b next-sprint total |
| 26 | S-03b data rule: not in Expired |
| 27 | S-03b modes; 1.4 "Plan this sprint"; no card |
| 28 | 1.4 More "Plan" opens S-03b |
| 29 | 2.1 step 5 |
| 30 | S-03b no create; "No tasks yet" with Close only |
| 31 | S-03b data rule: last day included |
| 32 | 4.3 card title; S-03 start rule |
| 33 | 4.3 check day |
| 34 | S-03b data rule, next-sprint mode |
| 35 | 4.3 compact until sprint end |
| 36 | S-03b this-sprint mode range and ordering |
| 37 | S-04 pushed in this-sprint mode, active sprint |
| 38 | 1.4 no "Plan this sprint" in sprint 1 or from day 3; no card |
| 39 | S-03b total excludes undecided tasks; 4.5 |
| 40 | 4.3 card appears later |
| 41 | 4.3 compact "Nothing left to decide."; S-03b "All suggestions handled." |
| 42 | O-1 timing after Add or Skip |
| 43 | Global evaluation; S-03b live updates and mode change |
| 44 | O-1 timing: closing planning keeps the toast |
| 45 | S-03b Skip toast and its Undo |
| 46 | S-03b this-sprint total includes done tasks |
| 47 | S-03b Leaving; 4.3 card keeps counting untouched suggestions; 4.5 step 7 |

### 5.4 Sprint Check (SC, 50)
| AC | Covered by |
|---|---|
| 1 | 4.3 full card → S-03a |
| 2 | 4.3 no card before the check day; More has no check entry |
| 3 | S-03a list contents |
| 4 | S-03a row meta line |
| 5 | S-03a "Done" → S-02 Done |
| 6 | S-03a "Carry to next sprint" → S-02 Next sprint |
| 7 | 4.5 step 2, "Carried" |
| 8 | S-08 badge "Next sprint" |
| 9 | S-03a "Send back to bucket" |
| 10 | S-03a per-task actions only, no bulk |
| 11 | S-03a undecided rows stay; Global |
| 12 | S-03a per-row choices |
| 13 | S-03 Close, no warning |
| 14 | 4.3 compact card reopens S-03 by the start rule |
| 15 | 4.3 card lifecycle |
| 16 | S-03a live list |
| 17 | S-03a live list |
| 18 | S-03a live list |
| 19 | S-03a has no edit; attributes unchanged |
| 20 | Global offline |
| 21 | 4.3 card, in-app only |
| 22 | Global persistence |
| 23 | O-5 action variant in S-03a |
| 24 | S-03a "Nothing left to decide." |
| 25 | 4.3 check day from the active sprint's length; S-06 |
| 26 | Global: nothing changes until the user acts or the sprint ends |
| 27 | 4.5 step 2 |
| 28 | S-03a three equal text-only buttons |
| 29 | Shared row carried marker; 4.5 rules |
| 30 | S-02 Next sprint row "Send back to bucket" |
| 31 | S-03a excludes expired tasks |
| 32 | S-03a ordering with tie-break |
| 33 | S-03a live list; 4.3 no new prompt |
| 34 | S-02 Done: checkmark un-does |
| 35 | 4.5 steps 2 and 4 |
| 36 | S-03a no undo toast |
| 37 | S-03a rows not tappable |
| 38 | 4.3 check day |
| 39 | 4.3 card title |
| 40 | S-02 send back resets the count |
| 41 | 4.3 compact card; gone at sprint end |
| 42 | O-1 above the sheet; Undo restores the row |
| 43 | 4.3 card appears later |
| 44 | 4.3 compact; S-03a "Nothing left to decide." |
| 45 | O-1 timing while S-03a is open |
| 46 | Global evaluation; 4.3 card appears |
| 47 | S-02 Next sprint, S-08, S-05: no done |
| 48 | O-1 timing: leaving the check keeps the toast |
| 49 | 4.5 step 4: carried count kept |
| 50 | 4.5 step 1: count reset on expiry |

### 5.5 Expired Bucket (EX, 52)
| AC | Covered by |
|---|---|
| 1 | Global evaluation; S-10 |
| 2 | Global: Someday never expires |
| 3 | Global: done tasks never expire |
| 4 | S-10 contents |
| 5 | S-10 label "Due 3 days ago" |
| 6 | S-10 meta line; S-12 labelled rows |
| 7 | Global evaluation on launch and return |
| 8 | Global, no notifications; 1.1 no tab or icon badge |
| 9 | S-11 success → original bucket; O-2 / O-6 name it |
| 10 | S-11 calendar limit and footer |
| 11 | S-10 Delete (neutral tint), O-1 |
| 12 | O-1 Undo → S-10 |
| 13 | Global: no automatic actions; S-11 no suggested date |
| 14 | S-10 per-task actions only |
| 15 | S-10 expires again like any other |
| 16 | S-07 Expired row hidden when empty |
| 17 | Global offline |
| 18 | Global, no permissions |
| 19 | Global persistence |
| 20 | O-5 date and action variants |
| 21 | S-07 Expired row: no rename or delete |
| 22 | S-10 text label only |
| 23 | S-02 row leaves; S-03a excludes; S-10 lists it |
| 24 | S-07 count badge |
| 25 | S-11 quick options and calendar with no day selected |
| 26 | S-11 "Save as Someday" |
| 27 | S-11 type control |
| 28 | S-10 done button → O-1 "Marked done" |
| 29 | S-10 ordering with tie-break, no limit |
| 30 | S-10, S-12 no "Add to sprint"; S-04 excludes |
| 31 | S-08 excludes expired tasks |
| 32 | O-4 count includes expired tasks |
| 33 | Global clock change: nothing returns |
| 34 | S-10 last task: pop to S-07, toast kept |
| 35 | S-05 calendar limit |
| 36 | S-10 "Due yesterday" |
| 37 | S-11 quick options from today |
| 38 | S-07 Expired row first |
| 39 | S-12 edit title and effort, stays in Expired |
| 40 | S-12 read-only rows; S-10 no move action |
| 41 | O-1 Undo after mark done |
| 42 | O-1 Undo after bucket delete restores expired tasks |
| 43 | O-1 timing with VoiceOver or Switch Control |
| 44 | Global evaluation at midnight; S-07, S-10 update |
| 45 | Global evaluation on return |
| 46 | S-11 → O-2 Extend form; not repeated |
| 47 | O-1 timing: the pop keeps the toast |
| 48 | S-12 switched in place |
| 49 | S-12 switched in place: deadline only via Extend |
| 50 | O-1 bucket deletion ends its tasks' toasts |
| 51 | S-10 date label after clock set back; Global clock |
| 52 | O-5 evaluation variant; 4.4; 4.5 step 1 |

---

## 6. Resolved conflicts and design notes

### 6.1 Resolved between documents
1. **App name.** TodoSprint (D-11 A), as in DESIGN.md; "TodoSoon" in DECISIONS row 11 and VISION.md is superseded.
2. **Expired marking.** "Overdue 3 days" plus colour (DECISIONS row 41) is replaced by "Expired tasks use neutral wording" ("Due 3 days ago", no colour).
3. **"Add to this sprint?" repetition.** P-4 (BT AC-39, AC-44, AC-45).
4. **Planning on days 1–2.** P-1 (PL AC-27, AC-34, AC-36 to AC-38; SP AC-60).
5. **Done on a Next sprint task.** P-2 (BT AC-42, SP AC-52, SC AC-47).
6. **"When the app opens" and midnight.** P-7.
7. **Card after the check day began.** P-8.
8. **Default bucket after deletion.** P-9.
9. **Planning total and undecided tasks.** P-10.
10. **Next sprint tasks across missed sprints.** P-11, refined by SC AC-49 (a carried task keeps its count).
11. **DESIGN rule 3 and the picker.** D-13 A.
12. **DESIGN rule 4 and the transient bars.** D-16 A and OP-1; O-2 is sprint-specific.
13. **"The user's next action".** OP-2: only a data change ends a toast.
14. **A task expiring while its edit sheet is open.** OP-3.
15. **Untouched suggestions.** The earlier PL AC-8 wording (untouched suggestions count as ignored) is replaced: closing planning decides nothing and only an explicit Skip, with its undo toast, removes a suggestion (DECISIONS "FSD changes from the UX specs and TSDs"; PL AC-8, AC-45, AC-47).
16. **Firm footer copy.** DP-2's wording (Firm labelled and listed first) is replaced by "Firm deadlines are labelled.": Firm-first ordering applies only in the check, planning and Expired; buckets and My Sprint order by deadline then creation date.
17. **Bucket name of a deleted bucket.** Creating or renaming to it ends that deletion's undo toast, so BT AC-21 can never be broken by an Undo.
18. **Clock set back.** The sprint never moves back and the header shows Day 1 (SP AC-67); "Plan this sprint" follows the normal days-1-and-2 rule; Expired labels show the date (EX AC-51).

### 6.2 Design notes (in force)
1. **No red on Expired.** The Delete swipe, context-menu Delete and S-12 Delete use a neutral tint and no destructive role. Elsewhere (S-02, S-05, S-07, S-08, O-4, O-7) the system destructive red stays as a standard component (rule 4).
2. **"Carried 2 times" and "no guilt, no streaks".** The count is required (SP AC-40, SC AC-29). Plain secondary text, no emphasis, no message, and shown only in My Sprint and the check (SC-D3).
3. **"No required fields beyond the title" with no bucket.** The inline bucket name is prefilled "Inbox". Firm and Soft need a date only after the user picks that type.
4. **Custom transient elements.** O-1 and O-6 are the two rule 4 exceptions; O-2 is sprint-specific.
5. **Date picking.** System `UICalendarView`, which can show no selected day (D-15 A).
6. **Stacked toasts with assistive technology.** With VoiceOver or Switch Control the next data change ends every live toast, so the "2 more" line appears in practice only without assistive technology.
7. **Switching a sheet in place and rule 5.** No message; the read-only deadline row and the changed buttons are the only signs.
8. **The evaluation retry alert and rule 5.** EX AC-52's alert is a save failure, worded about saving; it says nothing about expiry, so rule 5 ("never an alert" about expired tasks) holds.

---

## 7. Decided

All entries were accepted as recommended on 2026-12-28. Records: "UX" = DECISIONS "UX decisions D-1 to D-19"; "FSD" = "FSD changes P-1 to P-11"; "OP" = "Open points OP-1 to OP-3"; "Specs" = "UX specs: choices DP, DS, PL-D, SC-D, DX"; "FSD-2" = "FSD changes from the UX specs and TSDs"; "Tech" = "Technical points accepted"; "Latest" = "Firm footer wording, deleted bucket name, clock set back".

| ID | Chosen | Where it applies here | Record |
|---|---|---|---|
| D-1 | A. Tab bar, two tabs | 1.1, 1.2, 1.4, O-1 | UX |
| D-2 | A. List of buckets, drill in | S-07, S-08 | UX |
| D-3 | A. Task tap opens the edit sheet | S-02, S-05, S-08, S-12 | UX |
| D-4 | A. Glass bar after saving | O-2, S-05, S-11 | UX |
| D-5 | A. Compact row at the top | S-02, 4.3 | UX |
| D-6 | A. Three equal borderless buttons | S-03a | UX |
| D-7 | A. Segmented destination in the picker | S-04 | UX |
| D-8 | A. Checkmark un-does, row opens details | S-02 | UX |
| D-9 | B. Checkmark list with last days | S-01 | UX |
| D-10 | B. Small sheet, inline errors | S-09 | UX |
| D-11 | A. TodoSprint | 6.1 item 1 | UX |
| D-12 | A. Stacked toasts, three visible | O-1, 6.2 item 6 | UX |
| D-13 | A. Rule 3 means "create a task" | S-04, 4.2, 4.3 | UX |
| D-14 | B. No search in the picker | S-04 | UX |
| D-15 | A. Calendar with no day selected | S-05, S-11 | UX |
| D-16 | A. Glass undo toast, rule 4 exception | O-1 | UX |
| D-17 | A. Ask before discarding | S-05, S-12, O-7 | UX |
| D-18 | A. No hint for early deadlines | S-04, 4.2 | UX |
| D-19 | B. Short bar after extending | S-11, O-6 | UX |
| P-1 to P-11 | As listed in DECISIONS (planning on days 1–2; no Done on Next sprint; toast timing with assistive technology; BT AC-39 wording; P-5 not needed; checkmark un-does; return and midnight; card after the check day began; default bucket; planning total; Next sprint across missed sprints) | 1.4, S-02, S-03, S-03b, S-05, O-1, O-2, Global states, 4.3, 4.5 | FSD |
| OP-1 | A. Rule 4 allows the extend bar | 1.3, O-6 | OP |
| OP-2 | A. Only data changes end a toast | O-1, O-2, O-6 | OP |
| OP-3 | B. Edit sheet switches in place | 1.3, S-05, S-12, Global states, 4.4, 4.5 | OP |
| DP-1 | Stay on My Buckets after creating a bucket | S-07 | Specs |
| DP-2 | Firm footer in the editor (copy replaced by "Latest") | S-05 | Specs |
| DP-3 | Live counter within 10 characters of the limit, plus the message on save | S-05, S-09 | Specs |
| DS-1 / PL-D3 | Header, range and total scroll away as list content | S-02, S-03b | Specs |
| DS-2 | Done section always expanded | S-02 | Specs |
| DS-3 | Done moves to Done at once | S-02, S-08 | Specs |
| DS-4 | "+" on totals with a 10h+ task | S-02, S-03b | Specs |
| PL-D1 | Add and Skip equal borderless buttons below each suggestion | S-03b | Specs |
| PL-D2 | "Add other tasks" in an always-visible bottom toolbar | S-03b, 1.4 | Specs |
| SC-D1 | Check choices text only | S-03a | Specs |
| SC-D2 | Bottom bar hidden in "Nothing left to decide." | S-03a, 1.4 | Specs |
| SC-D3 | Carried marker in My Sprint and the check only | S-02, 4.5, 6.2 item 2 | Specs |
| DX-1 | S-12 read-only deadline and bucket as labelled rows | S-12 | Specs |
| DX-2 | Extend sheet names the task | S-11 | Specs |
| F-BT | Trimmed titles, spaces-only is empty; case-only rename allowed | S-05, S-09 | FSD-2 |
| F-SP | Next sprint ordered by deadline then creation; no undo after send back | S-02, O-1 | FSD-2 |
| F-PL | Skip has an undo toast; this-sprint total counts done tasks; closing planning leaves untouched suggestions alone | S-03b, O-1, 4.3 | FSD-2 |
| F-SC | Count kept from a passed Next sprint section; reset on expiry; Firm first then oldest created | S-03a, 4.5 | FSD-2 |
| F-EX | Same tie-break; bucket deletion ends its tasks' toasts; date label after clock set back | S-10, O-1 | FSD-2 |
| T-1 | "Can't open your tasks" launch alert, "Try Again" only | S-L, 1.1, 2.1 | Tech |
| T-2 | Clock set back: sprint never moves back, header Day 1 | S-02, Global states | Tech |
| T-3 | No "Send back to bucket" on Done tasks | S-02, S-05 | Tech |
| T-4 | Card recorded even if My Sprint is never opened | 4.3 | Tech |
| T-5 | Failed move into Expired: retry alert about saving | O-5, 4.4 | Tech |
| T-6 | Offer only on a date change; last used bucket = bucket of the most recently created task; a date not accepted is not offered again | O-2, S-05 | Tech |
| L-1 | Firm footer "Firm deadlines are labelled." | S-05, 6.1 item 16 | Latest |
| L-2 | Creating or renaming to a deleted bucket's name ends its undo toast | S-09, O-1, 6.1 item 17 | Latest |
| L-3 | After a clock set back, Day 1 counts as day 1 for "Plan this sprint" | 1.4, Global states | Latest |

---

## Review disposition

Revision 1 handled every Blocking and Should fix finding of the three review files; later revisions did not reopen any. "Fixed" = changed in this document; "Decided" = settled by a section 7 choice; "Disagree" = FSD-defined behaviour kept.

| File | Finding → disposition |
|---|---|
| app-flow-ac-coverage.md | B1 Decided D-12 A. B2 Fixed (this-sprint mode) + Decided P-1. S1 Fixed (data rule). S2 Fixed (start rule) + Decided P-8. S3 Fixed (O-1 above sheets). S4 Fixed (first-launch invitation). S5 Decided D-4 A (P-5 not needed). S6 Decided P-2. S7 Fixed (S-11 footer). S8 Fixed (this-sprint copy). |
| app-flow-design-compliance.md | B-1 Decided D-13 A. B-2 Fixed (neutral Expired Delete). S-1 Fixed (1.3 wording). S-2 Decided D-16 A, OP-1. S-3 Fixed (carry entry) + Decided P-2. S-4 Fixed + Decided P-3, OP-2. S-5 Fixed (wrapping). S-6 Fixed (app-wide accessibility). S-7 Fixed (card buttons). S-8 Decided D-3 A. S-9 Fixed (Inbox prefill). S-10 Decided D-6 A. S-11 Fixed (return key). S-12 Fixed (S-11 detents). S-13 Fixed (no sheet on a sheet). S-14 Decided D-1 A + Fixed (labels). |
| app-flow-walkthrough.md | B-1 Fixed + Decided P-7. B-2 Fixed + Decided P-1. B-3 Decided P-2. B-4 Decided D-12 A. B-5 Decided D-1 A. SF-1, SF-2, SF-3 Fixed (onboarding copy and alert). SF-4 Fixed + Decided P-9. SF-5 Fixed (captions, empty state). SF-6 Decided D-4 A. SF-7 Fixed (labels). SF-8 Fixed; Disagree in part (SC AC-36, AC-37). SF-9 Decided P-10. SF-10 Fixed + Decided P-8. SF-11 Fixed (O-1 placement). SF-12 Decided D-18 A. SF-13 Fixed + Decided D-14 B; Disagree in part (SP AC-44). SF-14 Decided P-11; Disagree in part (SP AC-32, AC-41; EX 3.1). SF-15 Fixed; Disagree in part (EX AC-14). SF-16 Decided D-19 B. SF-17 Fixed (row count, O-4). SF-18 Fixed + Decided P-9. SF-19 Fixed (sheet closes at sprint end). |

Nits were handled in Revision 1 (one calendar, O-5 variants, O-3 Cancel note, inline deadline control, full swipe off, glass layering and others).

---

## Open points

1. **OP-4 (decided 2026-12-28). Card and check when the clock is set back before the check day.** The card stays visible until the sprint ends, in its current state, as `docs/design/ux/sprint-planning.md` 2.2 says. An open check sheet closes on its own, and nothing is written. `docs/tsd/sprint-check.md` follows this rule.
