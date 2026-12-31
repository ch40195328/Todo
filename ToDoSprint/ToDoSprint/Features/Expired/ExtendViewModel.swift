import Foundation
import Observation

/// S-11 Extend. TSD EX 8.4. The selection is kept across snapshots and errors. Holds only its feature
/// protocol; `host.beforeApply` is an opaque closure. Display text: `ExtendDisplayMapper`. Track B.
@MainActor
@Observable
final class ExtendViewModel {
    enum State: Equatable {
        case loading
        case ready(ExtendDisplay)
        /// A nil snapshot (extended, gone or no longer in Expired): the View calls `host.finish()`.
        case finished
    }

    private(set) var state: State = .loading
    /// Starts at the snapshot's `currentKind` (EX AC-27).
    private(set) var kind: ExtendKindSelection = .firm
    private(set) var isCalendarExpanded = false
    /// Starts nil: no day preselected (D-15 A, EX AC-25).
    private(set) var chosenDay: CalendarDay? = nil
    /// The request "Try Again" repeats.
    private(set) var pendingRequest: ExtendRequest? = nil
    /// "Pick today or a later date." (EX AC-10), announced.
    private(set) var inlineMessage: String? = nil
    /// O-5: "Your date is still selected. Try again." for `.chosen`, else "Nothing was changed. Try again."
    private(set) var alert: SaveErrorAlert? = nil
    /// Pushed: `beforeApply` threw; the View pops back to S-12, which shows its own message.
    private(set) var returnToEditor = false
    /// True while an extension runs; the options are disabled.
    private(set) var isApplying = false

    let taskID: TaskID
    let host: ExtendHost
    private let interactor: any ExtendInteractor
    /// Formats the dates; tests pass en_GB.
    let locale: Locale
    @ObservationIgnored private var snapshot: ExtendSnapshot?

    init(interactor: any ExtendInteractor, taskID: TaskID, host: ExtendHost, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.taskID = taskID
        self.host = host
        self.locale = locale
    }

    /// Follows `extendUpdates(for:)`; every snapshot recomputes the quick dates and the lower bound.
    func load() async {
        for await next in interactor.extendUpdates(for: taskID) {
            guard let next else {
                state = .finished
                return
            }
            if snapshot == nil { kind = ExtendDisplayMapper.selection(for: next.currentKind) }
            snapshot = next
            refresh()
        }
    }

    /// Saves nothing.
    func selectKind(_ kind: ExtendKindSelection) {
        self.kind = kind
        inlineMessage = nil
    }

    func extendByOneDay() async {
        guard let dated = ExtendDisplayMapper.datedKind(kind) else { return }
        await apply(.dated(dated, .plusOneDay))
    }

    func extendByOneWeek() async {
        guard let dated = ExtendDisplayMapper.datedKind(kind) else { return }
        await apply(.dated(dated, .plusOneWeek))
    }

    func toggleCalendar() {
        isCalendarExpanded.toggle()
    }

    func chooseDay(_ day: CalendarDay) {
        chosenDay = day
        inlineMessage = nil
        refresh()
    }

    /// A day before `earliestDay` sets `inlineMessage` and calls nothing.
    func saveChosenDay() async {
        guard let day = chosenDay, let dated = ExtendDisplayMapper.datedKind(kind) else { return }
        if let earliest = snapshot?.earliestDay, day < earliest {
            inlineMessage = ExtendDisplayMapper.pickTodayOrLaterMessage
            return
        }
        await apply(.dated(dated, .chosen(day)))
    }

    func saveAsSomeday() async {
        await apply(.someday)
    }

    /// O-5 "Try Again": `apply(pendingRequest)`.
    func retry() async {
        alert = nil
        guard let pendingRequest else { return }
        await apply(pendingRequest)
    }

    /// O-5 "OK": the selection stays.
    func dismissAlert() {
        alert = nil
    }

    /// Sheet "Cancel": no question.
    func cancel() {
        host.finish()
    }

    /// The View popped back to S-12 after `returnToEditor`.
    func returnedToEditor() {
        returnToEditor = false
    }

    // MARK: - Private

    /// `beforeApply` first (pushed: the S-12 save); a throw returns to the editor and extends nothing.
    /// Success waits for the nil snapshot, which closes the screen (EX TSD 8.4).
    private func apply(_ request: ExtendRequest) async {
        guard !isApplying else { return }
        pendingRequest = request
        inlineMessage = nil
        isApplying = true
        defer { isApplying = false }
        if let beforeApply = host.beforeApply {
            do {
                try await beforeApply()
            } catch {
                returnToEditor = true
                return
            }
        }
        do {
            try await interactor.extend(taskID, with: request)
        } catch ExtendError.dateInPast {
            inlineMessage = ExtendDisplayMapper.pickTodayOrLaterMessage
        } catch is ExtendError {
            return
        } catch is TaskActionError {
            return
        } catch {
            alert = SaveErrorAlert(title: "Couldn't save", message: Self.failureMessage(for: request))
        }
    }

    private static func failureMessage(for request: ExtendRequest) -> String {
        if case .dated(_, .chosen) = request { return "Your date is still selected. Try again." }
        return "Nothing was changed. Try again."
    }

    private func refresh() {
        guard let snapshot else { return }
        let display = ExtendDisplayMapper.display(
            for: snapshot, chosenDay: chosenDay, presentation: host.presentation, locale: locale
        )
        if state != .ready(display) { state = .ready(display) }
    }
}
