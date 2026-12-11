import Foundation
import GorAVPlaybackCore

// 1ns-265 (PROP-chapter) tests. Counting runner. Twelve top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=12.

enum CHAPTERRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let table = [
            ChapterNavigationEntry(index: 0, startSeconds: 0, endSeconds: 30),
            ChapterNavigationEntry(index: 1, startSeconds: 30, endSeconds: 90),
            ChapterNavigationEntry(index: 2, startSeconds: 90, endSeconds: 120),
        ]
        let late = [ChapterNavigationEntry(index: 0, startSeconds: 10, endSeconds: 20)]

        // S1 a file with no chapter table is unavailable, not an error and not chapter 0
        check(currentChapter(entries: [], position: 10) == .success(.unavailable), "S1 empty table is unavailable")

        // S2 a position that is not known refuses with the module's own case
        check(currentChapter(entries: table, position: nil) == .failure(.unknownPosition), "S2 nil position refused")

        // S3 a non-finite position refuses the same way
        check(currentChapter(entries: table, position: .infinity) == .failure(.unknownPosition), "S3 infinite position refused")

        // S4 a negative position refuses the same way
        check(currentChapter(entries: table, position: -1) == .failure(.unknownPosition), "S4 negative position refused")

        // S5 a position inside the first chapter reads that chapter
        check(currentChapter(entries: table, position: 10) == .success(.current(table[0])), "S5 10s is chapter 0")

        // S6 a position exactly on a boundary reads the chapter that starts there
        check(currentChapter(entries: table, position: 30) == .success(.current(table[1])), "S6 30s is chapter 1")

        // S7 a position inside the last chapter reads the last chapter
        check(currentChapter(entries: table, position: 100) == .success(.current(table[2])), "S7 100s is chapter 2")

        // S8 a position before the table's first start is refused, never clamped to chapter 0
        check(currentChapter(entries: late, position: 5) == .failure(.positionOutsideTable(position: 5)), "S8 position before the table refused")

        // S9 a position past the table's last end is refused, never clamped to the last chapter
        check(currentChapter(entries: late, position: 25) == .failure(.positionOutsideTable(position: 25)), "S9 position past the table refused")

        // S10 a non-monotonic table refuses the same way navigation does
        let overlapping = [
            ChapterNavigationEntry(index: 0, startSeconds: 0, endSeconds: 30),
            ChapterNavigationEntry(index: 1, startSeconds: 0, endSeconds: 40),
        ]
        check(currentChapter(entries: overlapping, position: 10) == .failure(.invalidInventory), "S10 non-monotonic table refused")

        // S11 a duplicated chapter index refuses rather than picking one
        let duplicated = [
            ChapterNavigationEntry(index: 0, startSeconds: 0, endSeconds: 30),
            ChapterNavigationEntry(index: 0, startSeconds: 30, endSeconds: 60),
        ]
        check(currentChapter(entries: duplicated, position: 10) == .failure(.invalidInventory), "S11 duplicate index refused")

        // S12 zero is inside a table that starts at zero, and the reading carries the module's own entry
        check(currentChapter(entries: table, position: 0) == .success(.current(table[0]))
              && table[0].startSeconds == 0,
              "S12 zero is inside the table")

        if passed + failed == 0 {
            print("ALL_CHECKS_PASS n=0")
            exit(1)
        }
        if failed == 0 {
            print("ALL_CHECKS_PASS n=\(passed)")
            exit(0)
        }
        print("FAILURES=\(failed)")
        exit(1)
    }
}

@main
struct Main {
    static func main() { CHAPTERRunner.main() }
}
