# Iteration 0: onboarding and home screen

Branch: `feature/i00-onboarding-home` (stubs `7a79409`, fix round merged `f1cfd44`). Merged into `dev` as `1a368ac`.
Process: interface stubs by the lead; tests by `test-engineer`, code by `developer`, in parallel; architect and flow review; one fix round.

## What it is
A small app that works through every layer: first launch shows onboarding (S-01: sprint length 1 to 4 weeks, 2 preselected, "Start my first sprint"), then the home screen (S-02 My Sprint, empty state with the header "Day N of M, last day ..."). The choice is saved with SwiftData; relaunching goes straight to the home screen. No tab bar, no tasks, no buckets yet.

## Size
- 40 production files, about 1,280 lines (largest about 110 lines).
- 28 test files, 117 test functions (unit, integration with in-memory and on-disk SwiftData, UI).

## Layers (PATTERNS section 1)
- View: `RootView`, `OnboardingView`, `OnboardingLengthRow`, `MySprintView`.
- Builders: `RootBuilder`, `OnboardingBuilder`, `MySprintBuilder`.
- ViewModel: `RootViewModel`, `OnboardingViewModel`, `MySprintViewModel`, plus display mappers and copy.
- Feature protocols: `AppLaunchInteractor`, `OnboardingInteractor`, `MySprintInteractor`.
- CoreInteractor: stored `sprintManager` and `dayManager`; extensions `+AppLaunch`, `+Onboarding`, `+MySprint`, `+StreamMerge`.
- Manager: `SwiftDataSprintManager` (actor), `DefaultDayManager`.
- Service: `SwiftDataPersistenceService` (lazy, cached, in memory or file URL), `SystemClockService`.
- Domain: `CalendarDay`, `SprintLength`, `Sprint` (with `init(start:length:)`), `SprintSchedule`, `SprintPosition`, snapshots, `SprintWindowPolicy`.
- App: `AppComposer` (composition root), `MyApp`. Launch argument `-ui-testing` uses an in-memory store.

## How to run
Open `ToDoSprint/ToDoSprint.xcodeproj` on branch `dev`, pick iPhone 17, run. To run tests: `scripts/verify.sh`, or Cmd-U in Xcode.

## Try
1. First launch: onboarding with 2 weeks checked; tap another length, then "Start my first sprint".
2. My Sprint shows "Day 1 of N, last day ..." and "Nothing in this sprint yet".
3. Quit and relaunch: straight to My Sprint.
4. Set the text size to the largest accessibility size: the Start button moves to the end of the scroll content.
5. Change the device region: the dates follow the device locale (this simulator showed "Mon, 4 Jan").

## ACs (docs/fsd/sprints.md)
Covered with tests: AC-1, AC-2, AC-3, AC-4, AC-5, AC-11, AC-18 (copy only), AC-26, AC-27, AC-28, AC-45 (header part), AC-46.
Not covered, deliberately: AC-10 and the rest of AC-45 (rollover), AC-18 buttons, AC-66 (launch alert), midnight and clock handling.

## Review results
- Architect, final: CHANGES REQUESTED, one Blocking (B1 below). See `docs/reviews/feature-i00-onboarding-home.md`.
- Flow, final: APPROVE. See `docs/reviews/feature-i00-onboarding-home-flow.md`.
- The owner chose to merge with B1 open.

## Known issues, to fix first in iteration 1
1. **B1, `RootBuilder` composes feature builders.** It takes three feature protocols and builds the two Sprint builders itself. Required: `RootBuilder(interactor:onboarding:mySprint:)` with destination closures; `MyApp` or `AppComposer` builds the child builders from `core`.
2. A UI test with `-AppleLocale en_US` proving production code follows the device locale (all tests pin en_GB).
3. `DayFormatter`: set `locale` before `calendar`; do not return `""` for an invalid day; reuse the `DateFormatter`.
4. Builder closures run inside `RootView.body`: document that they must not do real work (SwiftUI discards extra ViewModels).
5. Project-level deployment target is still 27.3 (the targets use 26.0).
6. One test expects exactly "Sun, Jan 12" for en_US; it depends on system locale data.

## Deviations from the TSD
- `SwiftDataSprintManager` is a plain actor with a new `ModelContext` per call, not `@ModelActor` (the lazy, retryable store open needs it). Architect: acceptable.
- The Manager no longer calls the Policy; the date arithmetic lives once on `Sprint.init(start:length:)`. The TSD wording was wrong; the architect will amend SP TSD 2, 3, 6.1 and BT TSD 2.
- Views hold their ViewModels in `@State`, created by builder closures.

## Things to know
- Tests have NOT been run by the lead: the agent sandbox blocks the simulator's test service. Run `scripts/verify.sh` outside it and check the skipped count (the header-trait test reads a private property and may skip).
- The macro plugin sometimes fails inside the agent sandbox ("swift-plugin-server produced malformed response"); a rerun passes. `scripts/verify.sh --build-only` compiles app and tests.
- Verified by the lead: the app builds and launches on the iPhone 17 simulator and shows onboarding. The tap through to My Sprint was not checked.
- Xcode edited `project.xcproj` (opaque folders for the test subfolders); committed as it was.
