// 1ns-325 runner: FrameLeaseLedger's two stage transitions must name what they refuse.
// Build with the module (recipe in TASK.md). One line per check, one result line,
// exit 1 on any failure. The runner touches no product file and reads no media.
import Foundation

var checks = 0
var failures = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    checks += 1
    if ok { print("\(name) PASS") } else { failures += 1; print("\(name) FAIL \(detail())") }
}

let appliedHand = FrameLeaseLedger.TransitionOutcome.applied(.handedToPresenter)
let appliedDiscard = FrameLeaseLedger.TransitionOutcome.applied(.discardRequested)

// S1: the ordinary hand moves an allocated lease, and it is still outstanding.
do {
    let l = FrameLeaseLedger()
    l.allocated(1, session: 10)
    let o = l.handOutcome(1, session: 10)
    check("S1", o == appliedHand
             && l.stage(handle: 1, session: 10) == FrameLeaseLedger.Stage.handedToPresenter
             && l.outstanding == 1,
          "outcome=\(o) stage=\(String(describing: l.stage(handle: 1, session: 10))) outstanding=\(l.outstanding)")
}

// S2: a hand for a handle this session never allocated is named, and nothing is created.
do {
    let l = FrameLeaseLedger()
    let o = l.handOutcome(7, session: 10)
    check("S2", o == FrameLeaseLedger.TransitionOutcome.refused(.unknownHandle(7))
             && l.stage(handle: 7, session: 10) == nil
             && l.outstanding == 0,
          "outcome=\(o) stage=\(String(describing: l.stage(handle: 7, session: 10))) outstanding=\(l.outstanding)")
}

// S3: handing the same handle twice is a named duplicate, and the stage does not move.
do {
    let l = FrameLeaseLedger()
    l.allocated(1, session: 10)
    l.handedToPresenter(1, session: 10)
    let o = l.handOutcome(1, session: 10)
    check("S3", o == FrameLeaseLedger.TransitionOutcome.refused(.duplicateHand(1))
             && l.stage(handle: 1, session: 10) == FrameLeaseLedger.Stage.handedToPresenter,
          "outcome=\(o)")
}

// S4: a hand after the lease was released is refused and the lease is NOT reopened.
do {
    let l = FrameLeaseLedger()
    l.allocated(1, session: 10)
    l.released(1, session: 10)
    let o = l.handOutcome(1, session: 10)
    check("S4", o == FrameLeaseLedger.TransitionOutcome.refused(.alreadyReleased(1))
             && l.stage(handle: 1, session: 10) == FrameLeaseLedger.Stage.released
             && l.outstanding == 0,
          "outcome=\(o) stage=\(String(describing: l.stage(handle: 1, session: 10))) outstanding=\(l.outstanding)")
}

// S5: the discard request moves an allocated lease, same shape as the hand.
do {
    let l = FrameLeaseLedger()
    l.allocated(2, session: 10)
    let o = l.discardOutcome(2, session: 10)
    check("S5", o == appliedDiscard
             && l.stage(handle: 2, session: 10) == FrameLeaseLedger.Stage.discardRequested,
          "outcome=\(o)")
}

// S6: a second discard request is a named duplicate.
do {
    let l = FrameLeaseLedger()
    l.allocated(2, session: 10)
    l.discardRequested(2, session: 10)
    let o = l.discardOutcome(2, session: 10)
    check("S6", o == FrameLeaseLedger.TransitionOutcome.refused(.alreadyDiscarded(2)), "outcome=\(o)")
}

// S7: a discard request after the hand is refused, because the presenter owns the frame.
do {
    let l = FrameLeaseLedger()
    l.allocated(3, session: 10)
    l.handedToPresenter(3, session: 10)
    let o = l.discardOutcome(3, session: 10)
    check("S7", o == FrameLeaseLedger.TransitionOutcome.refused(.handed(3))
             && l.stage(handle: 3, session: 10) == FrameLeaseLedger.Stage.handedToPresenter,
          "outcome=\(o)")
}

// S8: a discard request for an unknown handle is named, and nothing is created.
do {
    let l = FrameLeaseLedger()
    let o = l.discardOutcome(9, session: 10)
    check("S8", o == FrameLeaseLedger.TransitionOutcome.refused(.unknownHandle(9))
             && l.stage(handle: 9, session: 10) == nil,
          "outcome=\(o)")
}

// S9: the composite key is what makes a cross-session hand a refusal, and the lease
// stays attributed to the session that allocated it.
do {
    let l = FrameLeaseLedger()
    l.allocated(5, session: 1)
    let o = l.handOutcome(5, session: 2)
    check("S9", o == FrameLeaseLedger.TransitionOutcome.refused(.unknownHandle(5))
             && l.stage(handle: 5, session: 1) == FrameLeaseLedger.Stage.allocated
             && l.leaks(session: 1) == [5]
             && l.leaks(session: 2).isEmpty,
          "outcome=\(o) leaks1=\(l.leaks(session: 1)) leaks2=\(l.leaks(session: 2))")
}

// S10: a refused transition is a fault, not a lease violation. `violations` keeps its
// meaning and stays at zero through every refusal above.
do {
    let l = FrameLeaseLedger()
    l.allocated(1, session: 10)
    l.handOutcome(1, session: 10)
    l.handOutcome(1, session: 10)
    l.handOutcome(2, session: 10)
    l.discardOutcome(1, session: 10)
    l.released(1, session: 10)
    l.handOutcome(1, session: 10)
    check("S10", l.violations == 0 && l.violations(session: 10) == 0,
          "violations=\(l.violations) perSession=\(l.violations(session: 10))")
}

// S11: faults are counted exactly, split by session, and listed in order.
do {
    let l = FrameLeaseLedger()
    l.allocated(1, session: 100)
    l.handOutcome(1, session: 100)      // applied
    l.handOutcome(1, session: 100)      // duplicateHand(1)
    l.handOutcome(2, session: 100)      // unknownHandle(2)
    l.discardOutcome(1, session: 100)   // handed(1)
    l.released(1, session: 100)
    l.handOutcome(1, session: 100)      // alreadyReleased(1)
    let expected: [FrameLeaseLedger.TransitionRefusal] =
        [.duplicateHand(1), .unknownHandle(2), .handed(1), .alreadyReleased(1)]
    check("S11", l.transitionFaults == 4
              && l.transitionFaults(session: 100) == 4
              && l.transitionFaults(session: 7) == 0
              && l.transitionFaultListSnapshot == expected,
          "total=\(l.transitionFaults) s100=\(l.transitionFaults(session: 100)) list=\(l.transitionFaultListSnapshot)")
}

// S12: the preserved void API still changes nothing on a refusal, and the whole
// allocate -> hand -> release path still closes the lease exactly once.
do {
    let l = FrameLeaseLedger()
    l.handedToPresenter(4, session: 10)
    let untouched = l.stage(handle: 4, session: 10) == nil && l.outstanding == 0
    l.allocated(6, session: 10)
    l.handedToPresenter(6, session: 10)
    l.released(6, session: 10)
    check("S12", untouched
              && l.stage(handle: 6, session: 10) == FrameLeaseLedger.Stage.released
              && l.outstanding == 0
              && l.leaks(session: 10).isEmpty
              && l.violations == 0,
          "untouched=\(untouched) outstanding=\(l.outstanding) leaks=\(l.leaks(session: 10)) violations=\(l.violations)")
}

print("LEASE-TRANSITION CHECKS n=\(checks) failures=\(failures)")
if failures == 0 {
    print("ALL_CHECKS_PASS n=\(checks)")
    exit(0)
} else {
    print("FAILURES=\(failures) of \(checks)")
    exit(1)
}
