# Plan: 20 small, gated iterations to build TodoSprint V1

## Context
Design is done: Approved vision, V1, DESIGN.md, APP-FLOW.md and five FSDs; Draft per-feature UX specs and TSDs; PATTERNS.md is law. The Xcode project (`ToDoSprint/`, Swift 6, strict concurrency, iOS 26.0, folder-based so new files need no project-file edits, test targets added) builds. The owner wants to watch the app grow slowly, read the code of each step, run it, comment, and approve the next step. Branches: `main` untouched until the owner promotes; `dev` is the owner's local checkout.

## Roles
- **Lead (this session):** plans each iteration, briefs the dev agent, runs the gates, merges, writes the report. No separate lead agent.
- **`developer` agent (new):** builds one iteration test-first on `feature/iNN-<name>` in its own worktree. Tools Read, Grep, Glob, Write, Edit, Bash; model opus.
- **Reviewers, run in parallel after the build:**
  1. `architect` (review mode, existing): diff against PATTERNS.md and the TSD, writes `docs/reviews/<branch>.md`.
  2. `flow-reviewer` (new, read-only, writes only its review file): diff against APP-FLOW.md, the feature UX spec, and the FSD ACs in scope.
- **`qa` (existing):** writes `docs/qa/<feature>-tests.md` from the FSDs, in parallel with iteration 0, as an independent test oracle.

## Iteration cycle (owner-gated)
1. Owner approves the next iteration's scope.
2. Lead briefs one `developer` agent: scope, ACs, TSD and UX sections, owned folders.
3. Developer builds test-first, runs `scripts/verify.sh`, commits in small commits.
4. Both reviewers run. One fix round by the developer for Blocking findings. If a gate still fails, I stop and tell the owner; there is no further loop.
5. Gate: zero warnings; all tests green; every in-scope AC mapped to a named test; both reviews APPROVE; no Approved document edited; no pending ADR.
6. Lead merges `--no-ff` into `dev`, re-runs `scripts/verify.sh` on `dev`, writes `docs/iterations/iteration-NN.md` and stops.
7. The report shows what the owner needs to read the code: the merge commit hash, files added or changed with one line each, the key code excerpts, how to run it, what to try, ACs covered and not covered, deviations from the TSD. The owner reads `git diff dev~1 dev` and runs the app.
8. Owner comments; comments become a fix pass on `dev` before the next iteration. Nothing next starts without explicit approval.

Parallelism: off by default (one agent per iteration so the code stays followable). Independent pairs (for example 11 to 12 with 13 to 14) can run in parallel only if the owner asks, using separate worktrees, simulator clones (`xcrun simctl clone`) and derived-data paths.

## Safety rules for any agent
- Own folders only: `Features/<Feature>/`, `Domain/CoreInteractor/CoreInteractor+<Feature>.swift`, its policies, managers and tests. Shared files (`CoreInteractor.swift`, composition root, shared entities, `Fakes/`) change only in small `feature/shared-<topic>` branches merged first.
- ADR-required case from PATTERNS.md section 11, or any need to change approved behavior: stop and write the note.
- Never delete or weaken a test; never edit an Approved document; never set Approved.
- Keep files small (large writes have timed out before).

## The 20 iterations (recommended order; owner may change)
0. **Shell:** `App/` composition root, folder layout, all shared entities from BT and SP TSDs as plain structs, `CoreInteractor` holding Manager protocols with fakes, tab bar with placeholder My Sprint and My Buckets, `scripts/verify.sh`, first test in each layer.
1. **Onboarding:** S-01 length list, `SprintWindowPolicy`, `SprintManager` and `PersistenceService` (SwiftData, in-memory for tests), saving the schedule, then My Sprint empty state with the header.
2. **Launch and day basics:** `ClockService`, `DayManager`, day evaluation skeleton, "Can't open your tasks" alert, header day count and clock-set-back behavior.
3. **Buckets list and create:** S-07, S-09, `BucketManager`, `BucketNamePolicy`, Inbox at first launch, name validation and counters.
4. **Bucket rename and delete:** confirmation with task count, case-only rename, deletion rules (no undo yet).
5. **Task create:** S-08 bucket detail, S-05 minimal (title, defaults), `TaskManager`, `TaskDraftPolicy`, trimming.
6. **Task editor, full:** effort, deadline type and date, bucket move, Firm footer, counters, discard confirmation, `TaskOrderingPolicy`.
7. **Task actions and undo toasts:** done, delete, `TransientBars` (undo toast, timing policy, undo for task delete and bucket delete, ending toasts on bucket deletion).
8. **Pull into sprint:** "Add to sprint" in My Buckets, Add tasks picker in My Sprint, This and Next sprint sections.
9. **My Sprint board:** done and un-done, Done section, send back, totals with "h+", create from My Sprint, row variants.
10. **Rollover:** day evaluation at foreground and midnight, carry-over rules, missed sprints, `SprintRolloverPolicy`.
11. **Expired, part 1:** `ExpiryPolicy`, moving tasks at the day check, S-07 Expired row, S-10 list and badge.
12. **Expired, part 2:** S-12 details with switch in place, S-11 extend, confirmation bar, mark done and delete from Expired, retry alert.
13. **Wrap-up card and check list:** card lifecycle, S-03 container, S-03a, three choices.
14. **Check rules:** carry and send back, carried count rules, "Nothing left to decide.", check-day policy, undecided tasks.
15. **Planning, next sprint:** S-03b, `PlanningSuggestionPolicy`, Add and Skip, Skip undo, total.
16. **Planning, this sprint:** "Plan this sprint", fixed-slot picker, skip memory, "Add to this sprint?" offer bar.
17. **Undo and toast completeness:** stacked toasts, VoiceOver and Switch Control timing, overlay announcements.
18. **Accessibility pass:** Dynamic Type at all sizes, VoiceOver, Reduce Motion, Increase Contrast, 44pt targets.
19. **Hardening:** end-to-end XCUITest across features, clock and midnight edge cases, performance, owner comments backlog.

## Housekeeping before iteration 0
- Commit the pending project changes (test targets, Swift 6 settings, identifiers) on `main`, create `dev` from `main` and check it out.
- Create `.claude/agents/developer.md` and `.claude/agents/flow-reviewer.md`, `scripts/verify.sh`, `docs/dev/WORKFLOW.md`, `docs/iterations/`; commit to `dev`.
- Run the `qa` agent on the five FSDs (docs only).

## Verification
- `scripts/verify.sh` after every change: `xcodebuild test -project ToDoSprint/ToDoSprint.xcodeproj -scheme ToDoSprint -destination 'platform=iOS Simulator,name=iPhone 17'` with warnings as errors.
- The two review files and the iteration report are the merge evidence.
- Spot check that Approved documents are unchanged: `git diff main...dev -- docs/vision docs/roadmap docs/design docs/fsd`.

## Risks
- Drafts: TSD and UX deviations are listed in each report; behavior changes go to the owner.
- Reviewer noise: bounded to one fix round per iteration.
- Simulator clashes: only when parallel iterations are enabled; handled by simulator clones.
