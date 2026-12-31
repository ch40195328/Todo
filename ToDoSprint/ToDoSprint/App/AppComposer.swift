import SwiftUI

/// The composition root: builds Services, then Managers, then one CoreInteractor. PATTERNS 7.
/// No singletons, no static shared state. Tests and previews build their own graphs.
@MainActor
enum AppComposer {
    /// `clock` is the system clock in the app; UI tests may pass a `FixedClockService` (`-ui-testing-today`).
    static func makeCoreInteractor(inMemory: Bool, clock: any ClockService = SystemClockService()) -> CoreInteractor {
        let persistence = SwiftDataPersistenceService(inMemory: inMemory)
        return CoreInteractor(
            sprintManager: SwiftDataSprintManager(persistence: persistence),
            bucketManager: SwiftDataBucketManager(persistence: persistence),
            taskManager: SwiftDataTaskManager(persistence: persistence),
            transientBarManager: DefaultTransientBarManager(
                clock: clock,
                accessibility: SystemAccessibilityService()
            ),
            dayManager: DefaultDayManager(clock: clock, timeChangeService: SystemTimeChangeService())
        )
    }

    /// Builds every feature builder from `core` and wires the cross-screen closures (PATTERNS 7).
    /// The closures run inside `body`; they only build Views.
    static func makeRootBuilder(core: CoreInteractor) -> RootBuilder {
        let onboarding = OnboardingBuilder(interactor: core)
        let extend = ExtendBuilder(interactor: core)
        let taskEditor = TaskEditorBuilder(
            interactor: core,
            extendBuilder: { taskID, host in AnyView(extend.build(taskID: taskID, host: host)) }
        )
        let expiredList = ExpiredListBuilder(
            interactor: core,
            extendBuilder: { taskID, host in AnyView(extend.build(taskID: taskID, host: host)) },
            detailsBuilder: { taskID in AnyView(taskEditor.build(launch: TaskEditorLaunch(mode: .expired(taskID)))) }
        )
        let addTasksPicker = AddTasksPickerBuilder(interactor: core)
        let transientBars = TransientBarsBuilder(interactor: core)
        let mySprint = MySprintBuilder(
            interactor: core,
            taskEditor: { launch in AnyView(taskEditor.build(launch: launch)) },
            addTasks: { AnyView(addTasksPicker.build()) },
            wrapUp: { launch, dismissSheet in
                AnyView(WrapUpFlowBuilder(
                    interactor: core,
                    launch: launch,
                    stepBuilder: { step, actions in
                        makeWrapUpStep(step, launch: launch, actions: actions, core: core, picker: addTasksPicker)
                    },
                    dismissSheet: dismissSheet
                ).build())
            }
        )
        let bucketName = BucketNameBuilder(interactor: core)
        let bucketDetail = BucketDetailBuilder(
            interactor: core,
            taskEditor: { launch in AnyView(taskEditor.build(launch: launch)) }
        )
        let bucketList = BucketListBuilder(
            interactor: core,
            bucketDetail: { bucketID in AnyView(bucketDetail.build(bucketID: bucketID)) },
            bucketName: { mode, onFinished in AnyView(bucketName.build(mode: mode, onFinished: onFinished)) },
            taskEditor: { launch in AnyView(taskEditor.build(launch: launch)) },
            expired: { AnyView(expiredList.build()) }
        )
        return RootBuilder(
            interactor: core,
            onboarding: { AnyView(onboarding.build()) },
            mySprint: { AnyView(mySprint.build()) },
            myBuckets: { AnyView(bucketList.build()) },
            transientBars: { AnyView(transientBars.build()) }
        )
    }
}
