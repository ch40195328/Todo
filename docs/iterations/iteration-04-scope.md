# Iteration 4: the wrap-up (card, sprint check, planning) (scope and ownership)

Goal: near the end of a sprint, My Sprint shows a "Wrap up this sprint" card. It opens one flow: first the sprint check (for each unfinished task: done, carry into the next sprint, or send back to its bucket), then planning for the next sprint (suggestions for tasks whose deadlines fall inside it, Add or Skip). On days 1 and 2 of a new sprint, "Plan this sprint" is available from the More menu.

Branch: `feature/i04-wrapup`. Two parallel tracks, each with a developer and a test-engineer. Tests are **functional only** (owner's instruction): rules, state changes, data integrity, flows. No accessibility, VoiceOver, Dynamic Type, audit, layout or copy-only tests. Test-engineers write from the FSD ACs and TSDs, never from the implementation. At most one UI test per track.

Sources: `docs/tsd/sprint-check.md` ("SC TSD"), `docs/tsd/sprint-planning.md` ("PL TSD"), `docs/tsd/sprints.md` (5.x, 7, 8.3), `docs/tsd/buckets-and-tasks.md` (undo, bars), UX specs `docs/design/ux/sprint-check.md`, `sprint-planning.md`, `sprints.md`, `docs/design/ux/APP-FLOW.md` (S-02, S-03, S-03a, S-03b, S-04, 4.3, Global states), FSDs `sprint-check.md` and `sprint-planning.md`, `docs/DECISIONS.md` (wins), `docs/arch/PATTERNS.md` (law), `docs/iterations/iteration-03.md`.

## Track A: the card, the container and the sprint check (SC TSD owns these)
- `NinetyPercentPolicy` (check day = min(ceil(0.9 x days), days - 1) in whole-number arithmetic, SC AC-25, AC-38), `SprintCheckPolicy` (what counts as unfinished, order: date, Firm first, oldest created, id), `SprintCarryPolicy` (carry: into the next sprint with count +1; send back resets the count; done), `WrapUpCardPolicy` (title "Wrap up this sprint" or "Plan next sprint", full and compact states, memory, start rule, when it appears later in the check period, "Nothing left to decide."), carried count rules in one place.
- Persistence: `WrapUpCardRecord` and `SprintManager` card-memory methods (CAS for the recorder); `observeWrapUpCard()` recorder (the card is recorded even if My Sprint is never opened; a clock set back keeps the card visible until the sprint ends, an open check sheet closes).
- CoreInteractor: `+WrapUp*` (card evaluation, `applyChoice(_:to:for:)` for done, carry, send back with `recordDataChange()`, no undo toast, `sprintCheckUpdates(for:)`, `dismissWrapUpCard`), `MySprintSnapshot.wrapUpCard`.
- Features: the S-03 container (`WrapUpFlowViewModel`, one navigation stack: S-03a root or planning root, close on every step, closes by itself at sprint end), S-03a `SprintCheckViewModel`/View (three equal text buttons per task, finished state), the card in My Sprint (full row, compact row, "Not now", reopen), the My Sprint More menu entries ("Plan next sprint" / "Plan this sprint", PL AC-27, AC-38, SP AC-60) opening the container on the planning step.
- ACs: SC AC-1 to AC-50 (except planning internals), SP AC-51, AC-58, AC-59, AC-60.

## Track B: planning (PL TSD owns these)
- Policies: `PlanningWindowPolicy` (next sprint, or this sprint on days 1 and 2 after the first sprint, never in sprint 1), `PlanningSuggestionPolicy` (unfinished Firm or Soft tasks with a deadline inside the planned sprint, not in a sprint, not expired, not skipped; order: date, Firm first, oldest created, id), `PlanningDecisionPolicy` (skip and accept memory, undo of a skip, pruning), `PlanningTotalPolicy` (only tasks already in the next sprint; this-sprint mode counts done tasks), `PlanningEntryPolicy` (`MySprintSnapshot.planningEntry`).
- Persistence: `Task.planningMemory` (skipped and accepted day sets keyed by the planned sprint's start) and its record fields; `taskManager` writes through existing methods.
- CoreInteractor: `+Planning` (`planningUpdates(for:)`, `acceptSuggestion`, `skipSuggestion`, undo of Add and Skip through the undo bars with their toasts "Added to next sprint" / "Skipped ...", `nextSprintSuggestions(...)` helper the card counts), closing planning decides nothing (only an explicit Skip removes a suggestion).
- Features: S-03b `PlanningViewModel`/View (Features/Suggestions: Add and Skip as equal text buttons, range and total as list content, bottom toolbar "Add other tasks" opening the picker with the planned sprint fixed, empty states "Nothing due" / "All suggestions handled."), the hosted step (`makeHostedStep`) for the container, the picker's fixed-slot variant.
- ACs: PL AC-1 to AC-47 (except the card and container, which are Track A's).

## Not in this iteration
Sprint settings (S-06), the bucket detail More menu, VoiceOver focus work, accessibility tests.

## Ownership
| Area | Owner |
|---|---|
| Shared stubs, `CoreInteractor.swift`, `AppComposer`, `PersistenceSchema`, `MyApp` wiring, entities, protocols, `MySprintSnapshot` | Stub step, then lead only |
| Track A | `WrapUpCard*`, `NinetyPercentPolicy`, `SprintCheckPolicy`, `SprintCarryPolicy`, `CoreInteractor+WrapUp*`, `+SprintCheck*`, `Features/WrapUp/*` (container, check), the card and More menu in `MySprintView`/`MySprintViewModel`, `SwiftDataSprintManager` card-memory methods, `observeWrapUpCard`, tests for these |
| Track B | `Planning*Policy`, `PlanningEntryPolicy`, `CoreInteractor+Planning*`, `Features/Suggestions/*`, `AddTasksPicker*` fixed-slot variant, `Task.planningMemory` mapping in `TaskRecordMapper`, undo cases for Add and Skip, tests for these |

Cross-track calls are fixed in the stubs: the card reads Track B's `nextSprintSuggestions(...)`; the container hosts Track B's `WrapUpHostedStep`. A track needing a shared file or the other's file stops and reports. Test fakes: Track A's tester owns the shared fakes (`FakeSprintManager`, `FakeDayManager`, `FakeTaskManager`, `FakeAppLaunchInteractor`); Track B's tester makes its own fakes with unique names.

## Ownership decisions after the stubs (binding)
- The decision of 2026-12-28 wins over SC TSD 7.4: after the clock is set back before the check day the card stays visible in its current state until the sprint ends, and an open check sheet closes; `WrapUpCardPolicy` implements that (Track A).
- Wiring `MySprintSnapshot.wrapUpCard` and `planningEntry` in `makeMySprintSnapshot`/`mySprintUpdates` (card memory merge, `PlanningEntryPolicy`, `nextSprintSuggestions`), starting `observeWrapUpCard()` from `RootViewModel.start()`, the iteration 0 exact-equality test updates it causes: **Track A** (Track A's tester updates the affected expectations in `CoreInteractorMySprintTests`).
- Undo cases `acceptedSuggestion` and `skippedSuggestion` in `UndoGuardPolicy`, `UndoInvalidationPolicy`, `TransientBarsDisplayMapper` (`message`, `restoredText`, nil announcement in `toasts(from:)`), the planning-variant Back behavior of the picker, `TaskRecordMapper` planning memory: **Track B**.
- `SwiftDataSprintManager+WrapUpCard.swift` and `WrapUpCardRecord`: **Track A**.
- Test fakes: Track A's tester owns the shared fakes; Track B's tester creates its own with unique names.
