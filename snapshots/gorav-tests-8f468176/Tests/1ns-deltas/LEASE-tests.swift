import Foundation
import GorAVNativeProbeKit

// 1ns-006 a (LeaseTable.acquire says which of the three conditions refused it).
// Seven checks executed, no loop, ALL_CHECKS_PASS n=7.

enum LeaseRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // L1 a negative byte count is named, and nothing is recorded
        let t1 = LeaseTable()
        var l1 = false
        if case .refused(.negativeBytes(-5)) = t1.acquireOutcome(handle: 1, bytes: -5, owner: .decoder) {
            l1 = t1.maxOutstandingBytes == 0
        }
        check(l1, "L1 a negative byte count is named and nothing is recorded")

        // L2 a duplicate handle is named: the leak signal, not a retry
        let t2 = LeaseTable()
        let _ = t2.acquireOutcome(handle: 7, bytes: 10, owner: .decoder)
        var l2 = false
        if case .refused(.duplicateHandle(7)) = t2.acquireOutcome(handle: 7, bytes: 10, owner: .presenter) {
            l2 = t2.maxOutstandingBytes == 10
        }
        check(l2, "L2 a duplicate handle is named and the outstanding total is untouched")

        // L3 a byte overflow is named and the entry is rolled back
        let t3 = LeaseTable()
        let _ = t3.acquireOutcome(handle: 1, bytes: Int.max, owner: .decoder)
        let before = t3.maxOutstandingBytes
        var l3 = false
        if case .refused(.byteOverflow(outstanding: Int.max, added: 1)) = t3.acquireOutcome(handle: 2, bytes: 1, owner: .decoder) {
            // the rolled-back entry must not be leased afterwards
            l3 = t3.maxOutstandingBytes == before && t3.release(handle: 2) == false
        }
        check(l3, "L3 a byte overflow is named and the entry is rolled back")

        // L4 a successful acquire still records the entry and the high-water mark
        let t4 = LeaseTable()
        var l4 = false
        if case .leased(let e) = t4.acquireOutcome(handle: 3, bytes: 12, owner: .presenter) {
            l4 = e.handle == 3 && e.bytes == 12 && e.owner == .presenter && t4.maxOutstandingBytes == 12
        }
        check(l4, "L4 a successful acquire records the entry and the high-water mark")

        // L5 the boolean answer is true exactly on a lease, and false on every refusal
        let t5 = LeaseTable()
        let yes = t5.acquire(handle: 4, bytes: 3, owner: .decoder)
        let noDup = t5.acquire(handle: 4, bytes: 3, owner: .decoder)
        let noNeg = t5.acquire(handle: 5, bytes: -1, owner: .decoder)
        check(yes && !noDup && !noNeg, "L5 the boolean answer is true only on a lease")

        // L6 no refusal is retryable
        let refusals: [LeaseTable.LeaseRefusal] = [
            .negativeBytes(-1), .duplicateHandle(1), .byteOverflow(outstanding: 1, added: 2)]
        check(refusals.allSatisfy { !$0.retryable }, "L6 no lease refusal is retryable")

        // L7 the three refusals are three different answers
        var unique: [LeaseTable.LeaseRefusal] = []
        for r in refusals where !unique.contains(r) { unique.append(r) }
        check(unique.count == 3, "L7 the three refusals are three different answers")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { LeaseRunner.main() } }
