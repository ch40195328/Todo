APPROVE

# Flow review (re-review after the fix round): feature/i00-onboarding-home, iteration 0 (S-01 and empty S-02)

Diff: `git diff dev...HEAD` at f1cfd44. The fix round itself is `0577335..f1cfd44`. Checked against `docs/fsd/sprints.md` (Approved), `docs/design/ux/APP-FLOW.md` (Approved), `docs/design/ux/sprints.md` (Draft), `docs/design/DESIGN.md` (Approved) and `docs/DECISIONS.md`. I read the tests but could not run them here. The verdict assumes `scripts/verify.sh` passes on a simulator, including the new UI tests and the accessibility audit.

Known, intended gaps, not flagged: no midnight or day-change handling, no rollover, no launch alert, no Inbox seed, no tab bar, no "New task" button and no S-02 toolbar. AC-45 is still covered only in part (the second clause needs rollover). The "its tasks" clause of AC-28 waits for tasks.

## Earlier findings

| Earlier finding | Status | Evidence |
|---|---|---|
| Blocking 1: fixed English dates versus "device locale" | Resolved | `Features/Shared/DayFormatter.swift:7-27` uses `setLocalizedDateFormatFromTemplate` ("EEE d MMM", "EEEE d MMMM") with the locale passed in, on a Gregorian calendar at noon UTC, so the time zone cannot shift the day. The mappers take a locale (`LengthRowDisplayMapper.swift:5`, `MySprintDisplayMapper.swift:5,10`). Both ViewModels default to `.autoupdatingCurrent` (`OnboardingViewModel.swift:39`, `MySprintViewModel.swift:39`). The builders use that default (`OnboardingBuilder.swift:13`, `MySprintBuilder.swift:14`), so production follows the device locale. Tests pin `Fixtures.gbLocale` (`Support/Fixtures.swift:14`). en_GB still gives "Sat 12 Jan" and "Saturday 12 January" (CLDR en_GB `MMMEd` = "E d MMM"), so the copy matches APP-FLOW. |
| Blocking 2: no test for accessibility-size layout and 44pt targets | Resolved | `ToDoSprintUITests/OnboardingAccessibilityUITests.swift:44-130` and `:134-146` (audit). Details in section 2. |
| Should fix 1: S-01 copy and alert buttons untested | Resolved | `OnboardingViewModelTests.swift` `test_SP_AC1_copy_titleBodyFooterAndButton`, `test_SP_AC3_saveErrorAlert_buttons_tryAgainAndOK` and `test_SP_AC3_saveErrorAlert_ok_closesAlert_keepsSelection`. Each matches APP-FLOW 2.1 word for word. |
| Should fix 2: header inside the list, header trait | Resolved for placement. The trait check is best effort (Nit 1) | `OnboardingAccessibilityUITests.swift:200-215` and `:218-231` |
| Should fix 3: weak "cannot be skipped" | Resolved | `OnboardingAccessibilityUITests.swift:151-180`. It checks for no Skip, Close, Cancel, Not now or Later button (by label or identifier), no navigation bar and no tab bar, and that swipe-down and edge-swipe do not leave the screen. |
| Should fix 4: AC-28 relaunch only on the same day | Resolved | `Data/OnDiskRelaunchTests.swift:98-162`. Details in section 2. |
| Nit 1: AC-11 tag on the route de-duplication test | Resolved | `CoreInteractorAppLaunchTests.swift:51`, now untagged with a comment |
| Nit 2: VoiceOver focus moves to the header on every appearance | Open (unchanged) | `MySprintView.swift:64` |
| Nit 3: `checklist` symbol untested | Resolved | `MySprintViewModelTests.test_SP_AC18_titleAndEmptyStateSymbol` |
| Nit 4: "Try Again" ordering | Open (unchanged, harmless) | `OnboardingView.swift:50`, `:82-93` |
| Nit 5: footer shows before the rows load | Open (unchanged, harmless) | `OnboardingView.swift:22-28` |

## 1. AC coverage

| AC | Implemented | Test that would fail if it broke | Verdict |
|---|---|---|---|
| AC-1 | Yes | ViewModel row, selection and copy tests; `OnboardingUITests`; the stricter cannot-be-skipped UI tests | Covered |
| AC-2 | Yes | `CoreInteractorOnboardingTests`, `OnboardingFlowIntegrationTests`, UI test | Covered |
| AC-3 | Yes | `CoreInteractorOnboardingTests`, `OnboardingViewModelTests`, `OnboardingFlowDevTests`; the alert buttons are now tested | Covered |
| AC-4 | Yes | As before, plus `OnDiskRelaunchTests.test_SP_AC4_relaunchOnDisk_beforeOnboardingFinished_routesOnboarding` | Covered |
| AC-5 | Yes, the date now follows the locale | en_GB tables in `DayFormatterTests`, the ViewModel header tests, the locale-follows tests, and the on-disk relaunch header test | Covered. Nothing tests the production default locale (Should fix 1) |
| AC-11 | Yes | `SwiftDataSprintManagerTests` AC-11 tests; `SprintInitTests` checks back-to-back arithmetic across month, year and leap-day boundaries | Covered |
| AC-18 (copy only) | Yes | `MySprintViewModelTests` empty-state copy, title and symbol | Covered |
| AC-26 | Yes | Structural integration test | Acceptable for iteration 0 |
| AC-27 | Yes | `ServicesAndDayManagerTests.test_SP_AC27_*` | Covered |
| AC-28 | Yes (no tasks yet) | `OnDiskRelaunchTests`: a separate service, manager and interactor over one temporary file, on the same day and on a later day | Covered |
| AC-45 | First clause | Unchanged | Partly covered, as intended |
| AC-46 | Yes | Unchanged; the audit test also passes through the transition | Covered |

No in-scope AC is missing or implemented without a test.

## 2. Would the tests fail if the behavior broke?

- **The en_GB pin.** All formatter, ViewModel and on-disk header expectations pass `Fixtures.gbLocale`, so the machine locale cannot change a result.
- **Locale-follows tests** (`DayFormatterTests` otherLocale tests, `MySprintViewModelTests.test_SP_AC5_header_otherLocale_*`, `OnboardingViewModelTests.test_SP_AC1_rows_otherLocale_*`):
  - They assert that en_US and de_DE output differs from the en_GB string and still contains the day number.
  - They would fail if a fixed English table came back.
  - They do not prove that production uses the device locale (Should fix 1).
- **The AX XXXL test** (`:44-94`) asserts what it claims.
  - At XXXL the title and body push "4 weeks" off the first screen. If the button were still pinned in the bottom inset, it would be hittable before "4 weeks" was ever seen, and `:71` would fail.
  - It also checks that the button's top edge is below the last row's bottom edge (`:74`), that the button is at least 44pt, and that tapping it reaches My Sprint.
  - The 44pt row check is trivially true at XXXL because the rows wrap. The meaningful 44pt check is the standard-size test (`:116-130`), which exists. Together they cover DESIGN rule 6.
- **`startButtonNotPinnedBelowList_beforeScrolling`** (`:97-113`) returns early with no assertions when the button is off screen. That is the correct state at XXXL, so in practice the test only fails on a regression. It is acceptable, but the AX XXXL test above is the one that carries the check.
- **The accessibility audit** (`:134-146`) runs `.hitRegion`, `.sufficientElementDescription` and `.dynamicType` on S-01 and S-02. Its result depends on a real run, which I could not do.
- **Header placement** (`:200-215`):
  - It finds the header inside `collectionViews.firstMatch` (or a table).
  - It asserts the header is not inside `navigationBars["My Sprint"]` and sits below the bar.
  - It would fail if the header became a navigation subtitle.
- **Header trait** (`:218-231`): see Nit 1.
- **On-disk relaunch** (`OnDiskRelaunchTests`):
  - `SwiftDataPersistenceService(storeURL:)` (`PersistenceService.swift:27-30`, `:48-54`) opens `ModelConfiguration(url:)`. Each launch builds its own service, manager and interactor, so the two launches share only the file.
  - `test_SP_AC28_onDiskStore_isNotShared_withAnotherURL` proves the URL picks the store.
  - The later-day tests assert Day 5 of 21 (3 weeks) and the en_GB header "Day 5 of 14, last day Sat 12 Jan" over the real interactor. Either would fail if the relaunch re-derived the sprint from today.
  - Temporary directories are removed in teardown.

## Blocking

None.

## Should fix

1. **Nothing tests that production code formats dates in the device locale.**
   - Where: the defaults at `Features/Sprint/OnboardingViewModel.swift:39`, `Features/Sprint/MySprintViewModel.swift:39` and `Features/Shared/DayFormatter.swift:7,12`. The builders rely on them at `Features/Sprint/OnboardingBuilder.swift:13` and `Features/Sprint/MySprintBuilder.swift:14`.
   - Why it matters: every test passes an explicit locale. If a default changed to a fixed `en_GB`, or a builder passed `en_GB`, the original Blocking 1 would come back with every test still green.
   - Suggested test: one UI test launched with `-AppleLanguages "(en)" -AppleLocale en_US` that asserts the 2-week row label (or the S-02 header) is not the en_GB form "... Sat 12 Jan". A unit test that compares the default against `.autoupdatingCurrent` would cover only the formatter, not the builders.

## Nit

1. **The header-trait test reads a private API and may skip.**
   - Where: `ToDoSprintUITests/OnboardingAccessibilityUITests.swift:225-229`. It reads `traits` from the element snapshot through KVC and calls `XCTSkip` if the value cannot be read.
   - Judgement: acceptable. XCUITest has no public trait API, the trait is also set plainly in code (`MySprintView.swift:48`), and a skip is reported as skipped, not passed. Because it is a private API, it could start skipping silently after an Xcode update.
   - Suggestion: check the skipped count in the `verify.sh` output each iteration. If it ever skips, record in the iteration report that the header trait was verified by hand with VoiceOver.
2. **One dev test pins an exact en_US string.** `ToDoSprintTests/CalendarDayDevTests.swift:40` expects exactly "Sun, Jan 12". That depends on the system's CLDR data and could break on an OS update for reasons unrelated to app behavior. The team-owned locale tests deliberately avoid exact non-GB strings. Consider aligning this one with them.
3. **The start button is disabled while saving, which no document asks for.** `Features/Sprint/OnboardingView.swift:78` adds `.disabled(viewModel.isStarting)`. The user sees the button dim for the moment the save takes. It is a standard native guard against double taps and is consistent with the ViewModel guard at `OnboardingViewModel.swift:61`. I am noting it only because section 4 lists everything user-visible. No change needed unless the product owner objects.
4. Nit 2 from the earlier review is still open: VoiceOver focus moves to the header on every appearance (`MySprintView.swift:64`). Revisit it when the tab bar arrives.
5. The working tree has an uncommitted change to `ToDoSprint/ToDoSprint.xcodeproj/project.xcproj`. It only reorders three build-setting keys in the two test targets, with no change in value. Commit it or discard it so the reviewed HEAD matches what is built.

## 3. Behavior, copy and DESIGN.md check (passes)

- **S-01 and S-02 copy** is unchanged from the previous review and matches APP-FLOW 2.1 and SP UX 2, 3.1, 3.2 and 3.6 exactly. Tests now pin all of it.
- **New structure from the fix round:** `RootBuilder`, `OnboardingBuilder` and `MySprintBuilder`, `@State` ownership of the ViewModels, and `Sprint.init(start:length:)`. None of it changes visible behavior.
  - `MyApp` builds a fresh `RootView` on each scene body pass, but `@State(initialValue:)` keeps the first ViewModels. `RootViewModel.init` has no side effects, so the selection and the alert survive a rebuild.
  - The route cross-fade (`RootView.swift:27-29`) is unchanged.
- **DESIGN.md rules:**
  - Only native components.
  - Selection is a checkmark plus the selected trait, not colour.
  - Dynamic Type at accessibility sizes moves the button into the list and is now tested.
  - The 44pt targets are tested.
  - The VoiceOver long-date labels follow the locale.
  - The transition is an opacity fade, which suits Reduce Motion.
  - No expired wording applies in this iteration.

## 4. Behavior beyond the specs

Only the disabled button during save (Nit 3). Nothing else new is visible to the user.
