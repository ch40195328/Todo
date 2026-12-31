import Foundation

/// How S-11 is shown and what it calls around the extension (TSD EX 7.1). `ExtendViewModel` holds
/// `beforeApply` as an opaque closure and never sees `TaskEditorInteractor`.
struct ExtendHost {
    enum Presentation: Hashable, Sendable {
        /// A sheet from S-10; names the task (DX-2) and shows Cancel.
        case sheet
        /// Pushed inside S-12; no task line.
        case pushed
    }

    let presentation: Presentation
    /// Pushed: `TaskEditorViewModel.saveBeforeExtend()`. A throw stops the extension.
    let beforeApply: (@MainActor () async throws -> Void)?
    /// Sheet: close S-11. Pushed: close the S-12 sheet.
    let finish: @MainActor () -> Void
}
