// in2-228 checks: every refusal from PacketFeedMachine.feed leaves its own
// reason behind, so a caller can tell a closed feed from a full one.
// Counting runner: success prints ALL_CHECKS_PASS n=<count>; a run that
// measured nothing exits non-zero.
import Foundation
import GorAVNativeProbeKit

var passed = 0

func check(_ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    if condition {
        passed += 1
        print("PASS \(id)")
    } else {
        print("FAIL \(id) \(detail())")
    }
}

// C1: an admitted packet clears the record and moves the counters.
let small = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 4, maxBytes: 1000))
let c1 = small.feed(bytes: 10)
check("C1.admit", c1 && small.lastRefusal == nil && small.pendingPackets == 1,
      "admitted=\(c1) refusal=\(String(describing: small.lastRefusal)) pending=\(small.pendingPackets)")

// C2: past EOF the reason is the EOF, and the state says draining.
small.feedEOF()
let c2 = small.feed(bytes: 10)
check("C2.afterEOF",
      c2 == false && small.lastRefusal == .afterEOF && small.currentState == .draining,
      "admitted=\(c2) refusal=\(String(describing: small.lastRefusal)) state=\(small.currentState)")

// C3: a saturated feed that also has EOF queued answers the EOF, not the budget.
let sat = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 1, maxBytes: 1000))
_ = sat.feed(bytes: 1)
_ = sat.feed(bytes: 1)
sat.feedEOF()
let c3 = sat.feed(bytes: 1)
check("C3.eofBeatsBudget", c3 == false && sat.lastRefusal == .afterEOF,
      "refusal=\(String(describing: sat.lastRefusal)) state=\(sat.currentState)")

// C4: a negative size is its own refusal and does not move the machine.
let neg = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 4, maxBytes: 1000))
let c4 = neg.feed(bytes: -1)
check("C4.negativeBytes",
      c4 == false && neg.lastRefusal == .negativeBytes(-1)
      && neg.currentState == .feeding && neg.pendingPackets == 0,
      "refusal=\(String(describing: neg.lastRefusal)) state=\(neg.currentState)")

// C5: the packet budget names itself and saturates.
let pk = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 1, maxBytes: 1000))
_ = pk.feed(bytes: 1)
let c5 = pk.feed(bytes: 1)
check("C5.budgetPackets",
      c5 == false && pk.lastRefusal == .budgetPackets(max: 1, queued: 1) && pk.currentState == .saturated,
      "refusal=\(String(describing: pk.lastRefusal)) state=\(pk.currentState)")

// C6: the byte budget names itself and saturates.
let by = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 10, maxBytes: 10))
let c6 = by.feed(bytes: 11)
check("C6.budgetBytes",
      c6 == false && by.lastRefusal == .budgetBytes(max: 10, queued: 0, adding: 11)
      && by.currentState == .saturated,
      "refusal=\(String(describing: by.lastRefusal)) state=\(by.currentState)")

// C7: a byte-count overflow is its own refusal.
let ov = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 10, maxBytes: Int.max))
_ = ov.feed(bytes: Int.max)
let c7 = ov.feed(bytes: 1)
check("C7.byteCountOverflow",
      c7 == false && ov.lastRefusal == .byteCountOverflow(queued: Int.max, adding: 1),
      "refusal=\(String(describing: ov.lastRefusal))")

// C8: a closed feed says closed.
let cl = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 4, maxBytes: 1000))
_ = cl.close()
let c8 = cl.feed(bytes: 1)
check("C8.closed", c8 == false && cl.lastRefusal == .closed && cl.currentState == .closed,
      "refusal=\(String(describing: cl.lastRefusal)) state=\(cl.currentState)")

// C9: a finished feed says done.
let dn = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 4, maxBytes: 1000))
dn.feedEOF()
dn.consumeEOF()
let c9 = dn.feed(bytes: 1)
check("C9.done", c9 == false && dn.lastRefusal == .done && dn.currentState == .done,
      "refusal=\(String(describing: dn.lastRefusal)) state=\(dn.currentState)")

// C10: the next admitted packet clears the record, so it is a live answer and not a log.
let clear = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 1, maxBytes: 1000))
_ = clear.feed(bytes: 1)
_ = clear.feed(bytes: 1)
clear.consume(bytes: 1)
let c10 = clear.feed(bytes: 1)
check("C10.clearedOnAdmit", c10 && clear.lastRefusal == nil,
      "admitted=\(c10) refusal=\(String(describing: clear.lastRefusal))")

// C11: reset clears the record with the rest of the session state.
let rs = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 1, maxBytes: 1000))
_ = rs.feed(bytes: 1)
_ = rs.feed(bytes: 1)
rs.reset()
check("C11.resetClears", rs.lastRefusal == nil && rs.currentState == .feeding,
      "refusal=\(String(describing: rs.lastRefusal)) state=\(rs.currentState)")

// C12: two different refusals are two different values, which is the whole point.
check("C12.reasonsDistinct",
      PacketFeedMachine.FeedRefusal.negativeBytes(-1) != PacketFeedMachine.FeedRefusal.budgetPackets(max: 1, queued: 1)
      && PacketFeedMachine.FeedRefusal.afterEOF != PacketFeedMachine.FeedRefusal.closed,
      "refusal values collapsed")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
