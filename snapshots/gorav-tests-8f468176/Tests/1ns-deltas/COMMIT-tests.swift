import Foundation
import GorAVPlaybackCore

// 1ns-307 r3 (a refused frame commit says why, whether retrying could ever help, and whether the
// ticket itself is dead). Thirteen checks executed, no loop, ALL_CHECKS_PASS n=13.

enum CommitRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func ticket(_ cell: CancelCommit, pts: Double = 1.0, digest: String = "d1") -> CancelCommit.AdmissionTicket? {
        cell.tryAdmit(revision: cell.revision, framePTS: pts, frameDigest: digest)
    }

    static func main() {
        // C1 a valid commit succeeds, runs the assignment, and the boolean answer is true
        let c1 = CancelCommit()
        var assigned = 0
        let t1 = ticket(c1)!
        let o1 = c1.commitFrameOutcome(t1, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: { assigned += 1 })
        var p1 = false
        if case .success = o1 {
            let t1b = ticket(c1)!
            p1 = assigned == 1 && c1.commitFrame(t1b, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: { assigned += 1 })
        }
        check(p1, "C1 a valid commit succeeds and runs the assignment")

        // C2 a consumed ticket is a permanent refusal
        let c2 = CancelCommit()
        let t2 = ticket(c2)!
        let _ = c2.commitFrameOutcome(t2, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {})
        let o2 = c2.commitFrameOutcome(t2, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {})
        check(o2.isFailure(.ticketAlreadyConsumed) && o2.failureRetryable == false && o2.failureTicketDead == true,
              "C2 a consumed ticket is a permanent refusal")

        // C3 a wrong frame time is permanent
        let c3 = CancelCommit()
        let o3 = c3.commitFrameOutcome(ticket(c3)!, framePTS: 2.0, frameDigest: "d1", permit: nil, assign: {})
        check(o3.isFailure(.wrongFramePTS(expected: 1.0, actual: 2.0)) && o3.failureRetryable == false && o3.failureTicketDead == true,
              "C3 a wrong frame time is a permanent refusal")

        // C4 a wrong digest is permanent
        let c4 = CancelCommit()
        let o4 = c4.commitFrameOutcome(ticket(c4)!, framePTS: 1.0, frameDigest: "d9", permit: nil, assign: {})
        check(o4.isFailure(.wrongFrameDigest(expected: "d1", actual: "d9")) && o4.failureRetryable == false && o4.failureTicketDead == true,
              "C4 a wrong digest is a permanent refusal")

        // C5 a revision that moved under the ticket is retryable, and the ticket is not dead
        let c5 = CancelCommit()
        let t5 = ticket(c5)!
        let _ = try? c5.bumpRevision()
        let o5 = c5.commitFrameOutcome(t5, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {})
        check(o5.isFailure(.revisionMoved(expected: 0, actual: 1)) && o5.failureRetryable == true && o5.failureTicketDead == false,
              "C5 a moved revision is retryable and the ticket is not dead")

        // C6 a cancelled cell is not retried: drop the attempt, discard the ticket
        let c6 = CancelCommit()
        let t6 = ticket(c6)!
        c6.requestCancel()
        let o6 = c6.commitFrameOutcome(t6, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {})
        check(o6.isFailure(.cancelled) && o6.failureRetryable == false && o6.failureTicketDead == false,
              "C6 a cancelled cell is not retryable and the ticket is not dead")

        // C7 the caller's own permit is not retried either
        let c7 = CancelCommit()
        let o7 = c7.commitFrameOutcome(ticket(c7)!, framePTS: 1.0, frameDigest: "d1",
                                       permit: { false }, assign: {})
        check(o7.isFailure(.permitRefused) && o7.failureRetryable == false && o7.failureTicketDead == false,
              "C7 a refused permit is not retryable and the ticket is not dead")

        // C8 a ticket from another cell is permanent
        let c8 = CancelCommit()
        let other = CancelCommit()
        let o8 = c8.commitFrameOutcome(ticket(other)!, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {})
        check(o8.isFailure(.foreignTicket) && o8.failureRetryable == false && o8.failureTicketDead == true,
              "C8 a foreign ticket is a permanent refusal")

        // C9 the boolean answer is true exactly when the named form succeeds
        var agrees = true
        let c9 = CancelCommit()
        if c9.commitFrame(ticket(c9)!, framePTS: 2.0, frameDigest: "d1", permit: nil, assign: {}) != false { agrees = false }
        let c9b = CancelCommit()
        if c9b.commitFrame(ticket(c9b)!, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {}) != true { agrees = false }
        let c9c = CancelCommit()
        let t9 = ticket(c9c)!
        let _ = c9c.commitFrameOutcome(t9, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {})
        if c9c.commitFrame(t9, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {}) != false { agrees = false }
        check(agrees, "C9 the boolean answer is true exactly on success")

        // C10 the pair is exact for all nine cases: three (true,false), four (false,true), two (false,false)
        let table: [(CancelCommit.FrameCommitRefusal, Bool, Bool)] = [
            (.cellUnavailable, true, false),
            (.reentrant, true, false),
            (.cancelled, false, false),
            (.revisionMoved(expected: 0, actual: 1), true, false),
            (.foreignTicket, false, true),
            (.ticketAlreadyConsumed, false, true),
            (.wrongFramePTS(expected: 1.0, actual: 2.0), false, true),
            (.wrongFrameDigest(expected: "a", actual: "b"), false, true),
            (.permitRefused, false, false),
        ]
        check(table.allSatisfy { $0.0.retryable == $0.1 && $0.0.ticketDead == $0.2 },
              "C10 the (retryable, ticketDead) pair is exact for all nine cases")

        // C11 a refused commit never burns its ticket: the same ticket commits after a refused permit
        let c11 = CancelCommit()
        let t11 = ticket(c11)!
        let _ = c11.commitFrameOutcome(t11, framePTS: 1.0, frameDigest: "d1", permit: { false }, assign: {})
        var p11 = false
        if case .success = c11.commitFrameOutcome(t11, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {}) { p11 = true }
        check(p11, "C11 a refused commit never burns its ticket")

        // C12 the nine refusals are nine different answers
        let all = table.map { $0.0 }
        var unique: [CancelCommit.FrameCommitRefusal] = []
        for refusal in all where !unique.contains(refusal) { unique.append(refusal) }
        check(unique.count == 9, "C12 the nine refusals are nine different answers")

        // C13 the two fields never both say "retry" for a dead ticket, and never disagree with the table
        check(all.allSatisfy { !($0.ticketDead && $0.retryable) } && all.count == 9,
              "C13 a dead ticket is never reported as retryable")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

extension Result where Failure == CancelCommit.FrameCommitRefusal {
    var failureRetryable: Bool? {
        if case .failure(let refusal) = self { return refusal.retryable }
        return nil
    }
    var failureTicketDead: Bool? {
        if case .failure(let refusal) = self { return refusal.ticketDead }
        return nil
    }
    func isFailure(_ expected: CancelCommit.FrameCommitRefusal) -> Bool {
        if case .failure(let refusal) = self { return refusal == expected }
        return false
    }
}

@main
struct Main { static func main() { CommitRunner.main() } }
