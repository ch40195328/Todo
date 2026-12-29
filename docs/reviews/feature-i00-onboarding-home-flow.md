CHANGES REQUESTED

# Flow review: feature/i00-onboarding-home (iteration 0, S-01 and empty S-02)

Diff: `git diff 7a79409..HEAD`. Checked against `docs/fsd/sprints.md` (Approved), `docs/design/ux/APP-FLOW.md` (Approved; 2.1, 2.2, S-01, S-02, App-wide accessibility), `docs/design/ux/sprints.md` (Draft; sections 2, 3.1, 3.2, 3.6), `docs/design/DESIGN.md` (Approved), `docs/DECISIONS.md`. Tests were read, not run.

Known, intended gaps, not flagged: no midnight or day-change handling, no rollover, no launch alert (a failed store open leaves the blank launch background), no Inbox seed, no tab bar, no "New task" button. The S-02 toolbar ("Add existing tasks", "+", More with "Sprint settings") is also absent. I assume it is deferred along with "New task"; the iteration report should say so.

## 1. AC coverage

| AC | Implemented | Test that would fail if it broke | Verdict |
|---|---|---|---|
| AC-1 | Yes. Four rows, 2 weeks preselected, no Skip or Close | `OnboardingViewModelTests.test_SP_AC1_*`, `SprintWindowPolicyTests.test_SP_AC1_lengthOptions_*`, `SprintLengthTests`, `OnboardingUITests.test_SP_AC1_AC2_AC46_*` | Covered. The "cannot be skipped" check is weak (Should fix 3) |
| AC-2 | Yes | `CoreInteractorOnboardingTests.test_SP_AC2_*`, `OnboardingFlowIntegrationTests.test_SP_AC2_AC26_*`, UI test ("Day 1 of 14") | Covered |
| AC-3 | Yes | `CoreInteractorOnboardingTests.test_SP_AC3_*`, `OnboardingViewModelTests.test_SP_AC3_start_withSelectedLength_*`, `OnboardingFlowDevTests` (1 week gives "Day 1 of 7") | Covered |
| AC-4 | Yes. The selection is never stored; no record exists until confirmation | `OnboardingFlowIntegrationTests.test_SP_AC4_*`, `OnboardingViewModelTests.test_SP_AC4_*`, `SwiftDataSprintManagerTests.test_SP_AC4_*` | Covered |
| AC-5 | Yes | `MySprintViewModelTests.test_SP_AC5_*`, `SprintWindowPolicyTests.test_SP_AC5_*`, `DayFormatterTests` | Covered. The format conflicts with APP-FLOW (Blocking 1) |
| AC-11 | Yes. One `currentSprint` per schedule; a second start keeps the first | `SwiftDataSprintManagerTests.test_SP_AC11_startFirstSprint_twice_keepsTheFirstSchedule`, `test_SP_AC11_scheduleUpdates_*`, `CoreInteractorMySprintTests.test_SP_AC11_*` | Covered. One test carries the wrong AC tag (Nit 1) |
| AC-18 (copy only) | Yes. Title, message and `checklist` symbol | `MySprintViewModelTests.test_SP_AC18_emptySprint_showsEmptyStateCopy`, UI test (title) | Covered. The symbol is untested (Nit 3) |
| AC-26 | Yes. The graph has no network dependency | `OnboardingFlowIntegrationTests.test_SP_AC2_AC26_*` (structural: in-memory graph, no network service) | Acceptable for iteration 0 |
| AC-27 | Yes | `ServicesAndDayManagerTests.test_SP_AC27_appDeclaresNoPermissionUsage` (reads the host Info.plist; TEST_HOST is set, so the check is real) | Covered |
| AC-28 | Partly. Same sprint, end date and length persist; no tasks exist yet | `OnboardingFlowIntegrationTests.test_SP_AC28_*`, `SwiftDataSprintManagerTests.test_SP_AC28_*`, `RootViewModelTests.test_SP_AC28_*` | Tested on the same day only (Should fix 4). The "its tasks" clause waits for tasks |
| AC-45 | First clause only: "Day 14 of 14, last day Sat 12 Jan", sprint still active | `MySprintViewModelTests.test_SP_AC45_*`, `SprintWindowPolicyTests.test_SP_AC45_*`, `CoreInteractorMySprintTests.test_SP_AC45_*` | The second clause (next sprint active after midnight) is the known rollover gap. Mark AC-45 as partly covered in the iteration report |
| AC-46 | Yes. The route goes straight from onboarding to main, with no intermediate view | `RootViewModelTests.test_SP_AC46_*`, `CoreInteractorAppLaunchTests.test_SP_AC46_*`, UI test | Covered |

No in-scope AC is missing. No in-scope AC is implemented without any test. The gaps are listed below.

## Blocking

1. **Dates ignore the device locale, which contradicts Approved APP-FLOW.md.**
   - Where: `ToDoSprint/ToDoSprint/Features/Shared/DayFormatter.swift:4-14` (hard-coded English weekday and month tables). Used by `Features/Sprint/LengthRowDisplayMapper.swift:10-11` and `Features/Sprint/MySprintDisplayMapper.swift:13-14`.
   - The conflict: APP-FLOW.md:32 says "Dates use the device locale's format." TSD SP (Draft) says formatting tests are "Locale pinned to en_GB". That wording assumes a locale-aware formatter whose locale is fixed in tests, not a formatter that ignores locale. So the two documents agree, and the code matches neither. A US-locale user sees "Sat 12 Jan" where the device format is "Sat, Jan 12".
   - Fix (either one):
     - (a) Make `DayFormatter` locale-aware, with the locale injected and defaulting to the current one. Keep the short "weekday, day, month" form and the long VoiceOver form. `DayFormatterTests` and the ViewModel tests pin `en_GB`, so the expected strings stay "Sat 12 Jan" and "Saturday 12 January".
     - (b) The product owner records a decision in DECISIONS.md that V1 uses a fixed English day format. The surrounding copy ("Day 5 of 14, last day") is English-only anyway.
   - Until (a) or (b) happens, this deviates from an Approved document.

2. **DESIGN rule 6 says accessibility is "checked in tests", but the 44pt targets and the accessibility-size layout have no tests.**
   - Where: `ToDoSprint/ToDoSprint/Features/Sprint/OnboardingView.swift:28-43` (the button moves into the list at accessibility sizes), `Features/Sprint/OnboardingLengthRow.swift:22` (44pt row), `OnboardingView.swift:73` (44pt button).
   - The code looks right. But no test exercises an accessibility Dynamic Type size, the button's move to the end of the scroll content, or the 44pt minimum.
   - What is tested: VoiceOver labels at ViewModel level (`OnboardingViewModelTests.test_SP_AC1_rows_accessibilityLabels_longDates`, the header labels in `MySprintViewModelTests`) and the selected trait (`OnboardingUITests.swift:36`).
   - Fix: add a UI test. Launch with `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL` and assert:
     - "Start my first sprint" is reachable by scrolling and comes after the last length row;
     - each length row and the button are at least 44pt tall (`frame.height >= 44`).
   - Optionally also run `XCUIApplication.performAccessibilityAudit()` on S-01 and S-02.

## Should fix

1. **Some S-01 copy has no test.**
   - Where: `ToDoSprint/ToDoSprint/Features/Sprint/OnboardingViewModel+Copy.swift:7-20`.
   - Untested: the body ("A sprint is a short stretch of time ..."), the footer ("Today is day 1 of your first sprint. You can change the length later in Sprint settings.") and the alert buttons "Try Again" and "OK" (used at `OnboardingView.swift:49-50`).
   - Already tested: the title and "Start my first sprint" (UI test only), and the alert title and message (`OnboardingViewModelTests.swift:161`).
   - All of this copy matches APP-FLOW 2.1 exactly today. Without tests it can drift unnoticed. Add assertions on `bodyText`, `footerText`, `alertRetryTitle` and `alertDismissTitle`.

2. **The header's "list content, not a navigation subtitle" rule (DS-1) has no test.**
   - Where: `ToDoSprint/ToDoSprint/Features/Sprint/MySprintView.swift:41-50`.
   - The implementation is correct: the header is the first non-interactive `Section` with the header trait, and no `.navigationSubtitle` is used.
   - The UI test finds the header by label prefix anywhere (`OnboardingUITests.swift:46`), so it would still pass if the header moved into the navigation bar.
   - Fix: assert that the header is a descendant of the list (`app.collectionViews.firstMatch.staticTexts["mySprint.header"]`) and not of `app.navigationBars["My Sprint"]`. Also assert it has the header trait.

3. **The AC-1 "cannot be skipped" check only asserts that no tab bar exists.**
   - Where: `ToDoSprint/ToDoSprintUITests/OnboardingUITests.swift:37`.
   - A Skip or Close button would not fail the test. Add `XCTAssertFalse` for buttons labelled "Skip", "Close" and "Cancel", and for any navigation bar on S-01.

4. **The AC-28 relaunch is tested on the same day only.**
   - Where: `ToDoSprint/ToDoSprintTests/CoreInteractor/OnboardingFlowIntegrationTests.swift:36-61`.
   - The comment at line 40 says a later day "needs the day evaluation". That is not the case inside the sprint: `mySprintUpdates()` (`CoreInteractor+MySprint.swift:10-15`) positions the stored sprint against `dayManager.today()` without any evaluation.
   - Fix: relaunch with today Thu 3 Jan 2030 and assert "Day 5 of 21", last day Sat 19 Jan. That shows the stored start, not today's date, drives the header after a relaunch.

## Nit

1. `ToDoSprint/ToDoSprintTests/CoreInteractor/CoreInteractorAppLaunchTests.swift:51`: `test_SP_AC11_appRoute_dropsEqualConsecutiveRoutes` tests route de-duplication, not "exactly one sprint is active". Retag it (no AC, or AC-46). AC-11 is covered by the `SwiftDataSprintManagerTests` AC-11 tests.
2. `ToDoSprint/ToDoSprint/Features/Sprint/MySprintView.swift:63`: VoiceOver focus moves to the header on every appearance of the loaded list, including ordinary relaunches. SP UX 2 asks for this only after onboarding succeeds. It is harmless today because the header is the first element. Consider limiting it to the onboarding-to-main transition when the tab bar arrives and S-02 can reappear on tab switches. There is no test for the focus move.
3. `ToDoSprint/ToDoSprint/Features/Sprint/MySprintViewModel+Copy.swift:8`: the `checklist` symbol (SP UX 3.6) has no test.
4. `ToDoSprint/ToDoSprint/Features/Sprint/OnboardingView.swift:49` and `:80-86`: "Try Again" starts a new `Task`, and the alert binding's setter clears `alert` on dismissal. A quick second failure re-sets `alert` after the dismissal, which is correct. That ordering depends on the `Task` running after the binding update. A short comment, or calling `dismissAlert()` before `start()` in the action, would make the order explicit.
5. `ToDoSprint/ToDoSprint/Features/Sprint/OnboardingView.swift:22-27`: until `load()` delivers the options, the list section has no rows but shows the footer. The flash is brief. Nothing to change unless it is visible on device.

## Behavior and copy check (passes)

- **S-01 copy** matches APP-FLOW 2.1 and SP UX 2 exactly: title, body, row text "n week(s) · last day Sat 12 Jan" (today + 7n − 1), footer, button, and the alert title, message and buttons.
- **S-01 layout and states:**
  - Full screen, no navigation bar, Close, Skip or tab bar.
  - Title is `.largeTitle` bold with the header trait; body is secondary.
  - Rows are `Button`s with a trailing system checkmark on the selected row only. Exactly one row is checked.
  - Row labels read "2 weeks, last day Saturday 12 January" with the `.isSelected` trait. Rows are at least 44pt and wrap.
  - The glass prominent button sits in the bottom safe-area inset and moves to the end of the list at accessibility sizes.
  - "OK" keeps the selection. A relaunch resets to 2 weeks. Nothing is saved before the tap.
- **Transition:** the S-01 to S-02 transition is an opacity cross-fade, which suits Reduce Motion. Nothing appears between the two screens (AC-46).
- **S-02:**
  - Large title "My Sprint", no subtitle.
  - The header is the first, non-interactive list section, with no section header text. It shows "Day N of M, last day Sat 12 Jan" in `.headline`, wraps, has one accessibility element with the header trait and the long-date label, and the effort line is hidden.
  - The empty state is a `ContentUnavailableView` with `checklist`, "Nothing in this sprint yet" and "Add the tasks you're committing to for this sprint." It has no buttons, as scoped.
- **DESIGN.md:**
  - Only native components (List, Button, ContentUnavailableView, glass prominent button style).
  - Nothing relies on colour alone: selection is a checkmark plus a trait.
  - No red, banner or celebration. No expired wording applies in this iteration.
- **Header position:** clamped to 1...length (`SprintWindowPolicy.swift:35-43`). This matches SP AC-67 ahead of time and does not change any visible in-scope behavior.

## Behavior beyond the specs

None found. The plain launch background while the store opens, and the empty inset list while My Sprint loads, are transient and match APP-FLOW 1.1 ("plain launch background").
