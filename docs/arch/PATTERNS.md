# PATTERNS.md — TodoSprint

Status: Draft

Platform: iOS 26 minimum · Swift 6 language mode · strict concurrency complete · local-only SwiftData

## 1. Layers and dependency rule

View → ViewModel → (Feature)Interactor protocol → CoreInteractor → Manager → Service

- Each layer depends only on the layer below, through a protocol.
- ViewModels never see `CoreInteractor`. They only know their own feature protocol.
- Nothing points upward. Results flow back via return values, async/await, or AsyncSequence.
- Domain entities and Policies are framework-free and usable from CoreInteractor down.

## 2. Layer responsibilities

| Layer | Owns | Must not |
|---|---|---|
| View | Layout, bindings, forwarding user events to its ViewModel | Business logic, formatting rules, any call below the ViewModel |
| ViewModel | Screen state as display models, mapping domain → display, UI-level validation | Business rules, knowing about managers or other screens |
| Feature interactor protocol | Exactly the methods/properties one screen needs (BucketListInteractor, SprintBoardInteractor) | Exposing anything the screen doesn't use |
| CoreInteractor | Holds all Managers. Implements every feature protocol in a per-feature extension. Orchestrates managers, applies Policies | UI types, SwiftData types, direct framework calls |
| Manager | Data and state for one area: TaskManager, BucketManager, SprintManager. Maps persistence ↔ domain | Calling other Managers |
| Service | Thin framework/IO wrappers injected into Managers: PersistenceService, ClockService | Any app logic |

## 3. Interactor shape

```swift
// Features/Buckets/BucketListInteractor.swift
protocol BucketListInteractor {
    func buckets() async throws -> [Bucket]
    func createBucket(name: String, isEndless: Bool) async throws -> Bucket
}

// Domain/CoreInteractor/CoreInteractor.swift
@MainActor
final class CoreInteractor {
    let taskManager: TaskManager
    let bucketManager: BucketManager
    let sprintManager: SprintManager
    // injected via init
}

// Domain/CoreInteractor/CoreInteractor+BucketList.swift
extension CoreInteractor: BucketListInteractor { /* ... */ }

// Features/Buckets/BucketListViewModel.swift
@MainActor @Observable
final class BucketListViewModel {
    private let interactor: BucketListInteractor
    init(interactor: BucketListInteractor) { self.interactor = interactor }
}
```

Rules:
- One feature protocol per screen (or tightly coupled screen group). Names end in `Interactor`.
- Feature protocol lives in Features/<Feature>/. Conformance lives in CoreInteractor+<Feature>.swift.
- CoreInteractor.swift holds stored managers and init only. All behavior lives in feature extensions.
- Shared orchestration goes in a private helper extension, not in a Manager.
- Review flag: any business logic in CoreInteractor.swift, or any extension over ~200 lines.

## 4. Models — three kinds, never mixed

- Display models (ViewModel layer): structs shaped for one screen, strings pre-formatted.
- Domain entities (Domain/Entities): plain Swift structs — Task, Bucket, Sprint, Effort. No framework imports. Feature protocols use only these.
- Persistence models (Data/Persistence): SwiftData @Model classes. Visible only to Managers and Services.
- No @Query in Views.
- Persistence models stay CloudKit-compatible even though sync is V2: all properties optional or defaulted, no @Attribute(.unique), all relationships optional.

## 5. Policies (pure business rules)

- Domain/Policies/: stateless, deterministic, framework-free. SprintWindowPolicy, NinetyPercentPolicy, ExpiryPolicy, EffortPolicy (1 ≈ 1 hour).
- Time is always a parameter (now: Date). Policies never read the clock.
- Only CoreInteractor calls Policies.
- V1 suggestions, including the 90% prompt, are in-app only, produced by Policies and surfaced via CoreInteractor so V2 notifications can reuse them.

## 6. Folder layout

```
App/                          entry point, composition root
Features/
  Buckets/  Tasks/  Sprint/  Suggestions/
Domain/
  Entities/  Policies/  CoreInteractor/
Data/
  Managers/  Services/  Persistence/
Tests/                        mirrors the above; Fakes/
```

## 7. Dependency injection

- Constructor injection only. No singletons, no static shared, no service locators.
- Composition root in App/ builds Services → Managers → one CoreInteractor.
- Each feature's builder takes its feature protocol; App passes CoreInteractor.
- Previews and tests pass a fake conforming to the feature protocol only.

## 8. Concurrency

- ViewModels and CoreInteractor are @MainActor.
- Managers and Services are Sendable, async where they do IO.
- Warnings treated as errors.

## 9. Naming

- …View, …ViewModel, …Interactor (feature protocols), CoreInteractor, …Manager, …Service, …Policy.
- Protocols take the plain name (TaskManager). Implementations add technology (SwiftDataTaskManager). Fakes add Fake (FakeBucketListInteractor).
- No abbreviations in type names.

## 10. Testing per layer

| Layer | Test type | Fakes for |
|---|---|---|
| Policy | Unit, table-driven | — |
| CoreInteractor feature extension | Unit | Managers |
| ViewModel | Unit | Its feature protocol |
| Manager | Integration, in-memory SwiftData | Services as needed |
| View | XCUITest: create bucket, add task with effort, start sprint | — |

A feature is done when QA's tests pass. Tests are never deleted or weakened to go green.

## 11. ADR required for

- A ViewModel depending on anything other than its feature protocol
- A Manager calling another Manager
- A new third-party dependency
- Changing model kinds or adding sync

## Deferred to V2
- SyncManager, CloudSyncService (CloudKit)
- NotificationManager, LocalNotificationService

## Decisions
- Minimum iOS 26 — decided 2026-12-28
- Sync deferred to V2 — decided 2026-12-28
- Notifications deferred to V2 — decided 2026-12-28
