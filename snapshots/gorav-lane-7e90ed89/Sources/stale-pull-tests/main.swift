// stale-pull-tests: the pump's live stale-fence counter and the gate poll's
// stalePulls input built from it. The counter is cumulative like every other
// live pump counter, so the seek adapter turns it into a per-seek delta.
import Foundation
import GorAVCore
import GorAVPlaybackCore

var fails = 0, n = 0
func check(_ c: Bool, _ name: String) { n += 1; print("\(c ? "PASS" : "FAIL") \(name)"); if !c { fails += 1 } }

final class Sink: FrameSink, @unchecked Sendable {
    func show(_ frame: SourceFrame) async -> Bool { true }
    func show(_ frame: SourceFrame, admission: CancelCommit.AdmissionTicket) async -> Bool { true }
}
final class Clock: PlaybackClock, @unchecked Sendable { func nowSeconds() -> Double { 0 } }

// A source that seeks (resetPresentation) while its own pull is in flight: the
// returned frame is stale by design and the pump fences it.
final class ResetSource: FrameSource, @unchecked Sendable {
    var pump: FramePump?; var calls = 0
    func nextEvent() async -> SourceEvent {
        calls += 1
        if calls == 1 {
            _ = await pump!.resetPresentation()
            return .frame(SourceFrame(ptsSeconds: 0.0, durationSeconds: 0.04, digest: "old"))
        }
        return .ended(.endOfStream)
    }
}

let src = ResetSource()
let pump = FramePump(source: src, sink: Sink(), clock: Clock(), onWait: { _ in true })
src.pump = pump
check(await pump.liveStalePullCount == 0, "zero on open")
let st = await pump.run()
let live = await pump.liveStalePullCount
check(st.seekStalePulls == 1, "terminal stats count one stale pull")
check(live == 1, "live stale-pull counter counts the same fence")
check(live == st.seekStalePulls, "live counter equals the terminal stat")
check(st.shown == 0, "the fenced frame was never shown")

// Cumulative, like the other live counters: a seek does not move it backwards.
_ = await pump.resetPresentation()
check(await pump.liveStalePullCount == live, "a seek does not rewind the counter")

// The adapter turns the cumulative count into a per-seek delta for the poll.
var adapter = SeekTagAdapter()
let base = SeekTagAdapter.Counters(shown: 0, submitted: 0, nilSubmitIDs: 0, refusalCount: 0,
                                   stalePulls: await pump.liveStalePullCount)
let begin = adapter.beginSeek(seconds: 4, cumulative: base)
let raised = SeekTagAdapter.Counters(shown: 0, submitted: 0, nilSubmitIDs: 0, refusalCount: 0,
                                     stalePulls: base.stalePulls + 1)
let r = adapter.poll(cumulative: raised, cancelled: false, elapsedSeconds: 0.1, capturedTag: begin.tag)
if case .accepted(let feed) = r, case .gatePoll(let poll, _) = feed.event {
    check(poll.stalePulls == 1, "the gate poll sees the delta since the seek")
} else {
    check(false, "the gate poll sees the delta since the seek")
}

// An ordinary run never moves it.
let quiet = ResetSource(); quiet.calls = 1
let clean = FramePump(source: quiet, sink: Sink(), clock: Clock(), onWait: { _ in true })
_ = await clean.run()
check(await clean.liveStalePullCount == 0, "no stale fence, no count")

print("TOTAL \(n) fails \(fails)"); print(fails == 0 ? "ALL PASS" : "FAILURES")
exit(fails == 0 ? 0 : 1)
