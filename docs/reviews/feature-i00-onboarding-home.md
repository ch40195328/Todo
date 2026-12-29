CHANGES REQUESTED

# Re-review: feature/i00-onboarding-home (iteration 0, after the fix round)

Status: Draft

Diff reviewed: `git diff main...HEAD` at `f1cfd44`, focused on the fix round `366618d..f1cfd44` (merges of `feature/i00-fix-impl` and `feature/i00-fix-tests`).
Checked against: `docs/arch/PATTERNS.md` (sections 1 to 11) and `docs/tsd/sprints.md` (SP TSD 3, 6.1, 7, 8, 10, 11).
Tests were not run (sandbox). This verdict comes from reading the code.

## Summary

The fix round fixed most of what the last review asked for. S1, S2 and S3 are resolved, and so are five of the earlier nits. RootView no longer has nil defaults and no longer refers to Sprint-feature View types.

B1 is only partly resolved. `RootBuilder` takes the Onboarding and My Sprint interactors and builds the Sprint feature builders itself. So the App feature's builder takes three protocols instead of its own one, and composition sits in `Features/App/` instead of `App/`. The last review called this pattern "RootView takes every screen". It has now moved to "RootBuilder takes every interactor", and the tab bar, BT screens and wrap-up flow will copy it. The fix is small.

## Status of earlier findings

| Finding | Status |
|---|---|
| B1 No feature builders; RootView optional concrete views | **Partly resolved.** The three builders exist, `OnboardingBuilder` and `MySprintBuilder` take only their protocol, and `RootView` takes non-optional `@MainActor () -> AnyView` closures. Still open: `RootBuilder` takes other features' protocols (see B1 below). |
| S1 Duplicated sprint date arithmetic | **Resolved.** `Sprint.init(start:length:)` (`Domain/Entities/Sprint.swift:36-46`) is the only copy. `SprintWindowPolicy.sprint(start:length:)` (`SprintWindowPolicy.swift:6-8`) and `SprintScheduleRecordMapper` (`SprintScheduleRecordMapper.swift:17`) both call it, and the private copy is deleted. `SprintInitTests` uses hand-written days across month, year, leap-day and 2100 boundaries. `Fixtures` and the Policy tables still write `Sprint` by hand, as asked. |
| S2 Relaunch tests did not prove a relaunch | **Resolved.** `SwiftDataPersistenceService.init(storeURL:)` (`PersistenceService.swift:26-29, 48-54`) opens a file store. `OnDiskRelaunchTests` builds a new service, manager and `CoreInteractor` over the same temporary file for each launch (`OnDiskRelaunchTests.swift:27-42`). It covers the same day, a later day (Day 5 of 21), the S-02 header through the real interactor, AC-4 before onboarding, and URL isolation. The temporary directory, including the `-wal`/`-shm` files, is removed in a teardown block (lines 16-24). The in-memory integration test now says that it shares one container (`OnboardingFlowIntegrationTests.swift:40-41`). |
| S3 Test target settings | **Resolved in HEAD.** Both test targets set `IPHONEOS_DEPLOYMENT_TARGET = 26.0`, `SWIFT_TREAT_WARNINGS_AS_ERRORS = YES` and `SWIFT_DEFAULT_ACTOR_ISOLATION = nonisolated`, the same as the app (`project.xcproj:100, 107, 110` and `136, 143, 146`; app `60, 72, 75`). |
| Nit `_Concurrency.Task` in OnboardingView | Resolved (`OnboardingView.swift:92`). |
| Nit start button not disabled while starting | Resolved (`OnboardingView.swift:78`). |
| Nit `alert` publicly settable | Resolved (`OnboardingViewModel.swift:29`). |
| Nit AC-11 tag on the route de-duplication test | Resolved (`CoreInteractorAppLaunchTests.swift:51`). |
| Nit `TimeZone(identifier:)!` in tests | Resolved (`Fixtures.swift:80-85`; `CalendarDayDevTests` uses `#require`). |
| Other earlier nits | Still open, listed under Nit below. |

---

## Blocking

**B1 (remaining). `RootBuilder` takes other features' protocols and composes their builders (PATTERNS 7, PATTERNS 6, SP TSD 7).**
- `ToDoSprint/ToDoSprint/Features/App/RootBuilder.swift:11-19`: `init(interactor:onboardingInteractor:mySprintInteractor:)` takes `OnboardingInteractor` and `MySprintInteractor`. Lines 17-18 build `OnboardingBuilder` and `MySprintBuilder` inside the App feature. PATTERNS 7 says each feature's builder takes its own feature protocol, and SP TSD 7 says `RootBuilder(interactor: AppLaunchInteractor)`. The last review required "App passes the one `CoreInteractor` to each builder". Instead, App passes it to `RootBuilder` three times (`ToDoSprint/ToDoSprint/MyApp.swift:12`).
- Why it matters: every new destination (tabs, My Buckets, Settings, the picker, wrap-up) will add one more interactor parameter to `RootBuilder`. The App feature would then depend on every feature's builder type. That is the same scaling problem B1 was raised for. It also puts composition outside `App/` (PATTERNS 6: "App/ entry point, composition root").
- Required: `RootBuilder(interactor: any AppLaunchInteractor, onboarding: @escaping @MainActor () -> AnyView, mySprint: @escaping @MainActor () -> AnyView)`, the same closure shape `MySprintBuilder` will use for its sheets (SP TSD 7). `MyApp` (or `AppComposer`) builds `OnboardingBuilder(interactor: core)` and `MySprintBuilder(interactor: core)` and passes `{ AnyView(onboardingBuilder.build()) }` and `{ AnyView(mySprintBuilder.build()) }`. `RootView` itself is already correct.
- Architect follow-up: SP TSD 7 will spell out the destination closures on `RootBuilder`. The current one-parameter signature cannot supply the destinations, and that gap is what led to this shape.

---

## Should fix

**S1. Builder closures run in `body`, and Views keep the first ViewModel in `@State` (the "Views holding ViewModels via @State built by builders" check).**
- `ToDoSprint/ToDoSprint/Features/App/RootView.swift:27, 29`: `onboarding()` and `mySprint()` run on every `RootView.body` evaluation. Each call runs `OnboardingBuilder.build()` / `MySprintBuilder.build()` and creates a new ViewModel. `OnboardingView.swift:7, 12` and `MySprintView.swift:6, 9` store it with `State(initialValue:)`, so SwiftUI keeps the first instance and silently drops every later one. The same applies to `RootViewModel` each time `MyApp.body` (`MyApp.swift:17`) is evaluated.
- Today this is correct and cheap: all three ViewModel `init`s only store references (`RootViewModel.swift:18-20`, `OnboardingViewModel.swift:39-42`, `MySprintViewModel.swift:39-42`), and all work starts in `.task`. It becomes a bug as soon as a ViewModel `init` subscribes, starts a `Task`, or reads the interactor. It also becomes a bug if a builder passes per-call inputs to a View whose identity stays the same: the new inputs are ignored.
- Ask: write the invariant down where the next developer will see it. Put it in the builder doc comments, and the Architect will add it to SP TSD 7: "a ViewModel `init` stores its dependencies only and does no work; work starts in `.task`; a builder called again for the same View identity has no effect". No code restructuring is needed now.

---

## Nit

- `ToDoSprint/ToDoSprint/Features/Shared/DayFormatter.swift:21-23`: the setters run in the order `calendar`, `timeZone`, `locale`. On Apple platforms, setting `locale` on a `DateFormatter` can reset `calendar` to the locale's default calendar, which would undo the forced Gregorian calendar. Set `locale` first, then `calendar` and `timeZone`. For Gregorian-default locales the output is the same either way. Otherwise the formatter is correct: a civil day at noon in a UTC Gregorian calendar, formatted in UTC, cannot shift a day, and the `EEE d MMM` / `EEEE d MMMM` templates give "Sat 12 Jan" / "Saturday 12 January" in en_GB.
- `DayFormatter.swift:19`: an invalid `CalendarDay` formats as `""` with no signal. Prefer `assertionFailure` plus `""`, so a bad day shows up in debug builds.
- `DayFormatter.swift:20`: a new `DateFormatter` is created on every call (8 per onboarding day change). This is fine at this size. Cache one per (locale, template) if the BT task rows start formatting deadlines per row.
- Locale vs copy: the dates follow the device locale, but the words around them are fixed English, so de_DE shows "Day 5 of 14, last day Sa., 12. Jan.". This follows the APP-FLOW decision ("dates use the device locale's format"). I will raise one question with the product owner: in an English-only V1, should dates follow the region format with English names? No code change until that is decided.
- SP TSD 8 still describes `DayFormatter` as fixed "Sat 12 Jan". The Architect will amend it to "device locale; tests pin en_GB".
- The working tree has an uncommitted `project.xcproj` change (`git diff`). It only reorders the same keys alphabetically, probably Xcode re-sorting. Commit it or discard it so the next diff stays clean.
- `ToDoSprint/ToDoSprint.xcodeproj/project.xcproj:209`: the project-level `IPHONEOS_DEPLOYMENT_TARGET` is still `27.3`. Every target overrides it, but a new target (a widget or a package test target) would inherit 27.3. Set the project level to 26.0.
- `ToDoSprint/ToDoSprintUITests/OnboardingAccessibilityUITests.swift:225-229`: reads `traits` from the element snapshot through KVC and calls `XCTSkip` when that fails. A skip can hide a missing header trait. Keep the test, but also check that the trait is set (`MySprintView.swift:47`) in a cheaper way, or add a comment in the TSD 11 row saying the AC-5 header trait may be unverified on some Xcode versions.
- `OnDiskRelaunchTests.swift:170`: the AC-4 test calls the helper `relaunch(...)` for the first launch. Rename the helper to `launch(...)` for readability.
- Still open from the last review (unchanged):
  - `Domain/CoreInteractor/CoreInteractor+StreamMerge.swift:4`: `compactMapDistinct` is an internal `AsyncStream` extension.
  - `Features/App/RootViewModel.swift:25-29`: a launch failure is swallowed. Track this against AC-66.
  - `Domain/CoreInteractor/CoreInteractor+MySprint.swift`: no `evaluatedThrough` gating. It must land with `+DayEvaluation`.
  - `Data/Managers/SprintManager.swift:47`: duplicate records are not cleaned up, and the `test_duplicateRecords_earliestWins` test is still missing.
  - `SprintScheduleRecordMapper.swift` and `DayKey.swift` are in `Data/Persistence/`, not `Data/Managers/`.
  - `SprintManager.swift:53, 72`: logs use `privacy: .public`.
  - The dev tests are still at the test-target root and still use Swift Testing alongside XCTest (`ToDoSprintTests/CalendarDayDevTests.swift`, `ToDoSprintTests/SprintManagerDevTests.swift`, `ToDoSprintUITests/OnboardingFlowDevTests.swift`).
  - There is no fixed-clock UI launch argument.

---

## New-issue sweep (fix round)

- Layer skipping: none. The builders take protocols only. `RootView` sees only closures and its ViewModel. No ViewModel sees `CoreInteractor`. Only CoreInteractor calls `SprintWindowPolicy`. The mapper calls an entity initializer, not a Policy.
- Singletons and static shared state: none. `AppComposer` is still a stateless factory. `SprintLength.default` is a constant value.
- Force unwraps: none in production code. The test force unwraps were removed.
- `@unchecked Sendable` / `nonisolated(unsafe)`: none. `SwiftDataPersistenceService` gained only `let storeURL: URL?` (Sendable), so its conformance is still checked.
- File size: the largest production file is about 106 lines. The new builders are 15 to 30 lines. The largest test file is `OnboardingViewModelTests.swift` at 302 lines, which is acceptable for a table-heavy ViewModel suite.
- `@State` ViewModels built by builders: see S1.
- DayFormatter correctness: see the first three nits. The en_GB output matches SP UX copy, and the locale-follows tests compare against the en_GB strings instead of hard-coding system output, which is the right choice.

## Architect follow-ups (documents, not code)

- SP TSD 7: give `RootBuilder` the destination closures (`onboarding:`, `mySprint:`) and state the ViewModel-init invariant from S1.
- SP TSD 8: `DayFormatter` follows the device locale; tests pin en_GB.
- Product owner question (one): should date names follow the device language or stay English in V1?
- Carried over from the last review: SP TSD 3/2 and BT TSD 2 for `Sprint.init(start:length:)`, SP TSD 4.3 and BT TSD 4 for the plain-actor Managers, SP TSD 11 test names (now including `OnDiskRelaunchTests` and `SprintInitTests`).
- No ADR is required (PATTERNS 11).
