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
    /// Posted by the View when the sheet closes after an add: "3 tasks added to this sprint" (SP UX 4.2).
    private(set) var announcement: String? = nil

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
        self.slot = fixedSlot ?? .thisSprint
    }

    /// The segmented control shows only without a fixed slot (AC-43).
    var showsSegment: Bool { fixedSlot == nil }
    /// Fixed slot only: "Adds to the next sprint" / "Adds to this sprint".
    var caption: String? {
        fixedSlot.map { $0 == .nextSprint ? "Adds to the next sprint" : "Adds to this sprint" }
    }
    /// "Add tasks" (disabled) / "Add 1 task" / "Add 3 tasks".
    var buttonTitle: String {
        switch selection.count {
        case 0: "Add tasks"
        case 1: "Add 1 task"
        default: "Add \(selection.count) tasks"
        }
    }
    var isAddEnabled: Bool {
        !selection.isEmpty && !isAdding
    }
    /// The planning variant (a fixed slot) is pushed onto the Wrap-up sheet's stack (PL UX 5).
    var isPushed: Bool { fixedSlot != nil }
    /// "Close" is shown only when `closeFlow` is set.
    var showsClose: Bool { closeFlow != nil }

    /// Follows `pullCandidateUpdates()`.
    func load() async {
        for await snapshot in interactor.pullCandidateUpdates() {
            sections = snapshot.sections.map { section in
                PickerSectionDisplay(
                    id: section.bucket.id,
                    title: section.bucket.name,
                    rows: section.tasks.map { SprintRowDisplayMapper.pickerDisplay(for: $0, locale: locale) }
                )
            }
            let available = Set(sections.flatMap { $0.rows.map(\.id) })
            selection.formIntersection(available)
            emptyMessage = snapshot.emptyReason.map(Self.emptyMessage(for:))
        }
    }

    func toggle(_ taskID: TaskID) {
        if selection.contains(taskID) {
            selection.remove(taskID)
        } else {
            selection.insert(taskID)
        }
    }

    /// Changes the destination only; the selection is kept (SP UX 4.2). Ignored with a fixed slot.
    func setSlot(_ slot: SprintSlot) {
        guard fixedSlot == nil else { return }
        self.slot = slot
    }

    /// One call for every selected task; on success calls `onAdded(count)` if set, then finishes.
    func add() async {
        guard isAddEnabled else { return }
        let ids = sections.flatMap { $0.rows.map(\.id) }.filter(selection.contains)
        isAdding = true
        defer { isAdding = false }
        do {
            try await interactor.addToSprint(ids, slot: slot)
            announcement = Self.addedAnnouncement(count: ids.count, slot: slot)
            onAdded?(ids.count)
            didFinish = true
        } catch is PersistenceError {
            alert = Self.saveErrorAlert
        } catch {
            // TaskActionError: silent; the list already shows the truth.
        }
    }

    /// "Cancel" (and Back in the planning variant): closes, nothing is added.
    func cancel() {
        didFinish = true
    }

    /// Calls `closeFlow`.
    func close() {
        closeFlow?()
    }

    func retryAfterAlert() async {
        alert = nil
        await add()
    }

    func dismissAlert() {
        alert = nil
    }
}
