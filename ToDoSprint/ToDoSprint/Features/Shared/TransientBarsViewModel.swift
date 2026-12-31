import Foundation
import Observation

/// The app-level overlay above the tab bar: undo toasts (O-1), the offer (O-2) and the extend
/// confirmation (O-6). TSD BT 8.5. Holds no timers: bars disappear when the stream drops them.
@MainActor
@Observable
final class TransientBarsViewModel {
    /// Newest last; at most three visible (D-12 A).
    private(set) var toasts: [UndoToastDisplay] = []
    /// Older live toasts collapsed into "2 more"; 0 hides the row.
    private(set) var collapsedCount: Int = 0
    /// "2 more" expands on tap.
    private(set) var isStackExpanded = false
    private(set) var offer: SprintOfferDisplay? = nil
    /// O-6 (EX TSD 8.5): the newest extend confirmation, above live toasts.
    private(set) var confirmation: ExtendConfirmationDisplay? = nil
    /// A tapped Undo or Add is disabled until its call returns.
    private(set) var inFlight: Set<TransientBarID> = []
    /// O-5 action variant; "Try Again" repeats the call.
    private(set) var alert: SaveErrorAlert? = nil
    /// The latest VoiceOver announcement; the View posts it at high priority.
    private(set) var announcement: BarAnnouncement? = nil

    /// At most this many toasts show before the older ones collapse (D-12 A).
    static let visibleToastLimit = 3

    @ObservationIgnored private var liveBars: [TransientBar] = []
    @ObservationIgnored private var restoredTexts: [TransientBarID: String] = [:]
    @ObservationIgnored private var retry: (@MainActor () async -> Void)?

    private let interactor: any TransientBarsInteractor
    /// Formats the offered day; tests pass en_GB.
    private let locale: Locale

    init(interactor: any TransientBarsInteractor, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.locale = locale
    }

    /// Follows `transientBarUpdates()`.
    func load() async {
        for await bars in interactor.transientBarUpdates() {
            apply(bars)
        }
    }

    /// `UndoError.noLongerAvailable` is ignored silently. On success VoiceOver hears "Restored Call bank".
    func undo(_ barID: TransientBarID) async {
        guard !inFlight.contains(barID) else { return }
        let restored = restoredTexts[barID]
        let succeeded = await call(barID, retrying: { [weak self] in await self?.undo(barID) }) {
            try await $0.undo(barID)
        }
        if succeeded, let restored {
            announcement = BarAnnouncement(restored)
        }
    }

    func accept(_ barID: TransientBarID) async {
        guard !inFlight.contains(barID) else { return }
        _ = await call(barID, retrying: { [weak self] in await self?.accept(barID) }) {
            try await $0.acceptSprintOffer(barID)
        }
    }

    /// Swipe down on O-2 or O-6.
    func dismiss(_ barID: TransientBarID) async {
        await interactor.dismissBar(barID)
    }

    /// Tap on "2 more".
    func expandStack() {
        isStackExpanded = true
        apply(liveBars)
    }

    func retryAfterAlert() async {
        let action = retry
        alert = nil
        retry = nil
        await action?()
    }

    func dismissAlert() {
        alert = nil
        retry = nil
    }

    // MARK: - Private

    /// True when the call succeeded. A bar that is gone or no longer applies is ignored silently;
    /// a write failure shows O-5 with a retry.
    private func call(
        _ barID: TransientBarID,
        retrying action: @escaping @MainActor () async -> Void,
        _ body: (any TransientBarsInteractor) async throws -> Void
    ) async -> Bool {
        inFlight.insert(barID)
        defer { inFlight.remove(barID) }
        do {
            try await body(interactor)
            return true
        } catch is UndoError {
            return false
        } catch is TaskActionError {
            return false
        } catch {
            retry = action
            alert = SaveErrorAlert(title: alertTitle, message: alertMessage)
            return false
        }
    }

    private func apply(_ bars: [TransientBar]) {
        let previous = Set(liveBars.map(\.id))
        liveBars = bars
        let mapped = TransientBarsDisplayMapper.toasts(from: bars)
        restoredTexts = Dictionary(uniqueKeysWithValues: mapped.map { ($0.toast.id, $0.restoredText) })
        if mapped.count <= Self.visibleToastLimit { isStackExpanded = false }
        let visible = isStackExpanded ? mapped : Array(mapped.suffix(Self.visibleToastLimit))
        let nextToasts = visible.map(\.toast)
        if toasts != nextToasts { toasts = nextToasts }
        let nextCollapsed = mapped.count - visible.count
        if collapsedCount != nextCollapsed { collapsedCount = nextCollapsed }
        let nextOffer = TransientBarsDisplayMapper.offer(from: bars, locale: locale)
        if offer != nextOffer?.offer { offer = nextOffer?.offer }
        let nextConfirmation = TransientBarsDisplayMapper.confirmation(from: bars, locale: locale)
        if confirmation != nextConfirmation { confirmation = nextConfirmation }
        inFlight.formIntersection(bars.map(\.id))
        announceNew(toasts: mapped.map(\.toast), offer: nextOffer, confirmation: nextConfirmation, previous: previous)
    }

    /// The newest new bar is announced once: the offer, the O-6 confirmation (static text, no button),
    /// or a toast with "Undo available".
    private func announceNew(
        toasts: [UndoToastDisplay],
        offer: (offer: SprintOfferDisplay, spoken: String)?,
        confirmation: ExtendConfirmationDisplay?,
        previous: Set<TransientBarID>
    ) {
        if let offer, !previous.contains(offer.offer.id) {
            announcement = BarAnnouncement("\(offer.spoken) \(offerButtonTitle), button")
        } else if let confirmation, !previous.contains(confirmation.id) {
            announcement = BarAnnouncement(confirmation.accessibilityAnnouncement)
        } else if let toast = toasts.last(where: { !previous.contains($0.id) }),
                  let text = toast.accessibilityAnnouncement {
            announcement = BarAnnouncement("\(text). \(undoAvailableAnnouncement)")
        }
    }
}
