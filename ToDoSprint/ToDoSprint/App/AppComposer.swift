import SwiftUI

/// The composition root: builds Services, then Managers, then one CoreInteractor. PATTERNS 7.
/// No singletons, no static shared state. Tests and previews build their own graphs.
@MainActor
enum AppComposer {
    static func makeCoreInteractor(inMemory: Bool) -> CoreInteractor {
        let persistence = SwiftDataPersistenceService(inMemory: inMemory)
        let clock = SystemClockService()
        return CoreInteractor(
            sprintManager: SwiftDataSprintManager(persistence: persistence),
            bucketManager: SwiftDataBucketManager(persistence: persistence),
            taskManager: SwiftDataTaskManager(persistence: persistence),
            dayManager: DefaultDayManager(clock: clock, timeChangeService: SystemTimeChangeService())
        )
    }

    /// Builds every feature builder from `core` and wires the cross-screen closures (PATTERNS 7).
    /// The closures run inside `body`; they only build Views.
    static func makeRootBuilder(core: CoreInteractor) -> RootBuilder {
        let onboarding = OnboardingBuilder(interactor: core)
        let mySprint = MySprintBuilder(interactor: core)
        let taskEditor = TaskEditorBuilder(interactor: core)
        let bucketName = BucketNameBuilder(interactor: core)
        let bucketDetail = BucketDetailBuilder(
            interactor: core,
            taskEditor: { launch in AnyView(taskEditor.build(launch: launch)) }
        )
        let bucketList = BucketListBuilder(
            interactor: core,
            bucketDetail: { bucketID in AnyView(bucketDetail.build(bucketID: bucketID)) },
            bucketName: { mode, onFinished in AnyView(bucketName.build(mode: mode, onFinished: onFinished)) },
            taskEditor: { launch in AnyView(taskEditor.build(launch: launch)) }
        )
        return RootBuilder(
            interactor: core,
            onboarding: { AnyView(onboarding.build()) },
            mySprint: { AnyView(mySprint.build()) },
            myBuckets: { AnyView(bucketList.build()) }
        )
    }
}
