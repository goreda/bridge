// present-heartbeat-tests/main.swift
// The M1a present line's emission rule: one line per window, a nil line never arms the period,
// and the samples stay the presenter's own.
// Uses: Foundation, GorAVCore
// Engine: gorav
import Foundation
import GorAVCore

var passed = 0, failed = 0
func check(_ l: String, _ ok: Bool, _ d: String = "") { if ok { passed += 1 } else { failed += 1; print("FAIL \(l) \(d)") } }

// First line is due at once, then not again inside the period.
check("first.due", PresentEmitGate.isDue(now: 0, lastEmit: nil))
check("first.emit", PresentEmitGate.due(line: "L", now: 0, lastEmit: nil) == (true, 0.0))
check("inside.notDue", PresentEmitGate.isDue(now: 9.999, lastEmit: 0) == false)
check("inside.noEmit", PresentEmitGate.due(line: "L", now: 9.999, lastEmit: 0) == (false, 0.0))
check("atPeriod.due", PresentEmitGate.due(line: "L", now: 10.0, lastEmit: 0) == (true, 10.0))
check("afterPeriod.due", PresentEmitGate.isDue(now: 25.5, lastEmit: 10.0))

// A nil line never arms the period, so an empty window cannot silence the next real line.
check("nil.notDue", PresentEmitGate.due(line: nil, now: 0, lastEmit: nil) == (false, nil))
check("nil.notArmed", PresentEmitGate.due(line: nil, now: 0, lastEmit: 5) == (false, 5.0))
check("nil.thenRealDue", PresentEmitGate.due(line: "L", now: 5.1, lastEmit: 5) == (false, 5.0))
check("nil.realAfterPeriod", PresentEmitGate.due(line: "L", now: 15.0, lastEmit: 5) == (true, 15.0))

// A non-finite tick never emits and never arms.
check("nan.notDue", PresentEmitGate.isDue(now: .nan, lastEmit: nil) == false)
check("nan.noEmit", PresentEmitGate.due(line: "L", now: .nan, lastEmit: nil) == (false, nil))

// The gate owns no sampler: the presenter's sampler is the single truth.
check("gate.hasNoSampler", PresentEmitGate.due(line: "L", now: 0, lastEmit: nil).emit)
check("presentSampler.stillTheSampler", PresentSampler().heartbeatLine(now: 0) == nil)

// The line is the formatter's own.
var s = PresentSampler()
s.noteSubmit(issued: 0, completed: 0.100)
let line = s.heartbeatLine(now: 0.100)
check("line.fromSampler", line == "[gorav] present p95=100.0 over 10 s", "\(String(describing: line))")
check("line.isFormatter", line == GorAVLogLines.presentLine(window: s.window, now: 0.100))
check("gate.passesItThrough", PresentEmitGate.due(line: line, now: 0.100, lastEmit: nil).emit)

// Wiring, secondary: the session asks the presenter, uses its clock, and resets per open.
let here = URL(fileURLWithPath: #filePath)
let root = here.deletingLastPathComponent().deletingLastPathComponent()
let ses = (try? String(contentsOf: root.appendingPathComponent("GorAVEmbeddedShell/GorAVEmbeddedSession.swift"), encoding: .utf8)) ?? ""
let presenter = (try? String(contentsOf: root.appendingPathComponent("GorAVMetalPresenter/core/MetalPresenter.swift"), encoding: .utf8)) ?? ""
check("wiring.read", !ses.isEmpty)
check("wiring.usesPresenterLine", ses.contains("presenter?.presentHeartbeatLine(now: now)"))
check("wiring.usesPresenterClock", ses.contains("let now = CACurrentMediaTime()"))
check("wiring.resetOnOpen", ses.contains("presentHeartbeatLastEmit = nil"))
check("wiring.oneSink", ses.contains("GorAVLogLines.defaultSink(line)"))
check("wiring.noSecondSampler", !ses.contains("PresentSampler()"))

// The source-transition fence: a window holding a sample that STARTED before the switch is
// mixed, and no line is produced from it.
var w = GorAVLogLines.P95Window()
let fence = 100.0
w.add(timestamp: 100.6, duration: 0.05)          // started 100.55, after the fence
check("fence.cleanLine", PresentWindowFence.line(window: w, since: fence, now: 100.6) != nil)
check("fence.isClean", PresentWindowFence.isClean(window: w, since: fence, now: 100.6))

// A delayed old-source callback: it COMPLETES after the switch but its present started before it.
w.add(timestamp: 100.7, duration: 0.9)           // started 99.8, before the fence
check("fence.mixedSuppressed", PresentWindowFence.line(window: w, since: fence, now: 100.7) == nil)
check("fence.mixedNotClean", PresentWindowFence.isClean(window: w, since: fence, now: 100.7) == false)

// Once every sample has left the window there is nothing to print either.
check("fence.staleWindowNoLine", PresentWindowFence.line(window: w, since: fence, now: 111.0) == nil)

// No fence: unchanged behaviour, the formatter's own line.
var plain = GorAVLogLines.P95Window()
plain.add(timestamp: 1.0, duration: 0.100)
check("fence.nilUnchanged", PresentWindowFence.line(window: plain, since: nil, now: 1.0)
      == GorAVLogLines.presentLine(window: plain, now: 1.0))
check("fence.emptyNoLine", PresentWindowFence.line(window: GorAVLogLines.P95Window(), since: 1.0, now: 2.0) == nil)

// A fresh window after the switch is clean and prints the new source alone.
var fresh = GorAVLogLines.P95Window()
fresh.add(timestamp: 100.9, duration: 0.200)
check("fence.freshLine", PresentWindowFence.line(window: fresh, since: fence, now: 100.9)
      == "[gorav] present p95=200.0 over 10 s")

// Wiring: one sampler, fenced at the confirmed transition, reset from the open path.
check("wiring.presenterFence", presenter.contains("PresentWindowFence.line(window: presentSampler.window, since: presentWindowFence, now: now)"))
check("wiring.presenterMarkTransition", presenter.contains("public func markSourceTransition(now: Double = CACurrentMediaTime())"))
check("wiring.presenterResetsSampler", presenter.contains("presentSampler = PresentSampler()"))
check("wiring.sessionMarksTransition", ses.contains("presenter?.markSourceTransition()"))

print("present-heartbeat-tests: \(passed) PASS, \(failed) FAIL")
exit(failed == 0 ? 0 : 1)
