import Foundation
import GorAVNativeProbeKit

// 1ns-006 r5 (FeedAdmission carries the cause and FeedError carries drainable; saturation stays a state).
// Fifteen checks executed, no loop, ALL_CHECKS_PASS n=15. Card 6 r5 items 1-5.

enum FeedRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // F1 an admitted feed reports the totals and moves the high-water marks, as before
        let f1 = PacketFeedMachine(budget: .init(maxPackets: 4, maxBytes: 100))
        var a1 = false
        if case .admitted(queuedPackets: 1, queuedBytes: 10) = f1.feedOutcome(bytes: 10) {
            a1 = f1.highWaterPackets == 1 && f1.highWaterBytes == 10 && f1.currentState == .feeding
        }
        check(a1, "F1 an admitted feed reports the totals and the high-water marks")

        // F2 a feed after EOF is named, and nothing is admitted
        let f2 = PacketFeedMachine(budget: .init(maxPackets: 4, maxBytes: 100))
        let _ = f2.feedEOF()
        var a2 = false
        if case .refused(.fedAfterEOF) = f2.feedOutcome(bytes: 1) { a2 = f2.pendingPackets == 0 }
        check(a2, "F2 a feed after EOF is named")

        // F3 a feed after close is named
        let f3 = PacketFeedMachine(budget: .init(maxPackets: 4, maxBytes: 100))
        let _ = f3.close()
        var a3 = false
        if case .refused(.closed) = f3.feedOutcome(bytes: 1) { a3 = true }
        check(a3, "F3 a feed after close is named")

        // F4 a negative byte count is named with the value, and the state is untouched
        let f4 = PacketFeedMachine(budget: .init(maxPackets: 4, maxBytes: 100))
        var a4 = false
        if case .refused(.negativeBytes(-3)) = f4.feedOutcome(bytes: -3) { a4 = f4.currentState == .feeding }
        check(a4, "F4 a negative byte count is named and leaves the state alone")

        // F5 a byte-counter overflow is named and is never the drainable reason
        let f5 = PacketFeedMachine(budget: .init(maxPackets: 100, maxBytes: Int.max))
        let _ = f5.feedOutcome(bytes: Int.max)
        var a5 = false
        if case .refused(.byteOverflow(queued: Int.max, added: 1)) = f5.feedOutcome(bytes: 1) {
            a5 = f5.currentState == .saturated && f5.feedOutcome(bytes: 0) != .refused(.budgetExhausted)
        }
        check(a5, "F5 a byte overflow is named, sets saturated, and is not budgetExhausted")

        // F6 a full budget is named as the drainable reason
        let f6 = PacketFeedMachine(budget: .init(maxPackets: 1, maxBytes: 100))
        let _ = f6.feedOutcome(bytes: 10)
        var a6 = false
        if case .refused(.budgetExhausted) = f6.feedOutcome(bytes: 10) { a6 = f6.currentState == .saturated }
        check(a6, "F6 a full budget is named as budgetExhausted and sets saturated")

        // F7 saturation is a state, not a failure: drain and feed again succeeds
        let f7 = PacketFeedMachine(budget: .init(maxPackets: 1, maxBytes: 100))
        let _ = f7.feedOutcome(bytes: 10)
        let _ = f7.feedOutcome(bytes: 10)
        f7.consume(bytes: 10)
        var a7 = false
        if case .admitted = f7.feedOutcome(bytes: 10) { a7 = f7.currentState == .feeding }
        check(a7, "F7 the feed resumes after a drain")

        // F8 the boolean answer is true exactly on an admitted feed
        let f8 = PacketFeedMachine(budget: .init(maxPackets: 1, maxBytes: 100))
        let yes = f8.feed(bytes: 10)
        let no = f8.feed(bytes: 10)
        let neg = f8.feed(bytes: -1)
        check(yes && !no && !neg, "F8 the boolean answer is true only on an admitted feed")

        // F9 the five refusals are five different answers
        let all: [PacketFeedMachine.FeedError] = [
            .budgetExhausted, .fedAfterEOF, .closed, .negativeBytes(0),
            .byteOverflow(queued: 0, added: 1)]
        var unique: [PacketFeedMachine.FeedError] = []
        for e in all where !unique.contains(e) { unique.append(e) }
        check(unique.count == 5, "F9 the five feed refusals are five different answers")

        // F10 (item 2) drainable is true for exactly one case, asserted per case
        check(PacketFeedMachine.FeedError.budgetExhausted.drainable, "F10a budgetExhausted is drainable")
        check(!PacketFeedMachine.FeedError.fedAfterEOF.drainable, "F10b fedAfterEOF is not drainable")
        check(!PacketFeedMachine.FeedError.closed.drainable, "F10c closed is not drainable")
        check(!PacketFeedMachine.FeedError.negativeBytes(-1).drainable, "F10d negativeBytes is not drainable")
        check(!PacketFeedMachine.FeedError.byteOverflow(queued: 0, added: 1).drainable, "F10e byteOverflow is not drainable")

        // F11 (item 3) a permanent cause reaching the caller is a refusal, not a saturation word
        let f11 = PacketFeedMachine(budget: .init(maxPackets: 4, maxBytes: 100))
        var a11 = false
        if case .refused(let cause) = f11.feedOutcome(bytes: -1) {
            a11 = cause == .negativeBytes(-1) && !cause.drainable && f11.currentState == .feeding
        }
        check(a11, "F11 a permanent cause is refused with drainable false")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { FeedRunner.main() } }
