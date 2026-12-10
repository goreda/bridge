// stale-pull-tests (in2-160): the pump's live stale-pull counter that feeds the gate poll's stalePulls input.
import Foundation
import GorAVPlaybackCore
var fails = 0, n = 0
func check(_ c: Bool, _ name: String) { n += 1; print("\(c ? "PASS" : "FAIL") \(name)"); if !c { fails += 1 } }
final class Sink: FrameSink, @unchecked Sendable {
    func show(_ frame: SourceFrame) async -> Bool { true }
    func show(_ frame: SourceFrame, admission: CancelCommit.AdmissionTicket) async -> Bool { true }
}
final class Clock: PlaybackClock, @unchecked Sendable { func nowSeconds() -> Double { 0 } }
// A source that seeks (resetPresentation) while its own pull is in flight: the returned frame is stale by design.
final class ResetSource: FrameSource, @unchecked Sendable {
    var pump: FramePump?; var calls = 0
    func nextEvent() async -> SourceEvent {
        calls += 1
        if calls == 1 { _ = await pump!.resetPresentation(); return .frame(SourceFrame(ptsSeconds: 0.0, durationSeconds: 0.04, digest: "old")) }
        return .ended(.endOfStream)
    }
}
let src = ResetSource()
let pump = FramePump(source: src, sink: Sink(), clock: Clock(), onWait: { _ in true })
src.pump = pump
let before = await pump.liveStalePullCount
check(before == 0, "zero on open")
let st = await pump.run()
let live = await pump.liveStalePullCount
check(st.seekStalePulls == 1, "terminal stats count one stale pull")
check(live == 1, "live stale-pull counter counts the same fence")
check(live == st.seekStalePulls, "live counter equals the terminal stat")
check(st.shown == 0, "the fenced frame was never shown")
_ = await pump.resetPresentation()
let after = await pump.liveStalePullCount
check(after == 0, "restarts on a successful seek")
// an ordinary run does not move it
let clean = FramePump(source: { let s = ResetSource(); s.calls = 1; return s }(), sink: Sink(), clock: Clock(), onWait: { _ in true })
_ = await clean.run()
let c0 = await clean.liveStalePullCount
check(c0 == 0, "no stale fence, no count")
print("TOTAL \(n) fails \(fails)"); print(fails == 0 ? "ALL PASS" : "FAILURES")
