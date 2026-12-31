import Foundation
import XCTest
@testable import ToDoSprint

/// Track A (iteration 4) helpers for the wrap-up tests.

/// Runs `body` and checks it throws exactly `expected`.
@MainActor
func assertThrowsWrapUp<E: Error & Equatable>(
    _ expected: E,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ body: () async throws -> Void
) async {
    do {
        try await body()
        XCTFail("expected \(expected) to be thrown, nothing was thrown", file: file, line: line)
    } catch let error as E {
        XCTAssertEqual(error, expected, file: file, line: line)
    } catch {
        XCTFail("expected \(expected), got \(error)", file: file, line: line)
    }
}

/// The task IDs of a check snapshot; nil for `.ended`.
func checkItemIDs(_ update: SprintCheckUpdate?) -> [TaskID]? {
    guard case .snapshot(let snapshot)? = update else { return nil }
    return snapshot.items.map(\.task.id)
}

/// Follows a stream until it finishes, so a test can check that it did.
@MainActor
final class StreamFinishWatcher<Element: Sendable> {
    private(set) var values: [Element] = []
    private(set) var finished = false
    private var task: _Concurrency.Task<Void, Never>?

    init(_ stream: AsyncStream<Element>) {
        task = _Concurrency.Task { [weak self] in
            for await value in stream {
                self?.values.append(value)
            }
            self?.finished = true
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
    }
}

/// Runs a never-ending `async` call (the card recorder) in a task that the test cancels.
@MainActor
final class BackgroundRun {
    private var task: _Concurrency.Task<Void, Never>?

    init(_ body: @escaping @MainActor () async -> Void) {
        task = _Concurrency.Task { @MainActor in await body() }
    }

    func cancel() {
        task?.cancel()
        task = nil
    }
}

/// Lets in-flight stream work settle before a negative assertion ("nothing was written").
@MainActor
func settle(_ duration: Duration = .milliseconds(150)) async {
    try? await _Concurrency.Task.sleep(for: duration)
}
