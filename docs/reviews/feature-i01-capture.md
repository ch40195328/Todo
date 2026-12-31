CHANGES REQUESTED

# Review: feature/i01-capture (iteration 1, capture)

Status: Draft

Commit reviewed: e57b6e7. Diff base: dev f841aa3. I also read the whole ToDoSprint/ToDoSprint tree and the test targets.
Checked against: docs/arch/PATTERNS.md, docs/tsd/buckets-and-tasks.md (BT TSD), docs/tsd/sprints.md (SP TSD), docs/iterations/iteration-01-scope.md.
I did not flag the known, intended gaps: undo toasts, deleting a task, mark done, sprint features and rollover.

Paths are relative to `ToDoSprint/`.

---

## Blocking

**B1. A test fails as written.** `ToDoSprintTests/Buckets/BucketNameViewModelTests.swift:288` and `:295`
The test types `"Office"` (line 288) but expects `.renameBucket(workID, " Office ")` (line 295). The ViewModel sends the name as typed, so this assertion fails. Commit e57b6e7 applied the "as typed" correction to this third test by mistake. The other two corrections in that commit, at lines 97 and 112, are right: trimming belongs to `BucketNamePolicy` in CoreInteractor and is covered by `CoreInteractorBucketNameTests`.
Fix: expect `.renameBucket(workID, "Office")`.

**B2. There are two stream combinators, and one has an ordering race.**
- `ToDoSprint/Domain/CoreInteractor/CoreInteractor+CombineLatest.swift:7-30` is a module-level free function. It updates a `Mutex` but yields outside the lock (lines 17 and 22), so the two reader tasks can yield out of order. For example, T1 builds `(A, s1)` under the lock. T2 then builds `(A, s2)` and yields it, and T1 yields `(A, s1)` last. `compactMapDistinct` keeps that stale snapshot until the next write. It is used by `CoreInteractor+BucketList.swift:7` and `CoreInteractor+MySprint.swift:7`.
- `ToDoSprint/Domain/CoreInteractor/TaskSnapshotStreams.swift:8-58` passes every value through one event stream with one consumer, so its order is correct. It is used by `+BucketDetail` and `+TaskEditor`. `mapDistinct` (line 41) also duplicates `compactMapDistinct` (`CoreInteractor+StreamMerge.swift:7`).
- SP TSD 5.1 specifies one private `+StreamMerge.swift`, "used by every snapshot stream of every TSD". PATTERNS 3 says shared orchestration goes in a private helper extension, not a free function or a feature-named enum.

Fix: keep one combine-latest built on the serialized single-consumer design, and one distinct-map (sync and async transform, optional output), both in `CoreInteractor+StreamMerge.swift`. Delete the other files. Move all four snapshot streams onto it. Add a unit test showing the last value emitted equals the latest of both sources after interleaved emissions.

---

## Should fix

**S1. A ViewModel reads the system clock.** `ToDoSprint/Features/Buckets/BucketDetailViewModel.swift:70`
`CalendarDay(date: Date(), calendar: .autoupdatingCurrent)` skips `DayManager` (PATTERNS 5: time is a parameter), and tests cannot pin it. Instead, carry `today` in `BucketDetailSnapshot`: merge `dayUpdates()` in `CoreInteractor+BucketDetail.swift`, as SP TSD 5.3 already asks of every snapshot stream, and pass it to the mapper. The architect will add `today` to BT TSD 2.

**S2. The two tracks duplicate UI rules.**
- `BucketNameError` copy: `ToDoSprint/Features/Buckets/BucketNameViewModel.swift:89-96` and `ToDoSprint/Features/Tasks/TaskEditorMessages.swift:34-43`.
- The "n of limit from limit minus 10" counter: `BucketNameViewModel.swift:43-47` and `ToDoSprint/Features/Tasks/TaskEditorViewModel+Display.swift:83-86`.

Move each into one pure helper in `Features/Shared/`, so S-09 and the inline bucket field in S-05 cannot drift apart (BT TSD 8.4: "bucketNameMessage (8.3 strings)").

**S3. File size.** `ToDoSprint/Features/Tasks/TaskEditorViewModel.swift` is 222 lines, over the 200-line guideline. Move `apply(_:)` (both overloads), `submit()` and `show(_:)` into a `TaskEditorViewModel+Loading.swift` extension.

**S4. Delete confirmation depends on task ordering.** `ToDoSprint/Features/Buckets/BucketListView.swift:42-44` and `:110-117`
The confirm button starts `Task { await viewModel.confirmDelete() }`. The dialog's binding setter starts `Task { viewModel.cancelDelete() }`. If SwiftUI calls the setter before the action, the cancel runs first, `confirmDelete()` finds `deletionPrompt == nil` (`BucketListViewModel.swift:59`), and nothing is deleted, with no message. Fix: pass the id from the presented prompt, for example `confirmDelete(prompt.bucketID)`, so ordering no longer matters. Add a ViewModel test where cancel runs before confirm.

**S5. Duplicate fakes and test support.** The project-file fix means every test folder compiles now, so consolidate into `ToDoSprintTests/Fakes/` and `Support/`, which are lead-owned per the scope:
- `FakeBucketManager` (`Buckets/Fakes/`) and `StubBucketManagerForTasks` (`Fakes/`). "Stub" also breaks PATTERNS 9, which says fakes add `Fake`.
- `FakeTaskManager` and `FakeTaskManagerForBuckets`.
- `FakeDayManager` and `FakeDayManagerWithUpdates`.
- `FakeSprintManager` and `FakeSprintManagerForLaunch`.
- `FakeClockService` and `FakeDayClockService`.
- `FakeAppLaunchInteractor` and `FakeRetryingAppLaunchInteractor`.
- A third time-change fake, `SilentTimeChangeService`, at `ToDoSprintTests/BucketsAndDayDevTests.swift:124`.
- `App/Support/Track1TestSupport.swift` and `Support/Fixtures.swift` plus `AsyncTestSupport.swift`. The comment at `Track1TestSupport.swift:5-8` is stale: it still says the folders are opaque.
- The same `DefaultBucketPolicy` table is written twice: `Buckets/DefaultBucketPolicyTableTests.swift` and `Tasks/DefaultBucketPolicyForTasksTests.swift`. Keep one; DefaultBucketPolicy is Track 1's.

**S6. CoreInteractor tests run on real Managers.** `ToDoSprintTests/Fakes/CoreInteractor+IterationZeroInit.swift:8-15`
This convenience init gives the iteration 0 CoreInteractor suites real SwiftData Managers. PATTERNS 10 says CoreInteractor tests use fakes for Managers. Move those call sites to the full init with fakes and delete the shim.

**S7. Tests missing for this iteration.**
- PATTERNS 10, View row: "create bucket" has only a developer smoke test (`ToDoSprintUITests/BucketsFlowDevTests.swift:7`, which calls itself "not the test-engineer's AC suite"). The Track 1 test merge is marked partial (e8e1637). BT TSD 11 names `BucketsUITests.test_createBucket_appearsLast` (AC-1) and `LaunchUITests.test_firstLaunch_showsInbox` (AC-17).
- Scope A3 ("never return an empty string") has no test: the invalid-day fallback at `ToDoSprint/Features/Shared/DayFormatter.swift:22-25` is never exercised.
- `SystemTimeChangeService` maps three notifications (`ToDoSprint/Data/Services/TimeChangeService.swift:18-22`) and takes a `center:` for tests (line 27), but no test posts them.

**S8. A test computes its expected value with production code.** `ToDoSprintTests/Tasks/BucketDetailViewModelTests.swift:98-105`
The expected row comes from `TaskRowDisplayMapper.display(...)`, so the test passes whatever the mapper returns. Replace it with a literal `TaskRowDisplay`, or delete it: lines 71-96 already pin the same row with literals.

**S9. A hidden default dependency.** `ToDoSprint/Data/Managers/DayManager.swift:33`
`timeChangeService: any TimeChangeService = SystemTimeChangeService()` means the iteration 0 tests (`ToDoSprintTests/Data/ServicesAndDayManagerTests.swift:36, 51, 58`) silently listen to `NotificationCenter.default`. PATTERNS 7 calls for constructor injection only: remove the default and pass a fake in those tests.

---

## Nit

- **N1.** `ToDoSprint/Domain/Policies/EffortPolicy.swift` has no production caller. `ToDoSprint/Features/Tasks/TaskTextFormat.swift:8` and `:13` re-implement `isOpenEnded`. Keep one rule, either as a computed property on `Effort` or as the Policy reached through CoreInteractor.
- **N2.** `ToDoSprint/Domain/CoreInteractor/CoreInteractor+TaskEditor.swift:56-65` checks the inline bucket name only after the draft passes. A bad title and a bad inline name therefore show one at a time; BT TSD 5.3 step 1 checks both before any write. The `try?` at lines 10 and 86 drop failures without logging (BT TSD 5.3 step 7 says "logged").
- **N3.** `ToDoSprint/Features/Tasks/TaskEditorMessages.swift:23-26`: if `.bucketRequired` is the only issue, nothing is shown and Save seems to do nothing. This can happen if the chosen bucket disappears mid-edit.
- **N4.** `ToDoSprint/Features/Tasks/TaskEditorView.swift:74-78`: return-key handling (restore the title, then save) is behaviour in the View. Make it a ViewModel intent.
- **N5.** `ToDoSprint/Features/Buckets/BucketListContentView.swift:67-81`: the highlight polling and its timing are in the View. Acceptable; consider moving them to the ViewModel.
- **N6.** Builder signatures go beyond BT TSD 7: `BucketListBuilder` adds `bucketDetail` and `taskEditor` closures, and `BucketDetailBuilder` adds `taskEditor`. The wiring itself is correct (`ToDoSprint/App/AppComposer.swift:20-41`). The architect will amend the TSD; no code change.
- **N7.** `deletionSummary` and `deleteBucket` live in `CoreInteractor+BucketList.swift:17-42`. BT TSD 5.1 puts them in a shared `+TaskCommands` because `BucketDetailInteractor` declares them too. Move them when bucket detail gets delete.
- **N8.** `+BucketList` and `+BucketDetail` do not merge `dayUpdates()` (SP TSD 5.3). You can't see this in iteration 1; it will be needed once expiry exists. S1 covers `+BucketDetail`.
- **N9.** `ToDoSprint/Features/Shared/DayFormatter.swift:18` is a static `Mutex` cache, which is static shared state. It is acceptable as a private memo in a pure formatter (scope A3). Keep it the only static of that kind.
- **N10.** `ToDoSprint/Features/App/RootView.swift:64-66`: after a successful "Try Again", the route and day loops run inside an unstructured `Task`, not the View's `.task`, so they are never cancelled with the view. This is harmless at root lifetime but worth noting.
- **N11.** The test layout does not mirror the app folders (PATTERNS 6). Policy tests sit in `Buckets/` and `Tasks/` instead of `Domain/Policies/`. `TaskEditorViewModelTests.swift` (773 lines) and `CoreInteractorTaskEditorTests.swift` (641 lines) would read better split by topic.
- **N12.** Known iteration 0 issue 6 is still open: `ToDoSprintTests/CalendarDayDevTests.swift:40` expects exactly `"Sun, Jan 12"` for en_US, which depends on the system's locale data.
- **N13.** `ToDoSprint/Data/Managers/SwiftDataBucketManager.swift:73-74`: `lastUsedBucketID()` takes the first non-nil value across rows, while `catalogState` (lines 111-118) prefers the seeded row. If there are duplicate rows, the two can disagree. Read through `catalogState` in both places.

---

## Checked and fine

1. **Builders and wiring.** Every builder takes only its feature protocol (`any …Interactor`). `RootBuilder` takes destination closures. `AppComposer` builds each child builder once from `core` and wires the cross-feature closures (bucket list to detail, name sheet and editor; detail to editor). Iteration 0 B1 is resolved. No ViewModel sees `CoreInteractor`, and no View calls below its ViewModel.
2. **Unsafe constructs.** No singletons or service locators. No force unwrap, `as!`, `try!`, `@unchecked Sendable`, `nonisolated(unsafe)`, `fatalError` or `precondition` in production code (`preconditionFailure` appears only in test fixtures). `DefaultDayManager` is Sendable through `Mutex` and immutable stored properties. No URLSession or Network import (AC-16).
3. **Manager rule.** No Manager calls another. Bucket deletion is orchestrated in `CoreInteractor+BucketList.deleteBucket`: snapshot the tasks, delete the bucket, delete the tasks, and on failure restore the bucket and rethrow (BT TSD 5.3 and 9.3). Tests cover each failure point and the retry. Creating a task with an inline bucket compensates the same way (`CoreInteractor+TaskEditor.swift:78-85`).
4. **Actors and contexts.** Both SwiftData Managers are actors that make a new `ModelContext` per call, with no `await` between a fetch and its save. A failed save rolls back and throws `saveFailed`. Records that cannot be mapped are skipped and logged. Persistence records are CloudKit-compatible.
5. **Day keys.** One `DayKey` (`ToDoSprint/Data/Persistence/DayKey.swift`) is shared by both record mappers; nothing is duplicated there. `DefaultBucketPolicy` has one implementation, used by Track 2 through CoreInteractor; only its tests are duplicated (S5).
6. **File sizes.** Every CoreInteractor extension is under 200 lines, and `CoreInteractor.swift` holds only the Managers and `init`. The one oversized file is S3.
7. **Views and ViewModels.** Views hold their ViewModels in `@State(initialValue:)` and build them through builder closures in `body`, as accepted in iteration 0. ViewModel inits do no work, and the closures are documented (scope A4).
8. **Tests.** Fakes conform to protocols only. Policy tests are table-driven. Manager tests use in-memory stores and on-disk relaunch stores. ViewModel tests pin en_GB. The project-file folder fix is in place. Apart from B1 and S8, I found no test that cannot fail: every test function asserts, and the `_ = await wait…` calls are setup waits followed by real assertions.
