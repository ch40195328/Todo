import Foundation

/// Effort in points; 1 point is about 1 hour (PATTERNS 5). The limits live on the entity. TSD BT 2.
struct Effort: Hashable, Sendable {
    let points: Int

    static let allowedPoints: ClosedRange<Int> = 1...10
    /// Shown "10h+".
    static let openEndedPoints = 10
    static let `default` = Effort(unchecked: 1)

    /// Nil outside `allowedPoints`.
    init?(points: Int) {
        guard Self.allowedPoints.contains(points) else { return nil }
        self.points = points
    }

    private init(unchecked points: Int) {
        self.points = points
    }
}
