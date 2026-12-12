import Foundation
import GorAVPlaybackCore

// 1ns-307 (a refused frame commit says why, and says whether retrying could ever help).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.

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
        check(o2 == .failure(.ticketAlreadyConsumed) && o2.failureRetryable == false,
              "C2 a consumed ticket is a permanent refusal")

        // C3 a wrong frame time is permanent
        let c3 = CancelCommit()
        let o3 = c3.commitFrameOutcome(ticket(c3)!, framePTS: 2.0, frameDigest: "d1", permit: nil, assign: {})
        check(o3 == .failure(.wrongFramePTS(expected: 1.0, actual: 2.0)) && o3.failureRetryable == false,
              "C3 a wrong frame time is a permanent refusal")

        // C4 a wrong digest is permanent
        let c4 = CancelCommit()
        let o4 = c4.commitFrameOutcome(ticket(c4)!, framePTS: 1.0, frameDigest: "d9", permit: nil, assign: {})
        check(o4 == .failure(.wrongFrameDigest(expected: "d1", actual: "d9")) && o4.failureRetryable == false,
              "C4 a wrong digest is a permanent refusal")

        // C5 a revision that moved under the ticket is transient
        let c5 = CancelCommit()
        let t5 = ticket(c5)!
        let _ = try? c5.bumpRevision()
        let o5 = c5.commitFrameOutcome(t5, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {})
        check(o5 == .failure(.revisionMoved(expected: 0, actual: 1)) && o5.failureRetryable == true,
              "C5 a moved revision is a transient refusal")

        // C6 a cancelled cell is transient
        let c6 = CancelCommit()
        let t6 = ticket(c6)!
        c6.requestCancel()
        let o6 = c6.commitFrameOutcome(t6, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {})
        check(o6 == .failure(.cancelled) && o6.failureRetryable == true,
              "C6 a cancelled cell is a transient refusal")

        // C7 the caller's own permit is transient
        let c7 = CancelCommit()
        let o7 = c7.commitFrameOutcome(ticket(c7)!, framePTS: 1.0, frameDigest: "d1",
                                       permit: { false }, assign: {})
        check(o7 == .failure(.permitRefused) && o7.failureRetryable == true,
              "C7 a refused permit is a transient refusal")

        // C8 a ticket from another cell is permanent
        let c8 = CancelCommit()
        let other = CancelCommit()
        let o8 = c8.commitFrameOutcome(ticket(other)!, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {})
        check(o8 == .failure(.foreignTicket) && o8.failureRetryable == false,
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

        // C10 the five transient refusals are retryable and the four permanent ones are not
        let transient: [CancelCommit.FrameCommitRefusal] = [
            .cellUnavailable, .reentrant, .cancelled,
            .revisionMoved(expected: 0, actual: 1), .permitRefused]
        let permanent: [CancelCommit.FrameCommitRefusal] = [
            .foreignTicket, .ticketAlreadyConsumed,
            .wrongFramePTS(expected: 1.0, actual: 2.0), .wrongFrameDigest(expected: "a", actual: "b")]
        check(transient.allSatisfy { $0.retryable } && permanent.allSatisfy { !$0.retryable },
              "C10 the transient refusals are retryable and the permanent ones are not")

        // C11 a refused commit never burns its ticket: the same ticket commits after a refused permit
        let c11 = CancelCommit()
        let t11 = ticket(c11)!
        let _ = c11.commitFrameOutcome(t11, framePTS: 1.0, frameDigest: "d1", permit: { false }, assign: {})
        var p11 = false
        if case .success = c11.commitFrameOutcome(t11, framePTS: 1.0, frameDigest: "d1", permit: nil, assign: {}) { p11 = true }
        check(p11, "C11 a refused commit never burns its ticket")

        // C12 the nine refusals are nine different answers
        let all: [CancelCommit.FrameCommitRefusal] = transient + permanent
        var unique: [CancelCommit.FrameCommitRefusal] = []
        for refusal in all where !unique.contains(refusal) { unique.append(refusal) }
        check(unique.count == 9, "C12 the nine refusals are nine different answers")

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
}

@main
struct Main { static func main() { CommitRunner.main() } }
