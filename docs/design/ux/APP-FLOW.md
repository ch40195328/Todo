# APP-FLOW.md — TodoSprint

Status: Approved

Inputs (all verified "Status: Approved"): `docs/vision/VISION.md`, `docs/roadmap/V1.md`, `docs/design/DESIGN.md`. Also read: `docs/DECISIONS.md` and the five FSDs in `docs/fsd/` (all Approved): Buckets and Tasks (BT), Sprints (SP), Sprint Planning (PL), Sprint Check (SC), Expired Bucket (EX).

Revisions:
- Revision 1: one fix pass against `docs/reviews/app-flow-ac-coverage.md`, `docs/reviews/app-flow-design-compliance.md` and `docs/reviews/app-flow-walkthrough.md`. Each Blocking and Should fix finding is listed in "Review disposition".
- Revision 2: applies the product owner's decisions recorded in `docs/DECISIONS.md` (2026-12-28, "UX decisions D-1 to D-19" and "FSD changes P-1 to P-11"). Every decision is now shown only as the chosen option (section 7). The FSDs already carry P-1 to P-11; DESIGN.md rule 3 now reads "create a task" and rule 4 has an exception for the undo toast.
- Revision 3: applies the accepted answers to Open points OP-1 to OP-3 (`docs/DECISIONS.md`, 2026-12-28, "Open points OP-1 to OP-3"). DESIGN.md rule 4 now also allows the short confirmation bar after extending (O-6). The FSDs carry the new ACs (BT AC-47, AC-48; SP AC-61, AC-62; PL AC-44; SC AC-48; EX AC-47 to AC-49), which are added to section 5.

AC references use the FSD prefix: `BT AC-1`, `SP AC-1`, `PL AC-1`, `SC AC-1`, `EX AC-1`.

This document defines the app-level structure. Per-screen detail (full layouts, all copy, every state) belongs in the feature UX docs (`docs/design/ux/<feature>.md`). Copy here covers the main strings.

**Example dates.** All examples use one calendar, the one in SP AC-5 and EX AC-37: sprint 1 starts Sun 30 Dec and ends Sat 12 Jan (14 days); day 5 is Thu 3 Jan; Wed 9 Jan is day 11; the check day (day 13) is Fri 11 Jan; the next sprint runs Sun 13 Jan – Sat 26 Jan. Dates are shown in the device locale's format.

---

## 1. Navigation structure

### 1.1 Top level
- Two core views, **My Sprint** (home) and **My Buckets** (DESIGN rule 1, DECISIONS "two simple core views"), are the two tabs of an iOS 26 Liquid Glass `TabView` (D-1 A).
  - Tab 1: "My Sprint" (symbol `checklist`). Tab 2: "My Buckets" (symbol `folder`).
  - Each tab keeps its own NavigationStack and navigation state. Tapping the active tab again pops it to its root (system behaviour).
  - My Buckets is one tap from anywhere (DESIGN rule 1).
- The app always opens on the My Sprint tab after onboarding. Before onboarding is complete it opens on Onboarding, with no tab bar (SP 3.7).
- There are no other top-level destinations. Sprint settings are reached from My Sprint (SP 3.2).
- No red badges anywhere (DESIGN anti-goals). The Expired count shows as a standard List row badge on the Expired bucket row only, never on a tab or the app icon.

### 1.2 Hierarchy

```
App launch
├── Onboarding (first launch only, until confirmed; no tab bar)
└── Tab bar
    ├── Tab "My Sprint"  [home]
    │   ├── Wrap-up card -> Wrap-up flow sheet (one NavigationStack)
    │   │      ├── Sprint check
    │   │      └── Sprint planning -> Add tasks picker (pushed, destination fixed)
    │   ├── + New task -> Task editor sheet (new, lands in this sprint)
    │   ├── Add tasks -> Add tasks picker sheet (This sprint / Next sprint)
    │   ├── More menu -> "Plan next sprint", or "Plan this sprint" on days 1-2 of a sprint after the first
    │   │             -> "Sprint settings" -> Sprint settings sheet
    │   └── Task row -> Task editor sheet (edit mode)
    └── Tab "My Buckets"
        ├── + New task -> Task editor sheet (new, default bucket)
        ├── New bucket -> Bucket name sheet
        ├── Expired (only when it holds tasks, always first)
        │   ├── Expired task row -> Expired task details sheet (title, effort only)
        │   │      └── Extend… -> Extend (pushed inside that sheet)
        │   └── Extend -> Extend sheet
        └── Bucket row -> Bucket detail
            ├── + New task -> Task editor sheet (this bucket preselected)
            ├── Task row -> Task editor sheet (edit mode)
            ├── Add to sprint -> pull-in choice (This / Next sprint)
            └── Rename / Delete bucket
```

### 1.3 Presentation rules
- **Sheets** for focused, short tasks: Task editor (new and edit), Expired task details, Add tasks picker (from My Sprint), Wrap-up flow, Sprint settings, Bucket name, Extend. Every sheet has a Cancel, Close or Done button, so none blocks the user. The only exception is Onboarding, which cannot be skipped (SP AC-1).
- **No sheet opens on top of another sheet.** Inside a sheet, a further step is pushed onto that sheet's own NavigationStack (the picker inside the Wrap-up flow; Extend inside Expired task details) or shown inline (the deadline calendar inside the Task editor). When a task expires while its edit sheet is open, that same sheet changes its content to Expired task details; no second sheet opens (OP-3, S-12).
- **Push** (NavigationStack) for browsing: My Buckets to Bucket detail and to Expired.
- **Confirmation dialog** (system `confirmationDialog`) for exactly three things:
  - the pull-in choice ("Add to this sprint" / "Add to next sprint", O-3), which uses the dialog as a system action chooser rather than a confirmation;
  - deleting a bucket (O-4);
  - discarding typed text in the Task editor (O-7, D-17 A).
  - Nothing else asks for confirmation: deleting a task never does (BT 3.2, EX 3.7). The system "Cancel" button is always present and is not an extra choice.
- **Alert** only for save failures (BT 3.5, SP 3.6, PL 3.8, SC 3.6, EX 3.11), see O-5. Any text the user typed stays in the sheet.
- **Transient bars.** Three kinds, all drawn only with system glass material, system type and system `Button`s, and all hosted in one app-level overlay above every screen and sheet:
  - O-1 undo toast, covered by the first DESIGN rule 4 exception (D-16 A);
  - O-2 "Add to this sprint?" offer, a sprint-specific element (D-4 A);
  - O-6 extend confirmation, with no Undo (D-19 B), covered by the second DESIGN rule 4 exception, the short confirmation bar after extending (OP-1).
- **Expired tasks:** nothing announces that a task expired. There is no red, no banner, no alert and no modal about a task having expired (DESIGN rule 5). Sheets and alerts on Expired screens are only ones the user starts (Extend, details) or save-failure alerts; the one exception is an edit sheet the user already had open, which switches in place to Expired task details without any message (OP-3). No control on an Expired screen is red: the Delete swipe and the Delete buttons there use a neutral system tint (see S-10, 6.2 item 1).

### 1.4 Toolbar map
| View | Leading | Trailing |
|---|---|---|
| My Sprint | (none) | "Add tasks" (`text.badge.plus`, label "Add existing tasks"), "+" (`plus`, label "New task"), More (`ellipsis`, label "More"): "Plan next sprint" (or "Plan this sprint" on days 1-2 of a sprint after the first, see S-03b), "Sprint settings" |
| My Buckets | (none) | "New bucket" (`folder.badge.plus`, label "New bucket"), "+" (`plus`, label "New task") |
| Bucket detail | Back | "+" (`plus`, label "New task"), More (`ellipsis`, label "More"): "Rename bucket", "Delete bucket" |
| Expired | Back | (none: you cannot create tasks here, EX 3.1) |

- The "+" always opens the Task editor directly (no menu), so creating a task stays at 2 taps ("+", "Save") (DESIGN rules 2 and 3).
- Every icon-only button has the accessibility label shown in the table and supports the Large Content Viewer, so its name can be read at accessibility text sizes. The tab bar items use the system tab bar, which already does this.
- The More menu always has exactly one "Plan" entry. Its label depends on the day (PL 3.1, PL AC-28, SP AC-60):
  - days 1 and 2 of a sprint after the first: "Plan this sprint" (this-sprint mode);
  - every other day, including days 1 and 2 of sprint 1: "Plan next sprint" (next-sprint mode).

### 1.5 Navigation diagram

```mermaid
flowchart TD
    Launch([App launch]) --> OnbDone{Onboarding confirmed?}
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
    CHK -- Next --> PLN
    PLN -- Add other tasks, pushed --> PICKP[S-04 picker inside the flow]

    MB -- plus --> ED
    MB -- New bucket --> BN[S-09 Bucket name sheet]
    MB -- Expired row --> EXP[S-10 Expired]
    MB -- bucket row --> BD[S-08 Bucket detail]

    BD -- plus --> ED
    BD -- task row --> EDE
    BD -- Add to sprint --> CH[O-3 Pull-in choice]
    BD -- Rename --> BN
    BD -- Delete bucket --> DEL[O-4 Delete confirmation]

    EXP -- Extend --> EXT[S-11 Extend sheet]
    EXP -- task row --> EXD[S-12 Expired task details sheet]
    EXD -- Extend, pushed --> EXTP[S-11 Extend inside S-12]
    EDE -. task expires while open, same sheet .-> EXD
```

---

## 2. Onboarding flow

Decided inputs: one question only; sprint length is 1 to 4 whole weeks, 2 preselected; you cannot skip it; the first sprint starts the day onboarding finishes, whatever the time of day; it ends in My Sprint; there is no planning offer, no card and no extra view (SP 3.1, SP AC-1 to AC-4, AC-46, PL AC-29, DECISIONS 2026-12-28).

### 2.1 Steps
1. **Very first launch only.** The app creates the "Inbox" bucket once (BT 3.1). It is never created again, including on later launches before onboarding is finished and after the user deletes it (BT AC-31).
2. **S-01 Onboarding** is shown full screen, with no Close or Skip control and no tab bar.
   - Title: "How long are your sprints?"
   - Body: "A sprint is a short stretch of time you commit to. Your tasks live in buckets, starting with Inbox, and you choose which ones go into each sprint."
   - A checkmark list (inset grouped, D-9 B) with four rows, each showing the last day of a first sprint of that length:
     - "1 week · last day Sat 5 Jan"
     - "2 weeks · last day Sat 12 Jan" (checked by default)
     - "3 weeks · last day Sat 19 Jan"
     - "4 weeks · last day Sat 26 Jan"
   - Footer: "Today is day 1 of your first sprint. You can change the length later in Sprint settings."
   - Primary button (glass prominent): "Start my first sprint".
3. **Accept the default (one tap):** the user taps "Start my first sprint". The length is 2 weeks and sprint 1 starts today (SP AC-2).
4. **Or choose another length:** the user taps the 1, 3 or 4 weeks row, which moves the checkmark, then taps "Start my first sprint" (SP AC-3).
5. **Saving.** If saving fails, an alert titled "Couldn't start your sprint" reads "Your choice is still selected. Try again." with the buttons "Try Again" and "OK". "OK" closes the alert and leaves the user on S-01 with the selection kept, so the alert is never a dead end.
6. **Lands on S-02 My Sprint** with the tab bar, in the "new sprint, no tasks" empty state (2.2). No card, no tip and no extra view (SP AC-46, PL AC-29). Sprint 1 never offers "Plan this sprint" (SP AC-60, PL AC-38).
7. **Interrupted.** If the app is closed before step 3 or 4 completes, the next launch shows S-01 again with 2 weeks checked. No sprint length is saved and no sprint starts (SP AC-4). The Inbox from step 1 stays and is not created again.
8. **Past midnight on S-01.** If the day changes while S-01 is open, the row dates recompute at local midnight (Global states). The sprint starts the day the user taps "Start my first sprint" (SP 3.1).

Works offline, needs no account and asks for no permission (SP AC-26, AC-27).

### 2.2 First My Sprint state (after onboarding)
- Header: "Day 1 of 14, last day Sat 12 Jan". The effort line is hidden because the sprint has no tasks.
- Empty state (`ContentUnavailableView`): title "Nothing in this sprint yet", description "Add the tasks you're committing to for this sprint.", button "New task". "Add existing tasks" is not shown because no open tasks exist yet (SP AC-18).

### 2.3 Onboarding diagram

```mermaid
flowchart TD
    A([Very first launch]) --> B[Create Inbox bucket, once]
    B --> C[S-01 Onboarding<br/>checkmark list, 2 weeks checked<br/>no Skip, no Close, no tab bar]
    C --> D{User action}
    D -- Taps the 1, 3 or 4 weeks row --> C2[Checkmark moves to that row]
    C2 --> D
    D -- Taps Start my first sprint --> E[Save length]
    D -- Leaves the app --> R([Next launch, Inbox not created again])
    R --> C
    E --> F{Saved?}
    F -- No --> G[Start error alert<br/>Try Again or OK]
    G --> C
    F -- Yes --> H[Sprint 1 starts today, today is day 1]
    H --> I[S-02 My Sprint, empty state<br/>no planning offer, no card, no extra view]
```

---

## 3. Screen inventory

IDs are used in the AC coverage table (section 5). "S" means screen and "O" means overlay or transient element.

### S-01 Onboarding
- Purpose: choose the sprint length, then start sprint 1.
- Layout: see 2.1 step 2.
- States: default (2 weeks checked); another length checked; save error (alert with "Try Again" and "OK"); resumed after an interrupted onboarding.
- Accessibility: each length row is a button with the selected trait on the checked one ("2 weeks, last day Saturday 12 January, selected"). Rows wrap at large text sizes and are at least 44pt tall. The layout scrolls at accessibility text sizes, and the primary button stays reachable at the end of the scroll.

### S-02 My Sprint (home)
Top to bottom:
1. Navigation title "My Sprint". Toolbar as in 1.4.
2. Header: position line "Day 5 of 14, last day Sat 12 Jan" (SP AC-5, AC-45) and effort line "9 of 18h done" (SP AC-38). The effort line is hidden when the sprint has no tasks. There is no limit, warning or progress colour.
3. **Wrap-up card**, when it applies (section 4.3). It has a full state and a compact state; the compact state is a row at the top of the list (D-5 A). It is a plain inset grouped row, not glass.
4. Section **This sprint**: the not-done tasks, ordered by deadline (soonest first, no deadline last), then by creation date (SP AC-39).
5. Section **Next sprint**, only when it has tasks. Header: "Next sprint · starts Sun 13 Jan · 6h". Footer: "You can mark these done once the next sprint starts." The header and footer wrap onto more lines at large text sizes and are never truncated.
6. Section **Done**: tasks marked done in this sprint.

There is no card for this-sprint planning on any day (SP AC-60, PL AC-27, PL AC-38); it is reached from the More menu only.

**Task row (shared everywhere):**
- A leading done button (system `circle` / `checkmark.circle.fill`, 44pt target, label "Mark done, Call bank" or "Mark not done, Call bank"). Rows of tasks in the Next sprint section have no done button (P-2; see below).
- The title, which wraps fully and is never truncated (DESIGN rule 6).
- A meta line: "2h · Firm · Due Thu 10 Jan · Work". Deadline type text is "Firm", "Soft" or "Someday"; Someday has no date. "Firm" is the text label (BT AC-26), never colour alone.
- A carried task adds "Carried once" or "Carried 2 times" (SP AC-40), in the same secondary style as the rest of the meta line, never emphasised (see 6.2 item 2).
- Rows in My Buckets add the sprint badge "This sprint" or "Next sprint" (BT AC-37).

**Row interactions in My Sprint, This sprint section:**
- Done button: marks done and moves the task to Done (SP AC-24). This is 1 tap.
- Trailing swipe: "Send back to bucket" and "Delete" (Delete on the outer edge). Full swipe is off, so a long swipe never deletes. This is 1 tap after the swipe (DESIGN rule 3).
- Context menu (long press): "Edit", "Mark done", "Send back to bucket", "Delete".
- The same actions are available as VoiceOver custom actions on the row.
- "Send back to bucket" is also a visible button in the Task editor's edit mode, so it never depends on a hidden gesture.
- There is no "Move to next sprint" on current-sprint rows (SP AC-44).
- Tapping the row opens the Task editor sheet in edit mode (D-3 A).

**Next sprint section:**
- No done button, and no "Mark done" in the context menu, in VoiceOver custom actions or in the edit sheet, until that sprint starts (BT AC-42, SP AC-52, SC AC-47). The title starts at the leading edge.
- Trailing swipe "Send back to bucket" and "Delete" (SP AC-25, SC AC-30). Context menu "Edit", "Send back to bucket", "Delete". Row tap opens the edit sheet.
- When the next sprint starts, these tasks move into This sprint and get the done button like any other (SP AC-52).

**Done section:**
- The filled checkmark un-does the task: it returns to This sprint (SP AC-31, SC AC-34, BT AC-46). VoiceOver label "Mark not done, Call bank".
- Tapping the row elsewhere opens the edit sheet and changes nothing about the done state (D-8 A).
- Trailing swipe "Delete". Context menu "Edit", "Mark not done", "Delete".

**States:**
- **Empty, no open tasks anywhere:** full-screen empty state "Nothing in this sprint yet" with "New task" only.
- **Empty, open tasks exist:** the same, plus "Add existing tasks" (SP AC-18). The description adds: "Tasks you create in My Buckets join a sprint only when you add them."
- **The full-screen empty state is used only when This sprint, Next sprint and Done are all empty.** When This sprint has no tasks at all but Next sprint has tasks, the This sprint section shows an inline row "Nothing in this sprint yet." with the buttons "New task" and (if open tasks exist) "Add existing tasks", and the Next sprint section follows.
- **Populated.**
- **All done:** the This sprint section is replaced by the line "Everything in this sprint is done. The next sprint starts Sun 13 Jan." The Done section is shown and the sprint does not end early (SP 3.7).
- **Last day:** "Day 14 of 14, last day Sat 12 Jan" (SP AC-45).
- **New sprint after rollover:** the Done section is cleared (SP AC-32), carried tasks show "Carried…", and Next sprint tasks have moved into This sprint (SC AC-7).
- **Opened after missed sprints:** the same as rollover. No screen about the missed sprints is shown (SP AC-41). Undecided unfinished tasks are carried once and marked "Carried"; tasks that were in a passed sprint's Next sprint section are in This sprint without a "Carried" mark (SP AC-57, SC AC-35). Each missed sprint used the length in force when it began; a length change made before the absence applies to every sprint after the one it was made in (SP 3.2).
- **A task expired while in the sprint:** it is simply gone from the list, with no message (SP AC-36). With the app open, this happens at local midnight (SP AC-55). If the user has that task's edit sheet open, the task still leaves the list, and the sheet switches in place to S-12 with the typed text kept (SP AC-62; see S-12 "Switched in place").
- **Save error:** O-5.

### S-03 Wrap-up flow (sheet, one NavigationStack)
- Opens from the card, full or compact. **Start rule** (PL AC-32, SC AC-39, SC AC-41, SP AC-59, SC 3.7):
  1. Something is unfinished: it starts on S-03a.
  2. Nothing is unfinished and planning has suggestions: it starts on S-03b.
  3. Nothing is unfinished and planning has no suggestions (the card stays compact in this case, P-8): it starts on S-03a in its "Nothing left to decide." state.
- From the More menu, the same sheet opens directly on S-03b in the mode for the day (1.4).
- The toolbar has "Close" on every step. Closing at any point counts as dismissal; decisions already made stay applied, and no warning is shown (SC AC-13, PL AC-12).
- If the sprint the flow is about ends while the sheet is open, the sheet closes at local midnight, or on return to the app if it was in the background (Global states). Decisions made stay applied and undecided tasks are carried (SC 3.4). No message is shown (SP AC-41).

#### S-03a Sprint check
Top to bottom:
1. Title "Wrap up this sprint".
2. Subtitle "Choose what happens to each unfinished task. Carry moves it to the next sprint now. Anything you leave is carried when this sprint ends." Section footer: "Done tasks need no decision."
3. A list of the unfinished tasks of the active sprint, ordered by deadline (soonest first, no deadline last), with Firm before Soft on the same date (SC AC-32). Each row is the shared task row without the done button. It cannot be tapped and has no edit actions (SC AC-37).
4. Three equal borderless buttons under each task (D-6 A): "Done", "Carry to next sprint", "Send back to bucket".
   - Same style and size; none is preselected or emphasised (SC AC-28).
   - Each is at least 44pt tall. They sit side by side and stack vertically at full width at accessibility text sizes.
   - VoiceOver labels include the title: "Done, Call bank", "Carry to next sprint, Call bank", "Send back to bucket, Call bank".
5. Bottom toolbar: "Next: plan next sprint" (always enabled; undecided tasks just remain).

Behaviour:
- A choice applies at once. The row leaves the list with no undo toast (SC AC-36), and VoiceOver announces e.g. "Call bank, carried to next sprint".
- A choice is changed by taking the opposite action elsewhere (SC 3.3): a done task is un-done with its checkmark in the Done section; a carried task is sent back from the Next sprint section. A carried task cannot be marked done until the next sprint starts (SC AC-47).
- The list updates live for edits, deletions, undo and newly added tasks (SC AC-17, AC-18, AC-33, AC-42, AC-45).

States:
- **Populated.**
- **Complete (all decided) and reopened with nothing unfinished:** one shared state, "Nothing left to decide." with the button "Plan next sprint", which goes to S-03b. "Close" in the toolbar leaves. No summary (SC AC-24, SC AC-44, SC 3.7).
- **Save error:** O-5 action variant; earlier choices are kept (SC AC-23).

#### S-03b Sprint planning
Planning has two modes. The mode is set by the date (PL 3.1, PL AC-27, SP AC-60):
- **Next-sprint mode** plans the next sprint. It is reached from the card from the check day on (S-03 start rule), and from the More menu "Plan next sprint" on every day except days 1 and 2 of a sprint after the first.
- **This-sprint mode** plans the now-active sprint on days 1 and 2 of a sprint after the first (PL AC-27, AC-36 to AC-38). It is reached only from the More menu "Plan this sprint"; no card is shown for it. Tasks accepted or added go into the active sprint. It is never available in sprint 1, nor from day 3 on.

Top to bottom (next-sprint mode / this-sprint mode):
1. Title "Plan next sprint" / "Plan this sprint". The More menu entry uses the same words.
2. Range line "Sun 13 Jan – Sat 26 Jan" / "Today – Sat 26 Jan". In next-sprint mode it uses the next sprint's length, which may be a new length (SP AC-7).
3. Total line "Next sprint: 6h" / "This sprint: 6h". It updates live, with no limit or warning (PL AC-25). In next-sprint mode it counts only tasks already in the next sprint (added, accepted or carried); undecided unfinished tasks of the active sprint are not counted, so the total can grow when the next sprint begins (PL AC-39). In this-sprint mode it counts the tasks in the active sprint.
4. Section "Due in the next sprint" / "Due in this sprint": the suggestions, ordered by date, Firm first on the same date (PL AC-22, AC-36). Each row shows the shared task row plus two buttons, "Add" and "Skip" (labels "Add, Call bank", "Skip, Call bank"). There is no "Add all" (PL AC-24).
5. Button "Add other tasks" pushes S-04 inside the same sheet, with the destination fixed to the sprint being planned: the next sprint, or the active sprint in this-sprint mode (PL AC-9, AC-37).
6. There is no way to create a new task here (PL AC-30).

**Data rule (suggestion filter, PL 3.2).** A task is listed only when all of these hold:
- it is not done (PL AC-4);
- it has a Firm or Soft deadline (Someday is never listed, PL AC-3);
- its deadline date falls inside the planned sprint, the last day included (PL AC-1, AC-2, AC-31):
  - next-sprint mode: the next sprint, so deadlines inside the current sprint are not listed (PL AC-34);
  - this-sprint mode: the active sprint from today to its last day (PL AC-36);
- it is not in any sprint, including carried and accepted tasks (PL AC-10);
- it is not in Expired (PL AC-26);
- it was not skipped for this sprint (PL AC-7, AC-20).

Behaviour:
- "Add" puts the task in the planned sprint and shows the undo toast "Added to next sprint" / "Added to this sprint" with "Undo". Undo puts it back among the suggestions (PL AC-23, AC-42). With VoiceOver or Switch Control running, closing planning does not end that toast (PL AC-44; O-1 timing).
- "Skip" removes the row; the task is not suggested again for that sprint (PL AC-7, AC-20).
- Leaving with suggestions untouched counts as skipping them; nothing is added (PL AC-8).

States:
- **Suggestions.**
- **Nothing due (on request or from the flow):** "Nothing is due in the next sprint." / "Nothing else is due in this sprint." with "Add other tasks" (PL AC-14).
- **No tasks at all:** "No tasks yet. Create tasks with + in My Sprint or My Buckets." The only control is "Close" (PL 3.6, PL AC-30).
- **All handled:** "All suggestions handled." with "Done", which closes the sheet, and no summary. The card, if it exists, stays compact (PL AC-41).
- **Live updates:** deleted tasks and tasks whose deadline moved out disappear (PL AC-18). At local midnight the suggestions and the mode are re-evaluated (PL AC-43); if the mode for the day changes (day 2 to day 3), the sheet closes.
- **Save error:** O-5 action variant; earlier choices are kept (PL AC-21).

### S-04 Add tasks picker (the only multi-select in V1)
- Presented as a sheet from My Sprint, and pushed inside the Wrap-up sheet from planning (no sheet on a sheet).
- Title "Add tasks". There is no search field in V1 (D-14 B).
- The list holds every open task that is not done, not in any sprint and not in Expired, grouped by bucket in creation order and ordered as in buckets (SP AC-12, AC-16, AC-17, AC-37; PL AC-10).
- Selection uses system checkmarks. Each row is the shared task row (title never truncated); VoiceOver reads "Call bank, selected".
- Destination:
  - From My Sprint: a segmented control at the top, "This sprint" / "Next sprint", starting on "This sprint" (D-7 A; SP AC-43). The choice stays visible while the user selects.
  - From planning: no control; the destination is fixed to the sprint being planned, and a caption says so: "Adds to the next sprint" / "Adds to this sprint" (PL AC-9, AC-37).
- Confirm button: "Add 3 tasks", disabled when nothing is selected. Cancel.
- Tap count: "Add tasks", select, "Add 1 task" = 3 taps for This sprint, 4 for Next sprint. Pulling existing tasks is not one of the rule 3 actions, which now names "create a task" (D-13 A).
- No hint is added for a task whose deadline falls before the next sprint starts; its row already shows the date (D-18 A, PL 3.8).
- States:
  - **Populated.**
  - **No tasks at all:** "No open tasks yet. Create one with + in My Sprint or My Buckets." with "Close".
  - **Every open task is in a sprint:** "Nothing to add. Every open task is already in a sprint."
  - **Only Expired tasks remain:** "Nothing to add. Tasks in Expired need a new deadline first."
  - **Some in a sprint, the rest in Expired:** "Nothing to add. Your open tasks are already in a sprint or in Expired."
  - **Save error:** O-5 action variant, selection kept.

### S-05 Task editor (sheet; new and edit)
The same sheet is used to create a task and, opened from a task row, to view and edit it (D-3 A).

Top to bottom:
1. Toolbar: "Cancel" and "Save" (system confirm style). Title "New task" or "Edit task".
2. Title field, focused when a new-task sheet opens (DESIGN rule 2). Placeholder "What needs doing?" It is a multi-line field (`TextField(axis: .vertical)`), so a 120-character title wraps and is never truncated. The return key uses the standard "Done" label (`SubmitLabel.done`) and saves.
3. Chip row, already defaulted. The chips are system `Menu` or `Button` controls in bordered glass style, at least 44pt tall, and wrap to multiple lines at large text sizes. Each has a symbol and a VoiceOver label naming the field ("Effort, 1 hour", "Deadline, Someday", "Bucket, Inbox"):
   - **Effort:** "1h"; menu 1h … 9h, "10h+" (BT AC-8).
   - **Deadline:** "Someday" with a `calendar` symbol. Tapping it expands an inline section below the chips (no popover, no second sheet):
     - a type control "Firm", "Soft" or "Someday";
     - for Firm or Soft, the row "Pick a date" and below it a system calendar (`UICalendarView` with single-date selection) that opens on the current month with **no day selected** (D-15 A) and makes days before today unavailable (BT AC-24, EX AC-35). The app never preselects a day. In edit mode, a task's existing date is shown selected.
     - Firm and Soft require a date (BT AC-9); Someday hides and clears the date (BT AC-10, AC-11).
     - Until a day is picked, the chip reads "Firm · Pick a date". After, "Firm · Thu 10 Jan".
   - **Bucket:** the bucket the user is in when started from Bucket detail (BT AC-12); otherwise the last used bucket, which is "Inbox" until another bucket has been used (BT AC-6; SP 3.6, SP AC-19). If the last used bucket has been deleted, the default is the first remaining bucket in creation order (BT AC-41, SP AC-56). The menu lists the existing buckets only; buckets are created in My Buckets (BT 3.1).
4. Caption, new task only, depending on where the editor was opened:
   - From My Sprint: "Adds to this sprint" (SP 3.6).
   - From My Buckets or Bucket detail: "Saved to the bucket. Add it to a sprint whenever you like."
5. Edit mode only: visible action buttons below the fields, depending on where the task is:
   - in no sprint: "Mark done", "Add to sprint" (opens O-3 after the sheet closes; see note), "Delete";
   - in This sprint, not done: "Mark done", "Send back to bucket", "Delete";
   - in the Next sprint section: "Send back to bucket", "Delete" (no "Mark done", BT AC-42, SP AC-52);
   - done, in the Done section: "Mark not done", "Delete".
   - Note: "Add to sprint" in the sheet shows the two choices "Add to this sprint" and "Add to next sprint" as an inline menu (system `Menu`), not a dialog over the sheet, so no sheet or dialog stacks (BT AC-38).
   - Each action closes the sheet after it applies. Unsaved field edits are saved first; if that save fails, O-5 shows and nothing else happens.

Save takes 1 tap ("Save" or the return key) after typing, which is within DESIGN rule 2.

Cancelling with text typed (D-17 A): "Cancel" or a swipe down shows O-7. Swipe-to-dismiss is blocked while there is unsaved text (`interactiveDismissDisabled`), and the attempt shows O-7. With nothing typed, Cancel closes at once.

States:
- **Default.**
- **Title empty on save:** inline "Add a title to save." Save does nothing else (BT AC-7, SP AC-20).
- **Title over 120:** "Titles can be up to 120 characters." (BT AC-23).
- **Firm or Soft with no date:** the deadline section opens on the calendar, with the note "Pick a date for a Firm or Soft deadline." (BT AC-9).
- **Chosen date now in the past** (the day changed while the sheet was open): on save, "Pick today or a later date." (BT AC-24). The text is kept.
- **No bucket exists:** the bucket chip is replaced by an inline field "New bucket name", prefilled with "Inbox" and editable, so the title is still the only thing the user must type (DESIGN anti-goal "no required fields beyond the title"). Saving creates the bucket, then the task (BT AC-30, SP 3.6). The bucket name rules and messages of S-09 apply.
- **The task being edited expired while the sheet was open** (edit mode only; at local midnight, or on return to the app with the sheet open): the sheet switches in place to S-12, Expired task details. The typed title and the chosen effort are kept, unsaved; nothing typed is lost (OP-3; BT AC-48, SP AC-62, EX AC-48). The full behaviour is in S-12 "Switched in place". A new-task sheet is never affected, because its task does not exist yet.
- **Save error:** O-5 text variant (BT AC-20, SP AC-29).
- **After save:** the O-2 offer when it applies.

### S-06 Sprint settings (sheet from My Sprint More menu)
- A Form with the section "Sprint length" and the options 1 to 4 weeks as a checkmark list, with the current setting checked.
- Selecting an option is the confirmation and saves at once, as in iOS Settings (SP AC-8). The footer then tells the user when it applies.
- Footer before any change: "Sprints are 2 weeks. This sprint's last day is Sat 12 Jan."
- After a change (SP AC-6, AC-8): "From the next sprint, starting Sun 13 Jan, sprints are 3 weeks. This sprint keeps its last day, Sat 12 Jan." The latest change wins (SP AC-9). VoiceOver announces the footer after the change.
- There are no other settings in V1. Toolbar "Done" closes the sheet.
- States: unchanged; changed (pending for the next sprint); save error (O-5 action variant; the previous setting stays checked).

### S-07 My Buckets
A list of buckets; the user drills into a bucket to see its tasks (D-2 A).

Top to bottom:
1. Title "My Buckets". Toolbar as in 1.4.
2. The **Expired** row, only when it holds tasks, always first. It shows a standard count badge (`.badge(n)`, not red) (EX AC-16, AC-24, AC-38). It has no swipe or rename/delete actions (EX AC-21).
3. User buckets in creation order (BT AC-1). Each row shows the name and the number of its open tasks ("Work · 5 tasks"). **Row count:** tasks shown in the bucket, that is not done and not in Expired, including those in a sprint. Trailing swipe "Delete" (opens O-4; full swipe off), leading swipe "Rename". The context menu has the same items.

States:
- **First launch:** the Inbox row ("Inbox · No tasks"), followed by the invitation "Inbox is ready for your first task." with the button "New task" (BT AC-17, BT 3.3).
- **Populated.**
- **No buckets:** "No buckets" with "Buckets keep your tasks organised. Every task lives in one." and the button "New bucket" (BT 3.3).
- **After deleting a bucket:** the undo toast "Deleted “Work” and 5 tasks" with "Undo".
- **Day change while open:** at local midnight the Expired row, its count and the bucket counts update in place (EX AC-44).

### S-08 Bucket detail
Top to bottom:
1. Title is the bucket name.
2. Tasks ordered by deadline, then by creation (BT AC-25). Each shows the sprint badge if it is in a sprint (BT AC-29, AC-37).
3. Expired tasks of this bucket are not shown here (EX AC-31).

Row actions:
- Done button (BT AC-28). For a task in no sprint, the undo toast "Marked done" with "Undo" (BT AC-35). Rows with the "Next sprint" badge have no done button and no "Mark done" action (BT AC-42).
- Leading swipe "Add to sprint", only for tasks in no sprint, which opens O-3 (BT AC-38).
- Trailing swipe "Delete", no confirmation, with the undo toast (BT AC-15). Full swipe is off.
- Row tap opens the Task editor sheet in edit mode (D-3 A).
- The context menu has the same items plus "Edit". All actions are also VoiceOver custom actions.

States:
- **Empty:** "Nothing in Work yet" with "New task" (BT AC-18).
- **Populated.**
- **Bucket deleted from here:** return to S-07; the toast stays visible because it is hosted above all screens (O-1).

### S-09 Bucket name (sheet, new / rename)
- A small sheet at the medium detent (D-10 B). Toolbar "Cancel" and "Save". Title "New bucket" or "Rename bucket".
- A Form with one text field, focused when the sheet opens; the return key saves. In rename mode it is prefilled with the current name.
- Leading and trailing spaces are trimmed.
- Inline errors in the section footer, shown on save and announced by VoiceOver; the text stays in the field:
  - "Add a name." (BT AC-2)
  - "You already have a bucket called “Work”." (BT AC-21)
  - "“Expired” is used by the app. Pick another name." (BT AC-22)
  - "Names can be up to 40 characters." (BT AC-23)
- Save error: O-5 text variant, the text kept (BT AC-20).

### S-10 Expired
Top to bottom:
1. Title "Expired".
2. A one-line caption: "Tasks whose deadline has passed."
3. Rows ordered most overdue first, with no limit (EX AC-29). Each row shows:
   - the title;
   - the plain-text label "Due yesterday" or "Due 3 days ago" (EX AC-5, AC-22, AC-36). It always counts whole days, however long ago ("Due 45 days ago"), as EX 3.4 says;
   - the meta line "2h · Firm · Mon 7 Jan · from Work" (EX AC-6).
   - There is no colour change, no red and no banner.

Row actions:
- Done button: the undo toast "Marked done" with "Undo" (EX AC-28, AC-41).
- Leading swipe "Extend", which opens S-11.
- Trailing swipe "Delete", no confirmation, with the undo toast (EX AC-11, AC-12). Full swipe is off. The swipe button uses a neutral system tint (for example `.tint(.gray)`), not the red destructive colour (DESIGN rule 5).
- Row tap opens S-12.
- The context menu has "Extend…", "Edit", "Mark done" and "Delete". Delete here has no destructive role, so it is not red; its VoiceOver label is "Delete, Call bank".
- All actions are also VoiceOver custom actions, and all are visible buttons in S-12.
- There is no "Add to sprint" and no bucket change (EX AC-30, AC-40).

States:
- **Populated.**
- **Last task handled:** pop to S-07. The Expired row disappears, and undo brings both back; the toast stays visible across the pop because it is hosted above all screens (EX AC-34, 3.9). With VoiceOver or Switch Control running, the pop does not end the toast, because changing screens is not a data change (EX AC-47; O-1 timing).
- **Day change while open:** at local midnight newly expired tasks appear and labels advance by a day (EX AC-44).
- **Save error:** O-5 action variant, task unchanged (EX AC-20).

### S-11 Extend (sheet; medium and large detents)
- Opens at the medium detent with the type control and quick options visible. It scrolls, expands to large when "Choose a date" is tapped, and opens at large at accessibility text sizes. Inside S-12 the same content is pushed onto S-12's NavigationStack instead.

Top to bottom:
1. Title "Extend deadline".
2. The deadline type segmented control "Firm", "Soft" or "Someday", starting at the current type (EX AC-27).
3. Quick options, which apply at once:
   - "+1 day" with the date beneath ("Thu 10 Jan");
   - "+1 week" ("Wed 16 Jan").
   - Both count from today (EX AC-37; example today is Wed 9 Jan). Each is at least 44pt tall and labelled "Extend by 1 day, to Thu 10 Jan".
4. "Choose a date": the system calendar (`UICalendarView`, single-date selection) with **no day selected** and days before today unavailable (D-15 A), and "Save", which stays disabled until the user taps a day.
5. Footer: "New dates count from today. Pick today or a later date." (EX AC-10, AC-37). The app never preselects a date (EX AC-25).
6. With "Someday" selected, the date options are replaced by "Save as Someday" (EX AC-26).

- On success the sheet closes and the task leaves Expired and goes to its original bucket, not to a sprint (EX AC-9, EX 3.6).
- Then one transient bar is shown (D-19 B, D-4 A):
  - when the new date is inside the current sprint and the offer was not ignored for this task and date: O-2 in its Extend form, "Back in Work, due Thu 10 Jan, inside this sprint." with "Add to this sprint" (EX 3.6, EX AC-46);
  - otherwise: O-6, "Back in Work, due Wed 16 Jan." or, for Someday, "Back in Work, no deadline."
  - VoiceOver announces the same text.
- A past date cannot be picked; the footer states the rule (EX AC-10).
- If the day changes while the sheet is open, the quick option dates and the calendar limit are recomputed from the new today at local midnight.
- Save error: O-5 date variant; the chosen date is kept (EX AC-20).
- There is no undo toast for extending (EX 3.6).

### S-12 Expired task details (sheet)
- A sheet (D-3 A): the Task editor in its expired variant. "Extend…" pushes the Extend content (S-11) inside this sheet's NavigationStack instead of opening a second sheet.
- The title and effort can be edited; the deadline and bucket are shown read-only. Buttons: "Extend…", "Mark done", "Delete" (neutral tint, as in S-10).
- After saving an edit, the task stays in Expired (EX AC-39, AC-40).
- Validation is the same as in S-05. Cancelling with unsaved typed text shows O-7 (D-17 A).
- After "Mark done" or "Delete" the sheet closes and the undo toast shows over S-10 (or S-07 if it was the last task).

**Switched in place** (OP-3; BT AC-48, SP AC-62, EX AC-48, AC-49). When the task open in S-05 edit mode expires, at local midnight or on return to the app with the sheet open:
- The same sheet changes its content to S-12. It does not close, reopen or slide; no second sheet opens. With Reduce Motion the change is a cross-fade.
- Kept: the title text and the effort as the user left them, still unsaved. If the title field had focus, it keeps focus and the keyboard stays up, so typing continues.
- Not kept: unsaved deadline and bucket changes. Those rows now show the task's saved deadline and bucket, read-only, because an expired task's deadline changes only by extending (EX 3.6, EX AC-49) and its bucket does not change (EX AC-40). An open inline deadline calendar collapses.
- The edit-mode buttons ("Mark done", "Send back to bucket", "Add to sprint") are replaced by S-12's "Extend…", "Mark done" and "Delete" (neutral tint). "Extend…" is the only way to change the deadline: +1 day, +1 week or a date from today on (EX AC-49).
- "Save" saves the title and effort; the task stays in Expired (EX AC-39). "Cancel" with unsaved changes shows O-7 "Discard your changes?", as before.
- Nothing announces that the task expired: no message, banner, alert or spoken announcement (DESIGN rule 5). For VoiceOver the app posts a layout change, not an announcement; focus stays on the same element if it still exists (the title field or the effort chip), otherwise it moves to the sheet's first element. The read-only deadline row reads like the S-10 row ("Firm, Mon 7 Jan, Due yesterday").
- Closing the sheet returns to the screen it was opened from (S-02, S-07 or S-08). The task is no longer listed there; it is in S-10. After "Mark done" or "Delete", the undo toast shows over that screen.
- If an O-5 alert or O-7 dialog is showing at that moment, it stays; after it is dismissed the sheet shows S-12. If an O-5 "Try Again" then succeeds, only the title and effort are saved.

### Overlays
- **O-1 Undo toast** (D-16 A, DESIGN rule 4 exception):
  - Built only from system glass material, system type and a system `Button` "Undo".
  - Copy: "Deleted “Call bank”", "Deleted “Work” and 5 tasks", "Added to next sprint", "Added to this sprint", "Marked done", each with "Undo".
  - The text wraps onto as many lines as needed at every text size; a task or bucket title is never truncated (DESIGN rule 6). The capsule becomes a rounded rectangle when it wraps.
  - **Placement:** hosted in an app-level overlay above every screen and sheet. It sits just above the bottom-most bar of whatever is frontmost: the tab bar, or a sheet's bottom toolbar (for example "Next: plan next sprint" in S-03a), or the bottom safe area when a sheet has no bottom toolbar. It never covers that bar. It stays in place when the user switches tabs, pushes or pops a screen, or opens or closes a sheet, so an undo raised before the Wrap-up sheet opened stays reachable while it is open (SC AC-42, AC-45).
  - **Several at once (D-12 A):** each action gets its own toast with its own "Undo" and its own window. With no assistive technology running, a later action never ends an earlier window (BT AC-32). While VoiceOver or Switch Control is running, the next action that changes data ends every live toast (see Timing); the action's own new toast, if it has one, then shows alone. The newest toast sits nearest the bottom bar and older ones move up. At most three toasts are visible; older live ones collapse into one line "2 more" above them, which expands on tap (VoiceOver label "2 more undo actions, button").
  - **Timing** (BT 3.2 "Undo toasts", P-3, OP-2):
    - normally 6 seconds per toast (BT AC-32; SP AC-53);
    - while VoiceOver or Switch Control is running, a toast stays until the user's next action that changes data (BT AC-43, AC-47; SP AC-53, AC-61; PL AC-42, AC-44; SC AC-45, AC-48; EX AC-43, AC-47).
      - Actions that change data, and so end the toast: creating, editing and saving, deleting, marking done or not done, adding to a sprint, sending back to a bucket, carrying, skipping a suggestion, extending, renaming or deleting a bucket, changing the sprint length, and tapping another toast's "Undo" (BT 3.2).
      - Actions that do not end it: moving VoiceOver or Switch Control focus, scrolling, switching tabs, pushing or popping a screen, opening or closing a sheet (including the Wrap-up flow and planning), opening a menu or dialog and cancelling it, and typing in a field before saving. So Undo stays reachable after the last Expired task pops S-10 (EX AC-34), after leaving the check or planning (SC AC-48, PL AC-44), and across a tab switch (SP AC-61).
    - This applies to every toast above, including "Marked done" and "Added to next sprint" / "Added to this sprint".
  - **Accessibility:** VoiceOver announces the toast text and "Undo available" as a high-priority announcement, and the Undo button is reachable by swiping. The Undo button is at least 44pt tall.
  - **Day change:** if the day changes before Undo is tapped, Undo restores the task to where it belongs today; a task whose deadline has passed is restored into Expired (EX 3.2).
- **O-2 "Add to this sprint?" offer** (D-4 A): a glass bar shown after saving.
  - Copy after the Task editor: "Due Thu 10 Jan, inside this sprint." with the button "Add to this sprint". After Extend: "Back in Work, due Thu 10 Jan, inside this sprint." with the same button (S-11).
  - Shown only when a Firm or Soft deadline was newly set or changed by the save, falls from today to the sprint's last day, and the task is in no sprint (BT AC-39, AC-40; SP AC-50; EX AC-46).
  - Ignoring it changes nothing. Once ignored, it is not shown again for the same task and deadline, even if the task is saved again (BT AC-44); it can appear again after the deadline is changed to another date inside the sprint (BT AC-45).
  - It disappears after 6 seconds or on the user's next action that changes data; while VoiceOver or Switch Control is running it stays until that action, as O-1 does. "Next action" has the same meaning as in O-1 timing: moving focus or changing screens does not end it. "Add to this sprint" is announced as a button and is at least 44pt tall.
  - It is shown above any live undo toasts and never replaces one. It is a sprint-specific element, so DESIGN rule 4 allows it.
- **O-3 Pull-in choice:** a confirmation dialog titled "Add to sprint" with "Add to this sprint", "Add to next sprint" and the system "Cancel" (BT AC-38, SP AC-43). Cancel is not a third choice; exactly two choices are offered.
- **O-4 Delete bucket confirmation:** a confirmation dialog titled "Delete “Work”?".
  - Message, listing exactly what will be deleted, so it matches the row count: "This deletes 5 tasks: 3 in this bucket and 2 in Expired, including any in your sprint." When a part is zero it is left out ("This deletes its 3 tasks, including any in your sprint."). When the bucket has done tasks in the sprint's Done section, a second sentence is added: "Its done tasks leave your sprint's Done section." (BT 3.1, BT AC-34). Done tasks are not part of the number.
  - Buttons: "Delete Bucket and 5 Tasks" (destructive) and "Cancel".
  - With no open or expired tasks the message is "It has no open tasks." and the button is "Delete Bucket" (BT AC-4, AC-5, EX AC-32).
- **O-5 Save error alert:** title "Couldn't save", buttons "Try Again" and "OK". Message depends on what failed:
  - Typed text (task editor, bucket name, expired task edit): "Your changes are still here. Try again."
  - An action with no typed text (done, delete, send back, carry, add, skip, extend quick option, length change): "Nothing was changed. Try again." (EX 3.11).
  - A chosen date (Extend "Choose a date"): "Your date is still selected. Try again." (EX AC-20).
- **O-6 Extend confirmation** (D-19 B): a short glass bar with no button, built like O-1 from system glass, type and layout only. Copy "Back in Work, due Wed 16 Jan." or "Back in Work, no deadline." Same placement and timing as O-2. VoiceOver announces it. DESIGN rule 4 allows it by name: its second exception is the short confirmation bar shown after extending an expired task (OP-1).
- **O-7 Discard typed text** (D-17 A): a confirmation dialog.
  - New task with a title typed: title "Discard this task?", buttons "Discard" (destructive) and "Keep Editing".
  - Edit mode or S-12 with unsaved changes: title "Discard your changes?", buttons "Discard Changes" (destructive) and "Keep Editing".
  - "Keep Editing" returns to the sheet with everything kept.

### Global states
- **Offline:** no difference anywhere; there is no offline indicator because nothing needs a network.
- **Permissions:** none are ever requested.
- **Persistence:** the state after relaunch is identical.
- **Date evaluation** (P-7; SP 3.3, EX 3.2, SC 3.9, PL 3.2):
  - Dates are evaluated at every launch, on every return from the background (SP AC-54, EX AC-7, EX AC-45), and at local midnight while the app stays open (SP AC-55, EX AC-44, PL AC-43, SC AC-46).
  - On each evaluation every visible screen updates in place: the header, the lists, the Expired labels, row and count, and the card.
  - Open screens at evaluation:
    - S-01: the row dates recompute (2.1 step 8).
    - S-03: closes if the sprint it is about has ended (S-03); otherwise its lists update. S-03b also closes if its mode for the day has changed (this-sprint mode after day 2).
    - S-05 and S-12: the calendar limit becomes the new today; a chosen date now in the past is caught on save (S-05 states).
    - S-05 in edit mode, when the task being edited has just expired: the sheet switches in place to S-12 and keeps the typed title and effort (OP-3; BT AC-48, SP AC-62, EX AC-48, AC-49; S-12 "Switched in place"). The screen behind it updates as usual: the task leaves S-02 or S-08 and appears in S-10.
    - S-11: quick option dates and the calendar limit are recomputed.
    - O-1: see "Day change" in O-1. A date evaluation is not a user action, so it does not end a toast held by VoiceOver or Switch Control.

### App-wide accessibility (DESIGN rule 6)
Feature UX docs inherit these rules.
- **Dynamic Type:** every screen scrolls at accessibility sizes. Task titles are never truncated in rows, the check, the picker, suggestions, toasts, bars or the editor field. Chips, card buttons, check choices, onboarding rows and section headers wrap; button groups stack vertically at accessibility sizes.
- **VoiceOver:** every control has a label; icon-only toolbar buttons use the labels in 1.4. Repeated per-row buttons include the task title ("Carry to next sprint, Call bank"; "Add, Call bank"). Swipe and context-menu actions are also exposed as custom actions. Rows that leave a list after an action are announced ("Call bank, marked done"). Undo toasts stay until an action that changes data; moving focus never ends them (O-1 timing). An edit sheet that switches to S-12 keeps focus where it was and is not announced (S-12).
- **Touch targets:** at least 44 × 44pt for the done button, the card and its "Not now" button, the compact card row, "Add" and "Skip" in planning, the three check choices, the chips, the onboarding and settings rows, the quick options in Extend, the toast "Undo", the "2 more" line, the O-2 button, and every toolbar button.
- **Reduce Motion:** toasts and bars fade in and out instead of sliding; rows leaving a list cross-fade; the card changes state without movement; an edit sheet switching to S-12 cross-fades; system sheet and tab transitions are left to the system.
- **Increase Contrast and Reduce Transparency:** the glass elements (toasts, O-2, O-6, chips, the onboarding button) use the system glass, which already adapts; with Reduce Transparency they fall back to an opaque system grouped background with a system separator outline. The tab bar is the system one. All text uses system label colours.
- **Colour:** nothing relies on colour alone (Firm and Soft are text, done is a symbol change, badges are text, selection is a checkmark).
- **Glass layering:** glass is used only for controls and transient bars, never for content rows. Toasts and bars sit above the tab bar, not over it, so glass is never layered on glass.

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
    T -- Cancel or swipe down --> CX{Title typed?}
    CX -- No --> GONE([Sheet closes, nothing saved])
    CX -- Yes --> DC[O-7 Discard this task]
    DC -- Keep Editing --> T
    DC -- Discard --> GONE
    T -- Save or Done key --> V{Valid?}
    V -- Empty title or over 120 --> VE[Inline message, text kept]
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
    OF -- Ignored or timed out --> DONE
```

The same flow applies to editing (S-05 in edit mode); O-2 then appears only if the save changed the deadline (BT AC-39, AC-44, AC-45). If the task being edited expires while the sheet is open, the sheet switches in place to S-12 (4.4).

### 4.2 Pull existing tasks in

```mermaid
flowchart TD
    A([My Sprint, Add tasks]) --> P[S-04 picker sheet<br/>segmented This sprint or Next sprint]
    B([Planning, Add other tasks]) --> P2[S-04 pushed in the flow<br/>destination fixed to the planned sprint]
    C([Bucket detail, Add to sprint]) --> CH[O-3 Add to this sprint or Add to next sprint]
    P --> SEL[Select one or more]
    P2 --> SEL
    SEL --> ADD[Add n tasks]
    ADD --> R{Destination}
    CH --> R
    R -- This sprint --> T[My Sprint, This sprint section<br/>bucket badge This sprint]
    R -- Next sprint --> N[My Sprint, Next sprint section<br/>bucket badge Next sprint]
```

Tap counts: picker 3 taps for This sprint, 4 for Next sprint; Bucket detail swipe + choice. Pulling is outside DESIGN rule 3, which names "create a task" (D-13 A). A task due before the next sprint starts can be added to Next sprint and moves to Expired when its deadline passes (PL 3.8); no extra hint is shown (D-18 A).

### 4.3 "Wrap up this sprint" card

Rules from the FSDs:
- The check day is min(ceil(0.9 × days), days − 1): day 6, 13, 19 or 26 (SC AC-38, PL AC-33).
- The card appears on the check day when the check or planning has something to show (SC AC-1, AC-15).
- If something to show arrives later in the check period and no card exists yet for the sprint (for example a task added to the sprint, or a deadline edited into the next sprint), the card appears then, in its full state (SP AC-58, PL AC-40, SC AC-43). This includes a day change at midnight or on return to the app (SC AC-46).
- Copy reflects what there is to show at the moment: "Wrap up this sprint" when something is unfinished, "Plan next sprint" when only planning has suggestions (PL AC-32, SC AC-39).
- A dismissal is remembered, and the card stays reachable at the top until the sprint ends (SP AC-51, PL AC-35, SC AC-41).
- When everything has been decided and every suggestion handled, the card stays in its compact state until the sprint ends, and opening it shows "Nothing left to decide." (SP AC-59, PL AC-41, SC AC-44).
- Once a card exists, nothing new raises a new prompt; the card's copy updates (SC AC-33).
- There is no card for this-sprint planning on days 1 and 2 (SP AC-60, PL AC-38).
- Carry exists only in the check, from the check day on (SC AC-2). Before the check day a task can reach the next sprint only by "Send back to bucket" and "Add to next sprint" (SP AC-44). DESIGN rule 3's 2-tap carry is therefore measured from the check day.

Card content (full state):
- Two sibling buttons, each a separate VoiceOver element and at least 44pt tall:
  - The main area (title and detail) opens the flow. Title "Wrap up this sprint". Detail: "3 tasks to decide · 2 tasks due in the next sprint" (each part shown only when non-zero). VoiceOver: "Wrap up this sprint, 3 tasks to decide, 2 tasks due in the next sprint, button".
  - A trailing "Not now" button sets the compact state.
- Plan variant: title "Plan next sprint", detail "2 tasks are due in the next sprint."

Compact state (D-5 A): a single row at the top of the My Sprint list with a chevron. Its title follows the same copy rule as the full card ("Wrap up this sprint" or "Plan next sprint"); when nothing is left to show it reads "Wrap up this sprint" with the detail "Nothing left to decide". It never returns to the full state for that sprint. Tapping it follows the S-03 start rule.

Card lifecycle:

```mermaid
stateDiagram-v2
    [*] --> Hidden: before check day
    Hidden --> Hidden: check day or later, nothing to show
    Hidden --> FullWrap: check day or later, something unfinished
    Hidden --> FullPlan: check day or later, all done, suggestions exist
    FullWrap --> FullPlan: last unfinished task done elsewhere, suggestions exist
    FullPlan --> FullWrap: unfinished task added to the sprint
    FullWrap --> Compact: Not now, flow closed, or nothing left to show
    FullPlan --> Compact: Not now, flow closed, or nothing left to show
    Compact --> Compact: reopened and closed, or something new arrives
    Hidden --> [*]: sprint ends, no card
    FullWrap --> [*]: sprint ends
    FullPlan --> [*]: sprint ends
    Compact --> [*]: sprint ends, undecided tasks carried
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
    SG -- No --> CPL[S-03a Nothing left to decide]
    CK --> CH{Per task, user choice}
    CH -- Done --> D1[Task to Done section]
    CH -- Carry to next sprint --> D2[Task to Next sprint, Carried n]
    CH -- Send back to bucket --> D3[Task out of sprint, count reset]
    D1 --> L{All decided?}
    D2 --> L
    D3 --> L
    L -- No --> CH
    L -- Yes --> CPL
    CK -- Next, plan next sprint --> PL
    CPL -- Plan next sprint --> PL
    PL --> S{Per suggestion}
    S -- Add --> AD[To Next sprint, undo toast]
    S -- Skip --> IG[Not suggested again this sprint]
    PL -- Add other tasks --> PK[S-04 pushed, fixed to Next sprint]
    PK --> PL
    AD --> AL{All handled?}
    IG --> AL
    AL -- No --> S
    AL -- Yes --> PDONE[All suggestions handled]
    PDONE -- Done --> CLOSE
    CK -- Close --> CLOSE([Sheet closes, card compact, choices kept])
    PL -- Close --> CLOSE
    CPL -- Close --> CLOSE
    CLOSE --> SE{Sprint ended?}
    SE -- No --> MS
    SE -- Yes --> CARRY[Undecided tasks carried, marked Carried<br/>card gone]
```

Tap counts against DESIGN rule 3:
- Create a task: "+" (1) + "Save" (2).
- Done: the row's done button (1).
- Carry: card, full or compact (1) + "Carry to next sprint" (2), from the check day on.
- Send back: swipe + "Send back to bucket" (1 tap after the swipe), or row tap + "Send back to bucket" in the edit sheet (2).

### 4.4 Expired task

```mermaid
flowchart TD
    A([Deadline day ends, task not done]) --> B[At midnight, launch or return to the app<br/>task moves to Expired, leaves any sprint]
    B --> C[My Buckets, Expired row first, count badge]
    C --> D[S-10 Expired, Due 3 days ago in plain text]
    D --> E{User action, all optional}
    E -- Nothing --> D
    E -- Extend --> X[S-11 Extend sheet]
    X --> XT{Type and date}
    XT -- Plus 1 day or plus 1 week from today --> OK[Task returns to original bucket<br/>not to a sprint]
    XT -- Choose a date, today or later --> OK
    XT -- Someday --> OK2[Returns to bucket, no deadline]
    XT -- Save fails --> XE[O-5 alert, date kept]
    XE --> X
    OK --> OF{New date inside current sprint<br/>and offer not ignored for it}
    OF -- Yes --> O2[O-2 bar, Back in Work, inside this sprint<br/>button Add to this sprint]
    OF -- No --> O6[O-6 bar, Back in Work, due date]
    OK2 --> O6N[O-6 bar, Back in Work, no deadline]
    O2 --> Z{Last expired task?}
    O6 --> Z
    O6N --> Z
    E -- Edit title or effort --> ED[S-12, stays in Expired]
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
Rollover produces no new screen. At local midnight with the app open, or at the first launch or return to the app on or after the new sprint's first day (SP AC-54, AC-55):
1. Expired tasks leave all sprints. If one of them is open in an edit sheet, that sheet switches in place to S-12 and keeps the typed text (SP AC-62).
2. Undecided unfinished tasks are carried, once, and marked "Carried".
3. The Done section clears.
4. Next sprint tasks become This sprint. When several sprints passed unseen, tasks that were in a passed sprint's Next sprint section also move into the current sprint, without a "Carried" mark (SP AC-57, SC AC-35).
5. The header restarts at "Day 1 of …".
6. From sprint 2 on, the More menu entry reads "Plan this sprint" through day 2 (PL AC-27, SP AC-60). No card is shown for it.
7. An open Wrap-up sheet for the ended sprint closes (S-03).

---

## 5. AC coverage table

Every AC of the five FSDs, as updated for P-1 to P-11 and OP-1 to OP-3, is mapped to the screen or state that covers it. "Global" means an app-wide behaviour with no dedicated UI: such ACs are not violated by the flow, and are verified by tests rather than by a screen.

### 5.1 Buckets and Tasks (BT)
| AC | Covered by |
|---|---|
| BT AC-1 | S-09 new bucket → S-07 appended in creation order |
| BT AC-2 | S-09 "Add a name." |
| BT AC-3 | S-09 rename; name updates in S-07, S-08, task meta lines |
| BT AC-4 | O-4 confirm (count of open and expired tasks) → S-07, O-1 toast; removed from S-02 and S-10 |
| BT AC-5 | O-4 "Cancel" |
| BT AC-6 | S-05 defaults: 1h, Someday, current or last used bucket (Inbox at first) |
| BT AC-7 | S-05 "Add a title to save." |
| BT AC-8 | S-05 effort chip menu 1h–9h, 10h+ |
| BT AC-9 | S-05 inline deadline section: Firm or Soft requires a date; calendar opens with no day selected |
| BT AC-10 | S-05 deadline: Someday hides the date |
| BT AC-11 | S-05 edit: change to Someday clears the date |
| BT AC-12 | S-08 "+" preselects the bucket; bucket chip editable |
| BT AC-13 | S-05 bucket chip in edit mode; S-08 lists update |
| BT AC-14 | S-05 edit mode; Global persistence |
| BT AC-15 | S-08 / S-02 swipe or context "Delete", no confirmation, O-1 |
| BT AC-16 | Global offline |
| BT AC-17 | S-07 first launch: Inbox row with the invitation "Inbox is ready for your first task." and "New task" |
| BT AC-18 | S-08 empty state "Nothing in … yet" + "New task" |
| BT AC-19 | Global persistence |
| BT AC-20 | O-5 text variant, text kept in S-05 / S-09 |
| BT AC-21 | S-09 duplicate name message |
| BT AC-22 | S-09 reserved name message |
| BT AC-23 | S-09 40-character message; S-05 120-character message |
| BT AC-24 | S-05 calendar limited to today or later; past-date-on-save message |
| BT AC-25 | S-08 ordering |
| BT AC-26 | Shared task row "Firm" text in S-02, S-03a, S-03b, S-04, S-08, S-10 |
| BT AC-27 | O-1 "Undo"; stacked toasts, each with its own Undo |
| BT AC-28 | S-08 done button; row leaves (Next sprint rows: BT AC-42) |
| BT AC-29 | S-08 row sprint badge |
| BT AC-30 | S-05 no-bucket state with inline bucket name field (prefilled "Inbox") |
| BT AC-31 | 2.1 step 1 (Inbox created once); S-07 no-buckets state persists |
| BT AC-32 | O-1 timing: 6 s per toast with no assistive technology; a later toast never ends an earlier window |
| BT AC-33 | O-1 after bucket delete, restores sprint membership in S-02 (window per BT AC-32 / AC-43) |
| BT AC-34 | O-4 Done-section sentence + S-02 Done section updates; O-1 restores |
| BT AC-35 | S-08 done on task in no sprint → O-1 "Marked done" |
| BT AC-36 | Global: no done list; S-02 Done holds sprint tasks only |
| BT AC-37 | S-08 badges "This sprint" / "Next sprint" |
| BT AC-38 | O-3 pull-in choice from S-08; S-05 edit-mode "Add to sprint" menu |
| BT AC-39 | O-2 after save (Task editor) |
| BT AC-40 | O-2 suppression rules (no deadline, after sprint, already in sprint) |
| BT AC-41 | S-05 bucket default: first remaining bucket in creation order (from S-02 and S-07) |
| BT AC-42 | S-08 Next sprint badge rows have no done button or "Mark done"; S-05 edit mode for a Next sprint task has no "Mark done"; S-02 Next sprint section |
| BT AC-43 | O-1 timing with VoiceOver or Switch Control: until the next action that changes data |
| BT AC-44 | O-2 not shown again for the same task and deadline |
| BT AC-45 | O-2 shown again after the deadline changes to another date inside the sprint |
| BT AC-46 | S-02 Done section: checkmark un-does; row tap opens S-05 edit mode, done state unchanged |
| BT AC-47 | O-1 timing with VoiceOver or Switch Control: moving focus or changing screens keeps the toast; a data change ends it |
| BT AC-48 | S-05 "expired while the sheet was open" state → S-12 "Switched in place", typed text kept; Global states |

### 5.2 Sprints (SP)
| AC | Covered by |
|---|---|
| SP AC-1 | S-01, 2 weeks checked, no Skip |
| SP AC-2 | S-01 "Start my first sprint" with default |
| SP AC-3 | S-01 other length row + "Start my first sprint" |
| SP AC-4 | S-01 resumed state; 2.1 step 7 |
| SP AC-5 | S-02 header position line |
| SP AC-6 | S-06 footer: this sprint keeps its last day |
| SP AC-7 | S-06; S-03b range line; S-02 header after rollover and after missed sprints |
| SP AC-8 | S-06: selecting an option confirms it; footer tells when it applies |
| SP AC-9 | S-06 latest selection wins |
| SP AC-10 | 4.5 rollover; S-02 new-sprint state |
| SP AC-11 | Global (one header, one This sprint section) |
| SP AC-12 | S-04 list across buckets, multi-select |
| SP AC-13 | Shared task row in S-02 |
| SP AC-14 | S-08 badge, attributes unchanged |
| SP AC-15 | S-02 empty state; Global (no auto-add) |
| SP AC-16 | S-04 excludes tasks already in a sprint; O-3 not offered for them |
| SP AC-17 | S-04 excludes done tasks |
| SP AC-18 | S-02 empty states (with / without "Add existing tasks", full-screen and inline) |
| SP AC-19 | S-05 from My Sprint, defaults (Inbox at first), lands in This sprint |
| SP AC-20 | S-05 title-required message |
| SP AC-21 | S-08 shows the task in the chosen bucket |
| SP AC-22 | S-05 bucket chip + "Adds to this sprint" caption |
| SP AC-23 | S-05 edit from S-02; row stays in This sprint |
| SP AC-24 | S-02 This sprint done button → Done section; leaves S-08 |
| SP AC-25 | S-02 swipe / context / edit sheet "Send back to bucket" (This and Next sprint sections) |
| SP AC-26 | Global offline |
| SP AC-27 | Global, no permission prompts |
| SP AC-28 | Global persistence |
| SP AC-29 | O-5 text variant from S-05 |
| SP AC-30 | "+" in S-02 and S-07 / S-08 |
| SP AC-31 | S-02 Done section: checkmark un-does; row tap opens details, stays done |
| SP AC-32 | S-02 new-sprint state, Done cleared |
| SP AC-33 | S-02 Next sprint section |
| SP AC-34 | S-04 / O-3: no message for later deadlines |
| SP AC-35 | Delete via S-02 / S-08, O-4; row leaves S-02 |
| SP AC-36 | S-02 row leaves silently; appears in S-10 |
| SP AC-37 | S-04 excludes Expired (own empty copy); S-10 has no "Add to sprint" |
| SP AC-38 | S-02 effort line |
| SP AC-39 | S-02 section order and sorting |
| SP AC-40 | Shared task row "Carried once" / "Carried 2 times" |
| SP AC-41 | S-02 opened-after-missed-sprints state (no extra screen) |
| SP AC-42 | Global date evaluation |
| SP AC-43 | O-3; S-04 segmented destination "This sprint" / "Next sprint" |
| SP AC-44 | S-02 This sprint rows have no move-to-next action |
| SP AC-45 | S-02 last-day header |
| SP AC-46 | 2.1 step 6, S-01 → S-02 |
| SP AC-47 | O-4 + O-1 with S-02 Done section (window per O-1 timing) |
| SP AC-48 | O-1 "Marked done" for tasks in no sprint (S-08, S-10) |
| SP AC-49 | S-02 send back resets "Carried" |
| SP AC-50 | O-2 after save; not repeated for the same task and deadline |
| SP AC-51 | S-02 wrap-up card compact row at the top |
| SP AC-52 | S-02 Next sprint rows have no done button; S-08 Next sprint badge rows; S-05 edit mode; done button after the sprint starts |
| SP AC-53 | O-1 timing (6 s, or until the next action that changes data with VoiceOver or Switch Control), all toasts |
| SP AC-54 | Global date evaluation on return from the background; 4.5 |
| SP AC-55 | Global date evaluation at local midnight; open screens update; 4.5 |
| SP AC-56 | S-05 bucket default from S-02 after the last used bucket is deleted |
| SP AC-57 | 4.5 step 4; S-02 opened-after-missed-sprints state (no "Carried" mark) |
| SP AC-58 | 4.3 card appears later in the check period; lifecycle Hidden → Full |
| SP AC-59 | 4.3 compact card with "Nothing left to decide."; S-03 start rule 3 |
| SP AC-60 | 1.4 More menu "Plan this sprint" on days 1–2 of a sprint after the first, no card; "Plan next sprint" otherwise |
| SP AC-61 | O-1 timing with VoiceOver or Switch Control: tab switches and screen changes keep every toast, including "Marked done" and "Added to next sprint" |
| SP AC-62 | S-02 "A task expired while in the sprint" state; S-05 → S-12 "Switched in place" at local midnight, typed text kept; Global states; 4.5 step 1 |

### 5.3 Sprint Planning (PL)
| AC | Covered by |
|---|---|
| PL AC-1 | S-03b data rule: Firm or Soft, inside the next sprint, not in a sprint, not Expired |
| PL AC-2 | S-03b data rule: deadline inside the planned sprint only |
| PL AC-3 | S-03b data rule: Someday never listed |
| PL AC-4 | S-03b data rule: not done |
| PL AC-5 | Shared task row in S-03b with "Firm" |
| PL AC-6 | S-03b "Add" → S-02 Next sprint section |
| PL AC-7 | S-03b "Skip"; data rule: skipped not listed again |
| PL AC-8 | S-03b Close with untouched suggestions |
| PL AC-9 | S-04 pushed from S-03b, destination fixed to the planned sprint (next or active) |
| PL AC-10 | S-03b data rule: not in any sprint; S-04 excludes tasks in a sprint |
| PL AC-11 | S-03 Close; Global rollover |
| PL AC-12 | S-02 card compact state; no warning |
| PL AC-13 | S-02 normal; S-04 / O-3 |
| PL AC-14 | S-02 no card; S-03b "Nothing is due in the next sprint." |
| PL AC-15 | Global offline |
| PL AC-16 | Global, in-app only |
| PL AC-17 | Global persistence; S-02 Next sprint |
| PL AC-18 | S-03b live updates |
| PL AC-19 | S-02 Next sprint keeps the task after edit |
| PL AC-20 | S-03b skipped; S-04 / O-3 still add it |
| PL AC-21 | O-5 action variant in S-03b, choices kept |
| PL AC-22 | S-03b ordering |
| PL AC-23 | O-1 "Added to next sprint" / "Added to this sprint" + Undo, shown above the sheet |
| PL AC-24 | S-03b has no "Add all" |
| PL AC-25 | S-03b total line: tasks already in the next sprint, including carried, not undecided tasks |
| PL AC-26 | S-03b data rule: not in Expired |
| PL AC-27 | S-03b this-sprint mode on days 1–2 of a sprint after the first, from the More menu "Plan this sprint", no card; next-sprint mode after day 2 |
| PL AC-28 | 1.4 More menu "Plan" entry opens S-03b, same as from the card |
| PL AC-29 | 2.1 step 6: no planning offer, card or extra view after onboarding |
| PL AC-30 | S-03b has no create action; "No tasks yet" state has Close only |
| PL AC-31 | S-03b data rule: last day included |
| PL AC-32 | 4.3 card copy; S-03 start rule |
| PL AC-33 | 4.3 card lifecycle check-day rule |
| PL AC-34 | S-03b data rule, next-sprint mode: current-sprint deadlines not listed |
| PL AC-35 | 4.3 card compact state; gone at sprint end |
| PL AC-36 | S-03b this-sprint mode data rule (today to the active sprint's last day) and ordering |
| PL AC-37 | S-04 pushed from this-sprint mode, destination fixed to the active sprint |
| PL AC-38 | 1.4 More menu: no "Plan this sprint" in sprint 1 or from day 3; S-02 has no card for it |
| PL AC-39 | S-03b total line excludes undecided tasks; grows at rollover (4.5) |
| PL AC-40 | 4.3 card appears later in the check period, full state |
| PL AC-41 | 4.3 compact card with "Nothing left to decide."; S-03b "All handled" |
| PL AC-42 | O-1 timing after "Add" (6 s, or until the next action that changes data with VoiceOver or Switch Control) |
| PL AC-43 | Global date evaluation (return and midnight); S-03b live updates and mode change |
| PL AC-44 | S-03b "Add" behaviour + O-1 timing: closing planning does not end the toast with VoiceOver or Switch Control; a data change does |

### 5.4 Sprint Check (SC)
| AC | Covered by |
|---|---|
| SC AC-1 | S-02 full "Wrap up this sprint" card → S-03a |
| SC AC-2 | Card lifecycle Hidden before check day; More menu has no check entry; 4.3 carry note |
| SC AC-3 | S-03a list contents |
| SC AC-4 | Shared task row in S-03a |
| SC AC-5 | S-03a "Done" → S-02 Done section |
| SC AC-6 | S-03a "Carry to next sprint" → S-02 Next sprint |
| SC AC-7 | S-02 new-sprint state, "Carried" |
| SC AC-8 | S-08 badge "Next sprint" |
| SC AC-9 | S-03a "Send back to bucket" |
| SC AC-10 | Global (per-task actions only) |
| SC AC-11 | S-03a: undecided rows stay; Global |
| SC AC-12 | S-03a per-row choices |
| SC AC-13 | S-03 Close, no warning |
| SC AC-14 | S-02 compact card reopens S-03 by the start rule |
| SC AC-15 | 4.3 card lifecycle Hidden / FullPlan |
| SC AC-16 | S-03a live list |
| SC AC-17 | S-03a live list |
| SC AC-18 | S-03a live list |
| SC AC-19 | Global; S-03a has no edit |
| SC AC-20 | Global offline |
| SC AC-21 | S-02 card, in-app only |
| SC AC-22 | Global persistence |
| SC AC-23 | O-5 action variant in S-03a, choices kept |
| SC AC-24 | S-03a "Nothing left to decide." state |
| SC AC-25 | Card lifecycle uses the active sprint's length; S-06 footer |
| SC AC-26 | Global (no change until the user acts or sprint end) |
| SC AC-27 | 4.5 rollover carry |
| SC AC-28 | S-03a three equal borderless buttons, none preselected |
| SC AC-29 | Shared task row carried count |
| SC AC-30 | S-02 Next sprint row "Send back to bucket" |
| SC AC-31 | S-03a excludes expired tasks |
| SC AC-32 | S-03a ordering |
| SC AC-33 | S-03a live list; 4.3: no new prompt once a card exists |
| SC AC-34 | S-02 Done section: checkmark un-does; row tap opens details |
| SC AC-35 | S-02 opened-after-missed-sprints state; 4.5 step 4 |
| SC AC-36 | S-03a: no undo toast for choices |
| SC AC-37 | S-03a rows not tappable, no edit |
| SC AC-38 | 4.3 card lifecycle check-day rule |
| SC AC-39 | 4.3 card copy variants |
| SC AC-40 | S-02 send back resets count |
| SC AC-41 | Card compact state reopens S-03 by the start rule; gone at sprint end |
| SC AC-42 | O-1 hosted above the sheet; Undo while S-03a open; list restores |
| SC AC-43 | 4.3 card appears later in the check period, full state |
| SC AC-44 | 4.3 compact card; S-03a "Nothing left to decide." |
| SC AC-45 | O-1 timing with VoiceOver or Switch Control while S-03a is open (until a data change); list restores |
| SC AC-46 | Global date evaluation (return and midnight); 4.3 card appears |
| SC AC-47 | S-02 Next sprint rows have no done button; S-08; S-05 edit mode |
| SC AC-48 | O-1 placement and timing: leaving the check (Close) keeps the toast with VoiceOver or Switch Control; a data change ends it |

### 5.5 Expired Bucket (EX)
| AC | Covered by |
|---|---|
| EX AC-1 | S-10 (Global date evaluation) |
| EX AC-2 | Global; S-10 never lists Someday tasks |
| EX AC-3 | Global |
| EX AC-4 | S-10 contents |
| EX AC-5 | S-10 row label "Due 3 days ago" |
| EX AC-6 | S-10 row meta line |
| EX AC-7 | Global date evaluation on launch and on return from the background |
| EX AC-8 | Global, no notifications |
| EX AC-9 | S-11 success → S-08 original bucket; O-6 / O-2 names the bucket |
| EX AC-10 | S-11 calendar limit + footer "Pick today or a later date." |
| EX AC-11 | S-10 swipe "Delete" (neutral tint), O-1 |
| EX AC-12 | O-1 Undo → S-10 (window per O-1 timing) |
| EX AC-13 | Global (no auto actions) |
| EX AC-14 | Global (per-task actions only) |
| EX AC-15 | Global; S-10 |
| EX AC-16 | S-07 Expired row hidden when empty |
| EX AC-17 | Global offline |
| EX AC-18 | Global |
| EX AC-19 | Global persistence |
| EX AC-20 | O-5 date / action variants in S-11 / S-10, date kept |
| EX AC-21 | S-07 Expired row has no rename / delete |
| EX AC-22 | S-10 text label only |
| EX AC-23 | S-02 row leaves; S-03a excludes; S-10 lists it |
| EX AC-24 | S-07 count badge |
| EX AC-25 | S-11 "+1 day", "+1 week", "Choose a date" with no day selected |
| EX AC-26 | S-11 Someday → "Save as Someday" |
| EX AC-27 | S-11 type control |
| EX AC-28 | S-10 done button → O-1 "Marked done" |
| EX AC-29 | S-10 ordering |
| EX AC-30 | S-10 has no "Add to sprint"; S-04 excludes |
| EX AC-31 | S-08 excludes expired tasks |
| EX AC-32 | O-4 count includes expired tasks ("2 in Expired") |
| EX AC-33 | Global date evaluation |
| EX AC-34 | S-10 last-task state, pop to S-07, toast kept |
| EX AC-35 | S-05 calendar limit |
| EX AC-36 | S-10 label "Due yesterday" on the next day |
| EX AC-37 | S-11 quick options count from today |
| EX AC-38 | S-07 Expired first |
| EX AC-39 | S-12 |
| EX AC-40 | S-12 read-only deadline and bucket; S-10 has no move action |
| EX AC-41 | O-1 Undo after mark done → S-10 |
| EX AC-42 | O-1 Undo after bucket delete → S-10 (window per O-1 timing) |
| EX AC-43 | O-1 timing with VoiceOver or Switch Control after delete or mark done in S-10 / S-12 (until a data change) |
| EX AC-44 | Global date evaluation at local midnight; S-07, S-02, S-10 update in place |
| EX AC-45 | Global date evaluation on return from the background |
| EX AC-46 | S-11 success → O-2 Extend form; not shown again for the same task and date |
| EX AC-47 | O-1 timing with VoiceOver or Switch Control: focus moves and the pop from S-10 to S-07 keep the toast; a data change ends it |
| EX AC-48 | S-12 "Switched in place" from S-05, typed text kept; S-05 state; Global states; 4.4 |
| EX AC-49 | S-12 "Switched in place": deadline read-only, changed only through "Extend…" (S-11: +1 day, +1 week, a date from today) |

Result: all 251 ACs (BT 48, SP 62, PL 44, SC 48, EX 49) map to a screen, overlay, state or global behaviour, with no partial mappings and no open dependencies.

---

## 6. Resolved conflicts and design notes

### 6.1 Resolved between documents
1. **App name.** TodoSprint (D-11 A), as in DESIGN.md. DECISIONS row 11 ("TodoSoon") and the concept name in VISION.md are superseded.
2. **Expired marking.** DECISIONS row 41 ("Overdue 3 days" plus colour) is replaced by the later entry "Expired tasks use neutral wording". The EX FSD and this document follow it ("Due 3 days ago", no colour).
3. **"Add to this sprint?" repetition.** Resolved by P-4: BT AC-39, AC-44, AC-45 now match DECISIONS row 53.
4. **Planning on days 1–2 of a new sprint.** Resolved by P-1 (PL 3.1, 3.2, 3.4; PL AC-27, AC-34, AC-36 to AC-38; SP AC-60).
5. **Done on a Next sprint task.** Resolved by P-2 (BT AC-42, SP AC-52, SC AC-47).
6. **"When the app opens" and midnight in use.** Resolved by P-7 (SP 3.3, EX 3.2, SC 3.9, PL 3.2).
7. **Card after the check day began.** Resolved by P-8 (SP AC-58, AC-59; PL AC-40, AC-41; SC AC-43, AC-44).
8. **Default bucket after deletion.** Resolved by P-9 (BT AC-41, SP AC-56).
9. **Planning total and undecided tasks.** Resolved by P-10 (PL AC-25, AC-39).
10. **Next sprint tasks across missed sprints.** Resolved by P-11 (SP AC-57, SC AC-35).
11. **DESIGN rule 3 and the picker.** Resolved by D-13 A: rule 3 now names "create a task".
12. **DESIGN rule 4 and the transient bars.** Resolved by D-16 A and OP-1: rule 4 now has two exceptions, the undo toast (O-1) and the short confirmation bar after extending an expired task (O-6). O-2 is sprint-specific and needs no exception.
13. **"The user's next action" under VoiceOver and Switch Control.** Resolved by OP-2: only an action that changes data ends an undo toast; moving focus or changing screens does not (BT AC-47, SP AC-61, PL AC-44, SC AC-48, EX AC-47).
14. **A task expiring while its edit sheet is open.** Resolved by OP-3: the sheet switches in place to S-12 and keeps the typed text (BT AC-48, SP AC-62, EX AC-48, AC-49).

### 6.2 Design notes (in force)
1. **No red on Expired.** Rule 5 says expired tasks never use red. The Delete swipe, the context-menu Delete and the Delete button on Expired screens use a neutral system tint and no destructive role. Elsewhere (S-02, S-07, S-08, O-4, O-7) the system destructive red is kept as a standard component (rule 4).
2. **"Carried 2 times" and the anti-goal "no guilt, no streaks".** The count is required (SP AC-40, SC AC-29). It is plain secondary text with no emphasis, and no message on repeated carries.
3. **"No required fields beyond the title" when no bucket exists.** The inline bucket name field is prefilled with "Inbox", so the user still only has to type a title. Firm and Soft need a date (BT AC-9), but only after the user chooses that type.
4. **Custom transient elements.** O-1 and O-6 are covered by the two rule 4 exceptions; O-2 is sprint-specific, which rule 4 allows.
5. **Date picking.** The calendar is the system `UICalendarView` (wrapped for SwiftUI), because it can show no selected day, which the SwiftUI `DatePicker` cannot. This keeps D-15 A without a custom control and without an extra tap.
6. **Stacked toasts with assistive technology.** D-12 A gives each action its own toast. With VoiceOver or Switch Control running, OP-2 makes the next data change end every live toast, so in practice one toast is live at a time for these users; the "2 more" line appears only without assistive technology.
7. **Switching a sheet in place and rule 5.** The S-05 to S-12 switch has no message, so it does not announce the expiry; the read-only deadline row and the changed buttons are the only signs, the same signals S-10 gives.

---

## 7. Decided

All entries were accepted as recommended on 2026-12-28. "UX" means DECISIONS.md "2026-12-28 — UX decisions D-1 to D-19"; "FSD" means DECISIONS.md "2026-12-28 — FSD changes P-1 to P-11"; "OP" means DECISIONS.md "2026-12-28 — Open points OP-1 to OP-3".

| ID | Chosen | Where it applies | Record |
|---|---|---|---|
| D-1 | A. Tab bar, two tabs | 1.1, 1.2, 1.4, O-1 placement | UX |
| D-2 | A. List of buckets, drill into a bucket | S-07, S-08 | UX |
| D-3 | A. Task tap opens the Task editor sheet in edit mode | S-02, S-05, S-08, S-12 | UX |
| D-4 | A. Glass bar after saving | O-2, S-05, S-11 | UX |
| D-5 | A. Compact row at the top of My Sprint | S-02, 4.3 | UX |
| D-6 | A. Three equal borderless buttons per task | S-03a | UX |
| D-7 | A. Segmented "This sprint / Next sprint" in the picker | S-04 | UX |
| D-8 | A. Checkmark un-does, row opens details | S-02 Done section | UX |
| D-9 | B. Checkmark list showing each last day | S-01 | UX |
| D-10 | B. Small sheet with inline errors | S-09 | UX |
| D-11 | A. TodoSprint | Title, 6.1 item 1 | UX |
| D-12 | A. Stacked toasts, up to three visible | O-1 (with assistive technology see OP-2, 6.2 item 6) | UX |
| D-13 | A. Rule 3 means "create a task" (DESIGN.md updated) | S-04, 4.2, 4.3 tap counts | UX |
| D-14 | B. No search in the picker in V1 | S-04 | UX |
| D-15 | A. Calendar with no day selected | S-05, S-11 | UX |
| D-16 | A. Glass undo toast, rule 4 exception (DESIGN.md updated) | O-1 | UX |
| D-17 | A. Ask before discarding typed text | S-05, S-12, O-7 | UX |
| D-18 | A. No extra hint for tasks due before the next sprint | S-04, 4.2 | UX |
| D-19 | B. Short bar after extending, no Undo | S-11, O-6 (allowed by OP-1) | UX |
| P-1 | More-menu "Plan this sprint" only, no card; PL AC-34 next-sprint only; picker adds to the active sprint | FSDs: PL 3.1, 3.2, 3.4, PL AC-27, AC-34, AC-36 to AC-38; SP 3.5, SP AC-60. Here: 1.4, S-03b | FSD |
| P-2 | Done not offered on Next sprint tasks until that sprint starts | FSDs: BT 3.2, SP 3.5, SC 3.3; BT AC-42, SP AC-52, SC AC-47. Here: S-02, S-05, S-08 | FSD |
| P-3 | Until the next action with VoiceOver or Switch Control, else 6 s, for all toasts | FSDs: BT 3.2 "Undo toasts"; BT AC-32, AC-43; SP AC-53; PL AC-42; SC AC-45; EX AC-43. Here: O-1 ("next action" defined by OP-2) | FSD |
| P-4 | BT AC-39 reworded to DECISIONS row 53 | FSDs: BT 3.2; BT AC-39, AC-44, AC-45; SP AC-50; EX AC-46. Here: O-2 | FSD |
| P-5 | Not needed (D-4 A) | none | FSD |
| P-6 | Checkmark un-does a done task; row tap opens details | FSDs: BT 3.2, SP 3.5, SC 3.3; BT AC-46, SP AC-31, SC AC-34. Here: S-02 | FSD |
| P-7 | Return from background counts as opening; re-evaluate at local midnight | FSDs: SP 3.3, EX 3.2, SC 3.9, PL 3.2; SP AC-54, AC-55; EX AC-7, AC-44, AC-45; PL AC-43; SC AC-46. Here: Global states, 4.5 | FSD |
| P-8 | Card appears when something arrives later; stays compact with "Nothing left to decide." | FSDs: SP 3.5, PL 3.1, SC 3.1; SP AC-58, AC-59; PL AC-40, AC-41; SC AC-43, AC-44. Here: 4.3, S-03 start rule | FSD |
| P-9 | First remaining bucket in creation order | FSDs: BT 3.2, SP 3.6; BT AC-41, SP AC-56. Here: S-05 | FSD |
| P-10 | Planning total counts only tasks already in the next sprint | FSDs: PL 3.2; PL AC-25, AC-39. Here: S-03b | FSD |
| P-11 | Next sprint tasks of passed sprints move in without "Carried" | FSDs: SP 3.3, SC 3.4; SP AC-57, SC AC-35. Here: S-02, 4.5 | FSD |
| OP-1 | A. DESIGN rule 4 also allows the short confirmation bar after extending (DESIGN.md updated) | 1.3, O-6, 6.1 item 12, 6.2 item 4 | OP |
| OP-2 | A. "Next action" means an action that changes data; moving focus or changing screens does not end the undo | FSDs: BT AC-47, SP AC-61, PL AC-44, SC AC-48, EX AC-47 (and the timing text of every FSD). Here: O-1 timing and stacking, O-2, O-6, S-03b, S-10, App-wide accessibility, 6.2 item 6 | OP |
| OP-3 | B. The edit sheet switches in place to Expired task details; typed text kept | FSDs: BT AC-48, SP AC-62, EX AC-48, AC-49. Here: 1.3, S-02, S-05, S-12 "Switched in place", Global states, 4.4, 4.5 step 1, 6.2 item 7 | OP |

---

## Review disposition

One row per Blocking and Should fix finding. "Fixed" means changed in this document; "Decided" names the product owner's choice (section 7) that settled an item that needed a decision; "Disagree" gives the reason. Rows with two outcomes list both.

| Reviewer file | Finding | Disposition |
|---|---|---|
| app-flow-ac-coverage.md | B1 | Decided: D-12 A, stacked toasts. O-1 keeps every window; O-2 never replaces a toast. |
| app-flow-ac-coverage.md | B2 | Fixed: S-03b this-sprint mode (copy, range, total, toast, picker destination), More menu "Plan this sprint", data rule, table rows. Decided: P-1 (no card; PL AC-34 next-sprint only), now in PL 3.1 and PL AC-27, AC-34, AC-36 to AC-38. |
| app-flow-ac-coverage.md | S1 | Fixed: S-03b data rule; table rows cite it. |
| app-flow-ac-coverage.md | S2 | Fixed: S-03 start rule makes the reopened state reachable; complete and reopened states merged. Decided: P-8 (later appearance; compact with "Nothing left to decide."). |
| app-flow-ac-coverage.md | S3 | Fixed: O-1 placement above sheets and their bottom toolbars. |
| app-flow-ac-coverage.md | S4 | Fixed: S-07 first-launch invitation. |
| app-flow-ac-coverage.md | S5 | Decided: D-4 A, so P-5 is not needed. After Extend the offer is the O-2 Extend form (EX 3.6, EX AC-46). |
| app-flow-ac-coverage.md | S6 | Decided: P-2, Done not offered on Next sprint tasks (BT AC-42, SP AC-52, SC AC-47). |
| app-flow-ac-coverage.md | S7 | Fixed: S-11 footer "Pick today or a later date." |
| app-flow-ac-coverage.md | S8 | Fixed: this-sprint copy for the total and toast. |
| app-flow-design-compliance.md | B-1 | Decided: D-13 A; DESIGN.md rule 3 now reads "create a task". |
| app-flow-design-compliance.md | B-2 | Fixed: Expired Delete swipe, context Delete and S-12 Delete use a neutral tint; 1.3 and 6.2 item 1 reconciled. |
| app-flow-design-compliance.md | S-1 | Fixed: 1.3 narrowed to "nothing announces that a task expired". |
| app-flow-design-compliance.md | S-2 | Decided: D-16 A; DESIGN.md rule 4 now has the undo toast exception. O-1 uses only system glass, type and Button. O-6 was raised as OP-1 and is now allowed by the second rule 4 exception (OP-1 A). |
| app-flow-design-compliance.md | S-3 | Fixed: carry entry point stated in 4.3. Decided: P-2 for Done on Next sprint rows. |
| app-flow-design-compliance.md | S-4 | Fixed: placement inside sheets and VoiceOver announcement in O-1. Decided: P-3 for timing with assistive technology; the reading of "next action" was raised as OP-2 and decided as data changes only (OP-2 A). |
| app-flow-design-compliance.md | S-5 | Fixed: toast text wraps, titles never truncated. |
| app-flow-design-compliance.md | S-6 | Fixed: "App-wide accessibility" section (Reduce Motion, Increase Contrast, Reduce Transparency, 44pt list). |
| app-flow-design-compliance.md | S-7 | Fixed: card is two sibling buttons, each 44pt. |
| app-flow-design-compliance.md | S-8 | Decided: D-3 A. The edit sheet carries "Send back to bucket" and "Add to sprint" as visible buttons; S-02 states it. |
| app-flow-design-compliance.md | S-9 | Fixed: inline bucket name prefilled "Inbox" (6.2 item 3). |
| app-flow-design-compliance.md | S-10 | Decided: D-6 A, borderless buttons with per-row labels and an accessibility layout. |
| app-flow-design-compliance.md | S-11 | Fixed: return key "Done". |
| app-flow-design-compliance.md | S-12 | Fixed: S-11 uses medium and large detents, scrolls, opens large at accessibility sizes. |
| app-flow-design-compliance.md | S-13 | Fixed: no sheet on a sheet (1.3); picker pushed in the flow; inline deadline calendar; Extend pushed inside S-12 (D-3 A). |
| app-flow-design-compliance.md | S-14 | Decided: D-1 A, so My Sprint has three trailing items and no leading item. Fixed: labels for every icon button in 1.4. |
| app-flow-walkthrough.md | B-1 | Fixed: Global states define evaluation and what each open screen does. Decided: P-7 (return from background and local midnight). |
| app-flow-walkthrough.md | B-2 | Fixed: this-sprint mode and More menu label defined. Decided: P-1, no card for it. |
| app-flow-walkthrough.md | B-3 | Decided: P-2. |
| app-flow-walkthrough.md | B-4 | Decided: D-12 A; the bucket undo stays reachable when a task is deleted next. |
| app-flow-walkthrough.md | B-5 | Decided: D-1 A; the tab bar makes the extra "My Buckets" button unnecessary. |
| app-flow-walkthrough.md | SF-1 | Fixed: onboarding body introduces buckets and Inbox. |
| app-flow-walkthrough.md | SF-2 | Fixed: onboarding alert has "Try Again" and "OK". |
| app-flow-walkthrough.md | SF-3 | Fixed: footer copy "Today is day 1 of your first sprint". The start rule itself is FSD behaviour (SP 3.1) and unchanged. |
| app-flow-walkthrough.md | SF-4 | Fixed: Inbox is the default until another bucket is used. Decided: P-9 for the fallback after deletion. |
| app-flow-walkthrough.md | SF-5 | Fixed: editor caption from My Buckets and an extra line in the My Sprint empty state. |
| app-flow-walkthrough.md | SF-6 | Decided: D-4 A, with its trade-off accepted. The offer reappears after a deadline change (BT AC-45) and stays until the next action with VoiceOver or Switch Control. |
| app-flow-walkthrough.md | SF-7 | Fixed: toolbar labels and Large Content Viewer in 1.4. |
| app-flow-walkthrough.md | SF-8 | Fixed: subtitle explains carry now vs carried at the end, and how to change a choice. Disagree in part: no undo and non-tappable rows are FSD behaviour (SC AC-36, AC-37). |
| app-flow-walkthrough.md | SF-9 | Decided: P-10. |
| app-flow-walkthrough.md | SF-10 | Fixed: empty messages unified for the check, card detail wording, More menu available every day. Decided: P-8. |
| app-flow-walkthrough.md | SF-11 | Fixed: O-1 placement in sheets and across navigation. |
| app-flow-walkthrough.md | SF-12 | Decided: D-18 A, no extra hint. |
| app-flow-walkthrough.md | SF-13 | Fixed: picker empty states per case, Close for no tasks. Decided: D-14 B, no search. Disagree in part: there is no This/Next move by design (SP AC-44). |
| app-flow-walkthrough.md | SF-14 | Decided: P-11. Disagree in part: the silent rollover, the Done clearing and the Expired signal in My Buckets only are FSD-defined (SP AC-32, AC-41; EX 3.1). |
| app-flow-walkthrough.md | SF-15 | Fixed: label always counts days; length across missed sprints stated. Disagree in part: no bulk action is FSD-defined (EX AC-14). |
| app-flow-walkthrough.md | SF-16 | Decided: D-19 B, the O-6 bar; VoiceOver announcement in S-11. |
| app-flow-walkthrough.md | SF-17 | Fixed: S-07 row count defined; O-4 message lists bucket and Expired parts and the Done section. |
| app-flow-walkthrough.md | SF-18 | Fixed: toast hosted above all screens. Decided: P-9 for the default bucket after deletion. |
| app-flow-walkthrough.md | SF-19 | Fixed: open Wrap-up sheet closes when its sprint has ended (S-03, Global states, 4.5 step 7). |

Nits were also handled: example dates on one calendar; S-02 Done tap (D-8 A); S-02 inline empty state; O-5 variants; O-3 Cancel note; "New bucket…" removed from the bucket chip (not in any FSD); no search in the picker (D-14 B); calendar with no day selected (D-15 A); Inbox created once; S-06 selection confirms; Global ACs explained; check complete button rule; More menu trailing; full swipe off and Delete outermost; inline deadline control; neutral Expired caption; carried count flagged; title field multi-line; glass layering; Next sprint header wraps; editor discard confirmation (D-17 A); all-done copy; consistent footer wording.

---

## Decided

The three Open points raised in Revision 2 (OP-1 O-6 and DESIGN rule 4; OP-2 the meaning of "the user's next action" under VoiceOver and Switch Control; OP-3 a task expiring while its edit sheet is open) were accepted as recommended on 2026-12-28 and recorded in DECISIONS.md, "2026-12-28 — Open points OP-1 to OP-3". The chosen options are listed in section 7 and applied throughout this revision. No open points remain.
