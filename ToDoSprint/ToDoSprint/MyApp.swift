import SwiftUI

/// App entry. Builds the one object graph and the root builder through `AppComposer` (PATTERNS 7).
/// With the `-ui-testing` launch argument the store is in memory, so UI tests always start at onboarding.
@main struct MyApp: App {
    private let rootBuilder: RootBuilder

    init() {
        let inMemory = ProcessInfo.processInfo.arguments.contains("-ui-testing")
        let core = AppComposer.makeCoreInteractor(inMemory: inMemory)
        rootBuilder = AppComposer.makeRootBuilder(core: core)
    }

    var body: some Scene {
        WindowGroup {
            rootBuilder.build()
        }
    }
}
