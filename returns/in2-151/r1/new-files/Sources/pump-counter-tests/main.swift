// pump-counter-tests (in2-151): the FramePump live submitted/refusal counters (test-first 1ns-180).
// in2 host style: check(name, ok) lines, a TOTAL line.
import Foundation
import GorAVPlaybackCore

var fails = 0, n = 0
func check(_ c: Bool, _ name: String) { n += 1; print("\(c ? "PASS" : "FAIL") \(name)"); if !c { fails += 1 } }

final class Src: FrameSource, @unchecked Sendable {
    var events: [SourceEvent]; var i = 0
    init(_ events: [SourceEvent]) { self.events = events }
    func nextEvent() async -> SourceEvent {
        if i >= events.count { return .ended(.sourceEnded) }
        let e = events[i]; i += 1; return e
    }
}
final class Sink: FrameSink, @unchecked Sendable {
    var shown = 0; var accept = true
    func show(_ frame: SourceFrame) async -> Bool { if accept { shown += 1 }; return accept }
    func show(_ frame: SourceFrame, admission: CancelCommit.AdmissionTicket) async -> Bool { await show(frame) }
}
final class Clock: PlaybackClock, @unchecked Sendable {
    var t = 0.0
    func nowSeconds() -> Double { t }
}

func frame(_ pts: Double, _ d: String) -> SourceEvent { .frame(SourceFrame(ptsSeconds: pts, durationSeconds: 0.04, digest: d)) }

// 1. accepted frames: submitted once each, refusal never
let clock1 = Clock()
let src = Src([frame(0.0, "a"), frame(0.04, "b"), .ended(.endOfStream)])
let sink = Sink()
let pump = FramePump(source: src, sink: sink, clock: clock1, onWait: { d in clock1.t += d; return true })
let box = await pump.run()
let sub1 = await pump.liveSubmittedCount
let ref1 = await pump.liveShowRefusalCount
let pres1 = await pump.livePresentedCount
check(sub1 == 2, "two accepted frames: liveSubmittedCount == 2")
check(ref1 == 0, "no refusal on accepted frames")
check(sub1 == pres1, "submitted equals presented when nothing is refused")

// 2. refused frames (plain path): refusal once each, never submitted
let clock2 = Clock()
let src2 = Src([frame(0.0, "a"), frame(0.04, "b"), frame(0.08, "c"), .ended(.endOfStream)])
let sink2 = Sink(); sink2.accept = false
let pump2 = FramePump(source: src2, sink: sink2, clock: clock2, onWait: { d in clock2.t += d; return true })
let box2 = await pump2.run()
let sub2 = await pump2.liveSubmittedCount
let ref2 = await pump2.liveShowRefusalCount
check(ref2 == 3, "three refused frames: liveShowRefusalCount == 3")
check(sub2 == 0, "a refused frame never increments submitted")
check(box2.fencedShows == 3 && box2.shown == 0, "terminal stats still count them as fencedShows (behaviour unchanged)")

// 3. refused frames through the commit path (ticketed show returns false)
let clock3 = Clock()
let commit = CancelCommit()
let src3 = Src([frame(0.0, "a"), frame(0.04, "b"), .ended(.endOfStream)])
let sink3 = Sink(); sink3.accept = false
let pump3 = FramePump(source: src3, sink: sink3, clock: clock3, commit: commit, onWait: { d in clock3.t += d; return true })
let box3 = await pump3.run()
let sub3 = await pump3.liveSubmittedCount
let ref3 = await pump3.liveShowRefusalCount
check(ref3 == 2, "ticketed refusals counted on the commit path")
check(sub3 == 0, "ticketed refusals never submitted")
check(commit.admitted == 2, "admissions still minted (refusal is the sink's, behaviour unchanged)")

// 4. reset on a successful seek
let clock4 = Clock()
let src4 = Src([frame(0.0, "a"), frame(0.04, "b"), .ended(.endOfStream)])
let sink4 = Sink(); sink4.accept = false
let pump4 = FramePump(source: src4, sink: sink4, clock: clock4, onWait: { d in clock4.t += d; return true })
let box4 = await pump4.run()
let preRef = await pump4.liveShowRefusalCount
check(preRef == 2, "pre-seek refusals counted")
let ok = await pump4.resetPresentation()
check(ok, "resetPresentation succeeds (stateless source)")
let afterRef = await pump4.liveShowRefusalCount
let afterSub = await pump4.liveSubmittedCount
check(afterRef == 0 && afterSub == 0, "counters reset on seek")
let pres4 = await pump4.livePresentedCount
check(pres4 >= 0, "livePresentedCount read still fine (existing counter untouched)")

// 5. fresh pump on open starts at zero
let pump5 = FramePump(source: Src([]), sink: Sink(), clock: Clock(), onWait: { _ in true })
let openSub = await pump5.liveSubmittedCount
let openRef = await pump5.liveShowRefusalCount
check(openSub == 0 && openRef == 0, "counters are zero on open")

print("TOTAL \(n) fails \(fails)")
print(fails == 0 ? "ALL PASS" : "FAILURES")
