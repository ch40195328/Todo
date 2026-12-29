CHANGES REQUESTED

# Review: feature/i00-onboarding-home (iteration 0: S-01 Onboarding, empty S-02 My Sprint)

Status: Draft

Diff reviewed: `7a79409..HEAD` (interface stubs to the merged developer and test-engineer branches), plus the whole `ToDoSprint/ToDoSprint` tree and the project settings.
Checked against: `docs/arch/PATTERNS.md` (sections 1 to 11), `docs/tsd/sprints.md` (SP TSD), `docs/tsd/buckets-and-tasks.md` (BT TSD) for shared types.
Tests were not run (sandbox). Verdict is from reading the code.

## Summary

The layering is sound. Every ViewModel holds only its feature protocol. CoreInteractor is the only caller of `SprintWindowPolicy`. No Manager calls another Manager. The three model kinds are kept apart, `SprintScheduleRecord` is CloudKit-compatible, and there is no `@Query`. There are no singletons, no `static shared`, no `@unchecked Sendable`, no `nonisolated(unsafe)`, and no force unwraps in production code. Every production file is under 110 lines. The tests follow PATTERNS 10 layer by layer, and the Fakes are protocol-only.

One blocking issue: composition does not follow PATTERNS 7. Every later iteration will copy this pattern (tabs, sheets, the picker, the wrap-up flow), so it is cheapest to fix now.

---

## Blocking

**B1. No feature builders; RootView depends on concrete sibling views through optional parameters (PATTERNS 7; SP TSD 7 "Builders").**
- `ToDoSprint/ToDoSprint/MyApp.swift:6-24`: the App builds the three ViewModels and then the three Views itself. PATTERNS 7 says each feature's builder takes its feature protocol and App passes CoreInteractor. SP TSD 7 names `RootBuilder(interactor: AppLaunchInteractor)`, `OnboardingBuilder(interactor: OnboardingInteractor)` and `MySprintBuilder(interactor: MySprintInteractor, ...)`. None of them exist.
- `ToDoSprint/ToDoSprint/Features/App/RootView.swift:8-15`: `RootView` stores the concrete `OnboardingView?` and `MySprintView?` types. This couples the App feature to Sprint feature types. When the tab bar, BT screens and sheets arrive, the pattern scales as "RootView takes every screen".
- `RootView.swift:11, 23, 25`: the `nil` defaults hide wiring mistakes. A missing argument shows the launch background forever, with no error and no failing test. No call site uses the defaults (the only caller is `MyApp.swift:20`).
- What is fine: the dependency rule itself holds, because each ViewModel receives `core` typed as its own protocol.
- Required: add `RootBuilder`, `OnboardingBuilder` and `MySprintBuilder` (each taking only its feature protocol and creating its own ViewModel). App passes the one `CoreInteractor` to each builder. `RootView` takes non-optional destination builders, for example `onboarding: @MainActor () -> AnyView` and `main: @MainActor () -> AnyView`, the same closure shape SP TSD 7 already uses for `MySprintBuilder`'s sheets. A preview or test can then pass a builder backed by a `Fake<Feature>Interactor` (PATTERNS 7, last bullet).

---

## Should fix

**S1. The sprint-window arithmetic is duplicated in the Data layer (question 2).**
- `ToDoSprint/ToDoSprint/Data/Persistence/SprintScheduleRecordMapper.swift:34-42` copies `SprintWindowPolicy.sprint(start:length:)` (`ToDoSprint/ToDoSprint/Domain/Policies/SprintWindowPolicy.swift:6-13`). The developer was right not to call the Policy from a Manager (PATTERNS 5). But `lastDay = start + days - 1` and `nextSprintStart = start + days` now exist in two places, and they carry the core no-gap/no-overlap invariant (AC-10, AC-11). If they ever disagree, a stored sprint reads back with a different last day than the one CoreInteractor computes.
- The root cause is SP TSD 3: "derived through `SprintWindowPolicy`" contradicts PATTERNS 5 for a Manager-side mapping. That is the TSD's fault, not the developer's.
- Direction: these two values are a structural fact of `Sprint` (like `SprintLength.days`), not a business rule. Put them on the entity: `extension Sprint { init(start: CalendarDay, length: SprintLength) }` in `Domain/Entities/Sprint.swift`, computing both. `SprintWindowPolicy.sprint(start:length:)` and the mapper both call it, and the private copy in the mapper is deleted. Policies keep the real rules (`advance`, `position`, `lengthOptions`, `firstSchedule`). No ADR is needed: it is a plain-struct entity initializer, inside PATTERNS 4. The Architect will amend SP TSD 3 and 6.1 (see "Architect follow-ups").
- Tests: keep the hand-written `Sprint(start:length:lastDay:nextSprintStart:)` values in `Fixtures` and the Policy tables as expectations. They should not be rebuilt through the new initializer.

**S2. The relaunch tests share one container, so they do not prove persistence across a relaunch (SP TSD 10, AC-28, AC-4).**
- `ToDoSprint/ToDoSprintTests/Data/SwiftDataSprintManagerTests.swift:122-140` and `ToDoSprint/ToDoSprintTests/CoreInteractor/OnboardingFlowIntegrationTests.swift:36-84` reuse the same `SwiftDataPersistenceService(inMemory: true)`, so the second manager sees the same cached `ModelContainer`. That tests a second manager, not a reopened store. SP TSD 10 asks for "relaunch on an on-disk temporary store".
- `ToDoSprint/ToDoSprint/Data/Services/PersistenceService.swift:18-26` only offers `inMemory: Bool`. Add a store-location option (for example `init(storeURL: URL?)`, with nil meaning in memory). Then add one on-disk test that builds two separate services over a temporary URL and removes the files afterwards.

**S3. The test targets do not use the app's Swift settings (PATTERNS 8). This file is outside the diff but in the tree.**
- `ToDoSprint/ToDoSprint.xcodeproj/project.xcproj:94-113, 128-146`: `ToDoSprintTests` and `ToDoSprintUITests` lack `SWIFT_TREAT_WARNINGS_AS_ERRORS` and `SWIFT_DEFAULT_ACTOR_ISOLATION` (the app target has both at lines 72 and 75).
- They also inherit `IPHONEOS_DEPLOYMENT_TARGET = 27.3` from the project level (line 203), while the app targets 26.0 (line 60). The suites cannot run on an iOS 26 simulator, which is the minimum the product supports.
- Set the test targets to 26.0, warnings as errors, and the same default isolation.

---

## Nit

- `ToDoSprint/ToDoSprint/Domain/CoreInteractor/CoreInteractor+StreamMerge.swift:4`: `compactMapDistinct` is an internal extension on `AsyncStream`, visible to Managers and Views. SP TSD 5.1 describes `+StreamMerge` as a private CoreInteractor helper. Consider a `fileprivate`/namespaced helper, or at least a doc line saying only CoreInteractor uses it.
- `ToDoSprint/ToDoSprint/Features/Sprint/OnboardingView.swift:90`: bare `Task { }`. Everywhere else the code uses `_Concurrency.Task` because the domain `Task` entity arrives with BT. This line will stop compiling then.
- `ToDoSprint/ToDoSprint/Features/Sprint/OnboardingView.swift:70-78`: the start button is not disabled while `viewModel.isStarting`. The ViewModel guard (`OnboardingViewModel.swift:57`) prevents a double start, but the button gives no feedback.
- `ToDoSprint/ToDoSprint/Features/Sprint/OnboardingViewModel.swift:29`: `var alert` is publicly settable. Make it `private(set)` (the View already uses `dismissAlert()`).
- `ToDoSprint/ToDoSprint/Features/App/RootViewModel.swift:25-29`: a failed `prepareForLaunch()` is swallowed and the route stays `.launching` with no retry. This is an accepted iteration-0 subset, but track it against AC-66 (`.loadFailed`, `launchAlert`, `retryLaunch`).
- `ToDoSprint/ToDoSprint/Domain/CoreInteractor/CoreInteractor+MySprint.swift:6-17`: no snapshot gating (`evaluatedThrough >= today`, SP TSD 5.4) and no `dayUpdates()` merge. This is correct while no day evaluation exists, but it must land in the same iteration as `+DayEvaluation`. Without gating, a later launch shows an ended sprint clamped to "Day 14 of 14".
- `ToDoSprint/ToDoSprint/Data/Managers/SprintManager.swift:47`: duplicate records are read correctly (earliest wins, line 89) but never cleaned "on the next write" (SP TSD 3). The AC-11 row test `test_duplicateRecords_earliestWins` is also missing.
- `ToDoSprint/ToDoSprint/Data/Persistence/SprintScheduleRecordMapper.swift`: this is Manager mapping code (PATTERNS 2) placed in `Data/Persistence/`. `Data/Managers/` would be a better home. Same for `DayKey.swift`.
- `ToDoSprint/ToDoSprint/Data/Managers/SprintManager.swift:53, 72`: logs `error.localizedDescription` with `privacy: .public`. Harmless today, but use `.private` by default once task titles can appear in errors.
- `ToDoSprint/ToDoSprintTests/CalendarDayDevTests.swift`, `ToDoSprint/ToDoSprintTests/SprintManagerDevTests.swift`, `ToDoSprint/ToDoSprintUITests/OnboardingFlowDevTests.swift`: the developer's tests sit at the test-target root, not in the mirrored folders (PATTERNS 6), and overlap the test-engineer suites (`CalendarDayTests`, `SwiftDataSprintManagerTests`, `OnboardingUITests`). Move them into `Domain/`, `Data/` and the UI folder, or let QA fold them into the AC suites. Do not just delete them (PATTERNS 10).
- `ToDoSprint/ToDoSprintTests/CoreInteractor/CoreInteractorAppLaunchTests.swift:51`: `test_SP_AC11_appRoute_dropsEqualConsecutiveRoutes` tests the stream contract, not AC-11 ("exactly one active sprint"). Rename it without the AC tag.
- Test names differ from the SP TSD 11 table (for example AC-4 `test_relaunchBeforeOnboarding_routesOnboarding` vs `test_SP_AC4_relaunchBeforeOnboardingFinished_showsOnboardingAgain`). The Architect will align the table to the `test_SP_ACn_...` convention. No code change.
- `ToDoSprint/ToDoSprintUITests/OnboardingUITests.swift:13-17`: there is no fixed-clock launch argument (SP TSD 10). The prefix match "Day 1 of 14, last day" makes the test date-independent, which is enough for iteration 0. It is needed once a UI test asserts a date.
- `ToDoSprint/ToDoSprintTests/Support/Fixtures.swift:67, 77` and `ToDoSprint/ToDoSprintTests/Domain/CalendarDayTests.swift:136`: `TimeZone(identifier:)!`. Tests only, but `Fixtures` already uses `preconditionFailure` with a message elsewhere. Do the same here.
- XCTest and Swift Testing are mixed (`CalendarDayDevTests`, `SprintManagerDevTests` use `Testing`). Pick one per target.

---

## Answers to the specific questions

1. **RootView optional parameters and the App building feature views.** Not consistent with PATTERNS 7 or SP TSD 7. The dependency rule holds (each ViewModel sees only its protocol), but there are no builders, RootView depends on concrete Sprint-feature View types, and the nil defaults hide wiring errors. See B1.

2. **The Manager maps `lastDay`/`nextSprintStart` with its own arithmetic.** Not calling the Policy is correct (PATTERNS 5), but keeping a second copy of the rule is not. Move the derivation onto the `Sprint` entity (`init(start:length:)`), used by both the Policy and the mapper. The SP TSD 3 wording was wrong and will be amended. See S1.

3. **A plain actor with a new ModelContext per call instead of `@ModelActor`.** This is correct under Swift 6 strict concurrency and acceptable.
   - Every `ModelContext` and every `@Model` instance is created, used and discarded inside one synchronous, actor-isolated region (`SprintManager.swift:25-28, 41-58, 92-101`). None crosses an isolation boundary, and only `Sendable` domain structs leave the actor.
   - The actor is a serial executor, which gives the same guarantee `@ModelActor`'s `DefaultSerialModelExecutor` gives.
   - `@ModelActor` needs a `ModelContainer` at init, which conflicts with the lazy, retryable open of BT TSD 5.6. The plain actor avoids a nested store just to satisfy that.
   - The `scheduleUpdates()` registration/termination race is handled: `onTermination` cancels the registration task before scheduling `unregister`, and `register` checks cancellation.
   - Two things to keep: (a) never put an `await` between `makeContext()` and `save()`, so a future compare-and-set (`replaceSchedule`) stays atomic; the comment at line 15 should say this explicitly. (b) The Architect will update SP TSD 4.3 and BT TSD 4 (line 293) to describe this shape.

4. **Layer skipping, singletons, force unwraps, unchecked Sendable, warnings.**
   - None found in production code. `AppComposer` is a stateless `enum` with a factory, not a singleton.
   - `SwiftDataPersistenceService`, `SystemClockService` and `DefaultDayManager` are `final` classes with only immutable `Sendable` storage (`Mutex` for the cache), so their `Sendable` conformance is checked.
   - Warnings-as-errors is on for the app only. See S3.

5. **File size and structure.** All production files are 8 to 106 lines, and CoreInteractor.swift holds only managers and init (PATTERNS 3). Folder placement nits are listed above. `OnboardingViewModelTests.swift` is 231 lines, which is fine for a test file.

6. **Tests.**
   - They follow PATTERNS 10: table-driven Policy and entity tests; CoreInteractor tests with `FakeSprintManager`/`FakeDayManager`; ViewModel tests with `Fake<Feature>Interactor` only; Manager integration tests on in-memory SwiftData; one XCUITest for "start sprint".
   - The Fakes conform to the protocol only and contain no production logic. `FakeSprintManager` reimplements only the protocol's insert-if-absent and stream contract.
   - No test copies production logic to compute an expectation. `Fixtures` writes every `Sprint` by hand, and the ViewModel tests use literal strings rather than `DayFormatter`.
   - Gaps: S2 (real relaunch), the duplicate-record test, and dev-test placement.

---

## Architect follow-ups (documents, not code)

- SP TSD 3: replace "derived through `SprintWindowPolicy`" with derivation by the `Sprint` entity initializer. Add the initializer to SP TSD 2 and BT TSD 2. Make SP TSD 6.1 `sprint(start:length:)` delegate to it.
- SP TSD 4.3 and BT TSD 4 (line 293): describe the Managers as plain actors that create one `ModelContext` per call from `PersistenceService.container()`, with no `await` between fetch and save.
- SP TSD 11: align test names with the `test_SP_ACn_...` convention in use.
- No ADR is required by this review (PATTERNS 11: no new dependency, no Manager-to-Manager call, no model-kind change, no ViewModel depending on anything but its protocol).
