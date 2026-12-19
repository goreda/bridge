import Foundation
import GorAVCore

// Acceptance for in2-316: the present heartbeat names why it has no line, instead of
// answering nil for four different silences.
// Base arm: this file does not compile against the base PresentSampler.swift, because
// PresentHeartbeatRefusal, heartbeatOutcome and due(outcome:) do not exist there - the
// red arm is by construction.

var pass = 0
var fail = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok {
        pass += 1
        print("PASS \(name)")
    } else {
        fail += 1
        print("FAIL \(name) \(detail())")
    }
}

// 1. nothing noted: the silence is named, and the line is still nil.
var empty = PresentSampler()
check("an untouched sampler has no line", empty.heartbeatLine(now: 0) == nil)
check("an untouched sampler names .noSample", empty.heartbeatOutcome(now: 0) == .failure(.noSample),
      "got \(String(describing: empty.heartbeatOutcome(now: 0)))")
check("the refusal reads as a sentence",
      PresentHeartbeatRefusal.noSample.description == "no sample noted yet",
      "got \(PresentHeartbeatRefusal.noSample.description)")

// 2. a sample inside the window: the line is unchanged from presentLine.
var live = PresentSampler()
live.noteSubmit(issued: 1.0, completed: 1.25)
if case .success(let line) = live.heartbeatOutcome(now: 1.0) {
    check("a live sample prints the line", line == "[gorav] present p95=250.0 over 10 s", "got \(line)")
} else {
    check("a live sample prints the line", false, "refused")
}
check("the line equals GorAVLogLines.presentLine on the same window",
      live.heartbeatLine(now: 1.0) == GorAVLogLines.presentLine(window: live.window, now: 1.0))

// 3. samples that aged out: the window is empty but the sampler is not untouched.
check("an aged-out sample prints no line", live.heartbeatLine(now: 100) == nil)
check("an aged-out sample names .allAgedOut", live.heartbeatOutcome(now: 100) == .failure(.allAgedOut),
      "got \(String(describing: live.heartbeatOutcome(now: 100)))")

// 4. every note dropped as invalid: named with the count, and it is not .noSample.
var dropped = PresentSampler()
dropped.noteSubmit(issued: 2.0, completed: 1.0)
dropped.noteSubmit(issued: 4.0, completed: 3.0)
check("dropped notes leave no line", dropped.heartbeatLine(now: 1) == nil)
check("dropped notes are counted", dropped.droppedCount == 2, "got \(dropped.droppedCount)")
check("dropped notes name .allDropped with the count",
      dropped.heartbeatOutcome(now: 1) == .failure(.allDropped(2)),
      "got \(String(describing: dropped.heartbeatOutcome(now: 1)))")

// 5. a drop beside a live sample is not a refusal: the line still prints.
var mixed = PresentSampler()
mixed.noteSubmit(issued: 2.0, completed: 1.0)
mixed.noteSubmit(issued: 1.0, completed: 1.5)
if case .success(let mixedLine) = mixed.heartbeatOutcome(now: 1.5) {
    check("a live sample beside a drop still prints", mixedLine == "[gorav] present p95=500.0 over 10 s", "got \(mixedLine)")
} else {
    check("a live sample beside a drop still prints", false, "refused")
}
check("the drop is still counted beside a live sample", mixed.droppedCount == 1, "got \(mixed.droppedCount)")

// 6. a `now` that is not a time: named, and never confused with an empty window.
check("a NaN now names .nonFiniteNow", live.heartbeatOutcome(now: .nan) == .failure(.nonFiniteNow),
      "got \(String(describing: live.heartbeatOutcome(now: .nan)))")
check("an infinite now names .nonFiniteNow", empty.heartbeatOutcome(now: .infinity) == .failure(.nonFiniteNow),
      "got \(String(describing: empty.heartbeatOutcome(now: .infinity)))")
check("a non-finite now prints no line", empty.heartbeatLine(now: .nan) == nil)

// 7. notedCount counts every note, dropped ones included, and survive expire(now:).
var counted = PresentSampler()
counted.noteSubmit(issued: 1.0, completed: 1.5)
counted.noteSubmit(issued: 5.0, completed: 4.0)
check("notedCount counts accepted and dropped alike", counted.notedCount == 2, "got \(counted.notedCount)")
counted.expire(now: 100)
check("expire does not forget that notes were taken", counted.notedCount == 2, "got \(counted.notedCount)")
check("after expire the silence is .allAgedOut, not .noSample",
      counted.heartbeatOutcome(now: 100) == .failure(.allAgedOut),
      "got \(String(describing: counted.heartbeatOutcome(now: 100)))")

// 8. the emit gate: a caller that stays silent can now say why.
let early = PresentEmitGate.due(outcome: .success("line"), now: 101, lastEmit: 100)
check("a period that has not elapsed does not emit", early.emit == false)
check("a period that has not elapsed carries no refusal", early.refusal == nil)
check("a period that has not elapsed leaves lastEmit alone", early.lastEmit == 100)

let emitted = PresentEmitGate.due(outcome: .success("line"), now: 100, lastEmit: 0)
check("a due line emits", emitted.emit == true)
check("a due line arms the period at now", emitted.lastEmit == 100)
check("a due line carries no refusal", emitted.refusal == nil)

let silent = PresentEmitGate.due(outcome: .failure(.noSample), now: 100, lastEmit: 0)
check("a due refusal does not emit", silent.emit == false)
check("a due refusal does not arm the period", silent.lastEmit == 0)
check("a due refusal is carried", silent.refusal == .noSample,
      "got \(String(describing: silent.refusal))")

// 9. the shipped decision is untouched: due(line:) answers exactly as before, and agrees
//    with the outcome form on both branches.
let oldDue = PresentEmitGate.due(line: "line", now: 100, lastEmit: 0)
check("due(line:) still emits a line at the period", oldDue.emit == true && oldDue.lastEmit == 100)
let oldSilent = PresentEmitGate.due(line: nil, now: 100, lastEmit: 0)
check("due(line:) still refuses to emit without a line", oldSilent.emit == false && oldSilent.lastEmit == 0)
check("due(line:) agrees with due(outcome:) on a line",
      oldDue.emit == emitted.emit && oldDue.lastEmit == emitted.lastEmit)
check("due(line:) agrees with due(outcome:) on a refusal",
      oldSilent.emit == silent.emit && oldSilent.lastEmit == silent.lastEmit)

if pass == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fail > 0 {
    print("CHECKS_FAILED n=\(fail)")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(pass)")
