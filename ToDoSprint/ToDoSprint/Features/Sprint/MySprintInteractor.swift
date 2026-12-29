import Foundation

/// S-02, iteration 0 subset of TSD SP 7 (header only; no task commands yet).
@MainActor
protocol MySprintInteractor {
    /// The current snapshot, then on every relevant change; equal consecutive values dropped.
    func mySprintUpdates() -> AsyncStream<MySprintSnapshot>
}
