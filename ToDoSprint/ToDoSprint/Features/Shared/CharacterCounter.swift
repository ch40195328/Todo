import Foundation

/// The live character counter (DP-3 B): "30 of 40", "110 of 120". Shown once the trimmed text has at
/// least `limit - 10` characters, also above the limit; nil before that. Used by S-09 and S-05. Pure.
enum CharacterCounter {
    static let threshold = 10

    static func text(for text: String, limit: Int) -> String? {
        let count = text.trimmingCharacters(in: .whitespacesAndNewlines).count
        return count >= limit - threshold ? "\(count) of \(limit)" : nil
    }
}
