import Foundation
import XCTest
@testable import ToDoSprint

/// BucketNamePolicy (BT TSD 6.1): trim, then empty, too long (40), reserved "Expired", duplicate ignoring
/// case of a bucket other than `excluding`. Table-driven; pure, no clock.
final class BucketNamePolicyTests: XCTestCase {

    private let work = BucketFixtures.bucket(1, "Work", minute: 0)
    private let home = BucketFixtures.bucket(2, "Home", minute: 1)
    private var existing: [Bucket] { [work, home] }

    private struct Row {
        let raw: String
        let excluding: BucketID?
        let expected: Result<String, BucketNameError>
        let line: UInt
    }

    private func check(_ rows: [Row], existing: [Bucket]) {
        for row in rows {
            let result = BucketNamePolicy.validate(row.raw, existing: existing, excluding: row.excluding)
            XCTAssertEqual(result, row.expected, "raw: \"\(row.raw)\"", line: row.line)
        }
    }

    // MARK: AC-2 empty

    func test_BT_AC2_emptyOrOnlySpaces_isEmpty_table() {
        // Given any buckets; When the name is empty or only white space (spaces, tab, newline);
        // Then .empty, for create and for rename.
        check([
            Row(raw: "", excluding: nil, expected: .failure(.empty), line: #line),
            Row(raw: " ", excluding: nil, expected: .failure(.empty), line: #line),
            Row(raw: "     ", excluding: nil, expected: .failure(.empty), line: #line),
            Row(raw: "\t\n ", excluding: nil, expected: .failure(.empty), line: #line),
            Row(raw: "   ", excluding: work.id, expected: .failure(.empty), line: #line),
        ], existing: existing)
    }

    // MARK: AC-1 valid names, trimmed

    func test_BT_AC1_validName_returnsTrimmedName_table() {
        // Given "Work" and "Home" exist; When a new, valid name is given with or without surrounding space;
        // Then success with the name trimmed of leading and trailing white space, inner spaces kept.
        check([
            Row(raw: "Errands", excluding: nil, expected: .success("Errands"), line: #line),
            Row(raw: "  Errands  ", excluding: nil, expected: .success("Errands"), line: #line),
            Row(raw: "\nErrands\t", excluding: nil, expected: .success("Errands"), line: #line),
            Row(raw: "Side  projects", excluding: nil, expected: .success("Side  projects"), line: #line),
            Row(raw: "Workshop", excluding: nil, expected: .success("Workshop"), line: #line),
            Row(raw: "Work 2", excluding: nil, expected: .success("Work 2"), line: #line),
        ], existing: existing)
    }

    func test_BT_AC1_noBucketsExist_anyValidNameAccepted() {
        // Given no bucket exists (all deleted); When creating "Inbox"; Then accepted.
        check([
            Row(raw: "Inbox", excluding: nil, expected: .success("Inbox"), line: #line),
            Row(raw: "Work", excluding: nil, expected: .success("Work"), line: #line),
        ], existing: [])
    }

    // MARK: AC-23 40-character limit

    func test_BT_AC23_lengthBoundary_40Accepted_41Rejected_table() {
        let forty = BucketFixtures.name(length: 40)
        let fortyOne = BucketFixtures.name(length: 41)
        // Given no clash; When the trimmed name has 39, 40 or 41 characters;
        // Then 39 and 40 are accepted and 41 is .tooLong(limit: 40). Surrounding spaces do not count.
        check([
            Row(raw: BucketFixtures.name(length: 39), excluding: nil, expected: .success(BucketFixtures.name(length: 39)), line: #line),
            Row(raw: forty, excluding: nil, expected: .success(forty), line: #line),
            Row(raw: "   \(forty)   ", excluding: nil, expected: .success(forty), line: #line),
            Row(raw: fortyOne, excluding: nil, expected: .failure(.tooLong(limit: 40)), line: #line),
            Row(raw: "  \(fortyOne) ", excluding: nil, expected: .failure(.tooLong(limit: 40)), line: #line),
            Row(raw: BucketFixtures.name(length: 80), excluding: nil, expected: .failure(.tooLong(limit: 40)), line: #line),
            Row(raw: fortyOne, excluding: work.id, expected: .failure(.tooLong(limit: 40)), line: #line),
        ], existing: existing)
    }

    func test_BT_AC23_lengthCountsCharacters_notBytes() {
        // Given a name of 40 characters that are multi-byte ("é" and an emoji);
        // Then it is accepted: the limit counts characters as the user sees them.
        let accented = String(repeating: "é", count: 40)
        let emoji = String(repeating: "📁", count: 40)
        check([
            Row(raw: accented, excluding: nil, expected: .success(accented), line: #line),
            Row(raw: emoji, excluding: nil, expected: .success(emoji), line: #line),
            Row(raw: emoji + "📁", excluding: nil, expected: .failure(.tooLong(limit: 40)), line: #line),
        ], existing: existing)
    }

    // MARK: AC-22 reserved "Expired"

    func test_BT_AC22_expiredInAnyCase_isReserved_createAndRename_table() {
        // Given "Work" and "Home" exist; When the name is "Expired" in any letter case, with or without spaces;
        // Then .reserved, for create and for renaming "Work".
        check([
            Row(raw: "Expired", excluding: nil, expected: .failure(.reserved), line: #line),
            Row(raw: "expired", excluding: nil, expected: .failure(.reserved), line: #line),
            Row(raw: "EXPIRED", excluding: nil, expected: .failure(.reserved), line: #line),
            Row(raw: "eXpIrEd", excluding: nil, expected: .failure(.reserved), line: #line),
            Row(raw: " EXPIRED ", excluding: nil, expected: .failure(.reserved), line: #line),
            Row(raw: "Expired", excluding: work.id, expected: .failure(.reserved), line: #line),
            Row(raw: " expired", excluding: home.id, expected: .failure(.reserved), line: #line),
        ], existing: existing)
    }

    func test_BT_AC22_namesContainingExpired_areNotReserved() {
        // Given only the exact word is reserved; When the name merely contains it; Then accepted.
        check([
            Row(raw: "Expired stuff", excluding: nil, expected: .success("Expired stuff"), line: #line),
            Row(raw: "Unexpired", excluding: nil, expected: .success("Unexpired"), line: #line),
        ], existing: existing)
    }

    // MARK: AC-21 duplicates ignoring case

    func test_BT_AC21_duplicateIgnoringCase_create_reportsExistingSpelling_table() {
        // Given a bucket "Work"; When creating "work", "WORK", " WORK " or "Work";
        // Then .duplicate with the existing bucket's spelling "Work".
        check([
            Row(raw: "Work", excluding: nil, expected: .failure(.duplicate(existingName: "Work")), line: #line),
            Row(raw: "work", excluding: nil, expected: .failure(.duplicate(existingName: "Work")), line: #line),
            Row(raw: "WORK", excluding: nil, expected: .failure(.duplicate(existingName: "Work")), line: #line),
            Row(raw: " WORK ", excluding: nil, expected: .failure(.duplicate(existingName: "Work")), line: #line),
            Row(raw: "  home", excluding: nil, expected: .failure(.duplicate(existingName: "Home")), line: #line),
        ], existing: existing)
    }

    func test_BT_AC21_renameAnotherBucketToExistingNameAnyCase_isDuplicate_table() {
        // Given "Work" and "Home"; When renaming "Home" to "work" or " WORK ";
        // Then .duplicate(existingName: "Work"): only the bucket being renamed is excluded.
        check([
            Row(raw: "work", excluding: home.id, expected: .failure(.duplicate(existingName: "Work")), line: #line),
            Row(raw: " WORK ", excluding: home.id, expected: .failure(.duplicate(existingName: "Work")), line: #line),
            Row(raw: "Work", excluding: home.id, expected: .failure(.duplicate(existingName: "Work")), line: #line),
        ], existing: existing)
    }

    func test_BT_AC50_renameToOwnNameInOtherCase_isAccepted_table() {
        // Given a bucket "work" (and "Home"); When renaming "work" itself to "Work", "WORK", " work " or "work";
        // Then accepted with the trimmed new spelling: the renamed bucket is never compared with itself.
        let lowerWork = BucketFixtures.bucket(1, "work", minute: 0)
        check([
            Row(raw: "Work", excluding: lowerWork.id, expected: .success("Work"), line: #line),
            Row(raw: "WORK", excluding: lowerWork.id, expected: .success("WORK"), line: #line),
            Row(raw: " work ", excluding: lowerWork.id, expected: .success("work"), line: #line),
            Row(raw: "work", excluding: lowerWork.id, expected: .success("work"), line: #line),
        ], existing: [lowerWork, home])
    }

    func test_BT_AC21_excludingUnknownID_stillComparesWithEveryBucket() {
        // Given "Work" and "Home"; When excluding an id that matches no bucket; Then "work" is still a duplicate.
        check([
            Row(raw: "work", excluding: BucketFixtures.id(99), expected: .failure(.duplicate(existingName: "Work")), line: #line),
        ], existing: existing)
    }

    // MARK: Rule order (UX S-09: checked in that order, one message at a time)

    func test_BT_AC2_AC21_AC22_AC23_ruleOrder_emptyThenLengthThenReservedThenDuplicate() {
        // Given a bucket literally stored as "Expired" from outside the rules, and a 41-character bucket name in use;
        // When a name breaks several rules; Then the first rule in the order empty, too long, reserved, duplicate wins.
        let storedExpired = BucketFixtures.bucket(3, "Expired", minute: 2)
        let longName = BucketFixtures.name(length: 41)
        let storedLong = BucketFixtures.bucket(4, longName, minute: 3)
        check([
            Row(raw: "   ", excluding: nil, expected: .failure(.empty), line: #line),
            Row(raw: longName, excluding: nil, expected: .failure(.tooLong(limit: 40)), line: #line),
            Row(raw: "expired", excluding: nil, expected: .failure(.reserved), line: #line),
        ], existing: [work, home, storedExpired, storedLong])
    }

    func test_BT_AC21_caseInsensitiveComparison_isLocaleIndependent() {
        // Given a bucket "Istanbul"; When creating "ISTANBUL" (dotted/dotless i matters only in Turkish);
        // Then .duplicate, compared case-insensitively without a locale.
        let istanbul = BucketFixtures.bucket(5, "Istanbul", minute: 4)
        check([
            Row(raw: "ISTANBUL", excluding: nil, expected: .failure(.duplicate(existingName: "Istanbul")), line: #line),
            Row(raw: "istanbul", excluding: nil, expected: .failure(.duplicate(existingName: "Istanbul")), line: #line),
        ], existing: [istanbul])
    }
}
