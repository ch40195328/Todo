import Foundation
import Observation

/// S-04 Add tasks picker. TSD SP 8.4. From My Sprint `fixedSlot`, `onAdded` and `closeFlow` are nil;
/// planning (a later iteration) passes them.
@MainActor
@Observable
final class AddTasksPickerViewModel {
    let fixedSlot: SprintSlot?
    /// Starts `.thisSprint` (D-7 A); `fixedSlot` when set.
    private(set) var slot: SprintSlot = .thisSprint
    /// Bucket creation order.
    private(set) var sections: [PickerSectionDisplay] = []
    /// Pruned on each snapshot.
    private(set) var selection: Set<TaskID> = []
    /// From `PullEmptyReason` (SP UX 4.3); nil while there are candidates.
    private(set) var emptyMessage: String? = nil
    private(set) var isAdding = false
    /// O-5 action variant; selection and segment are kept on failure.
    private(set) var alert: SaveErrorAlert? = nil
    /// True once the sheet should close.
    private(set) var didFinish = false

    private let interactor: any AddTasksPickerInteractor
    private let onAdded: (@MainActor (Int) -> Void)?
    private let closeFlow: (@MainActor () -> Void)?
    /// Formats the dates; tests pass en_GB.
    private let locale: Locale

    init(
        interactor: any AddTasksPickerInteractor,
        fixedSlot: SprintSlot?,
        onAdded: (@MainActor (Int) -> Void)?,
        closeFlow: (@MainActor () -> Void)?,
        locale: Locale = .autoupdatingCurrent
    ) {
        self.interactor = interactor
        self.fixedSlot = fixedSlot
        self.onAdded = onAdded
        self.closeFlow = closeFlow
        self.locale = locale
    }

    /// The segmented control shows only without a fixed slot (AC-43).
    var showsSegment: Bool { fixedSlot == nil }
    /// Fixed slot only: "Adds to the next sprint" / "Adds to this sprint".
    var caption: String? {
        fatalError("Iteration 2 stub")
    }
    /// "Add tasks" (disabled) / "Add 1 task" / "Add 3 tasks".
    var buttonTitle: String {
        fatalError("Iteration 2 stub")
    }
    var isAddEnabled: Bool {
        fatalError("Iteration 2 stub")
    }
    /// "Close" is shown only when `closeFlow` is set.
    var showsClose: Bool { closeFlow != nil }

    /// Follows `pullCandidateUpdates()`.
    func load() async {
        fatalError("Iteration 2 stub")
    }

    func toggle(_ taskID: TaskID) {
        fatalError("Iteration 2 stub")
    }

    func setSlot(_ slot: SprintSlot) {
        fatalError("Iteration 2 stub")
    }

    /// One call for every selected task; on success calls `onAdded(count)` if set, then finishes.
    func add() async {
        fatalError("Iteration 2 stub")
    }

    /// "Cancel" (and Back in the planning variant): closes, nothing is added.
    func cancel() {
        fatalError("Iteration 2 stub")
    }

    /// Calls `closeFlow`.
    func close() {
        fatalError("Iteration 2 stub")
    }

    func retryAfterAlert() async {
        fatalError("Iteration 2 stub")
    }

    func dismissAlert() {
        fatalError("Iteration 2 stub")
    }
}
