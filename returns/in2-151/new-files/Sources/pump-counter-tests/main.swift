import Foundation
import GorAVPlaybackCore

// 1ns-180 test-first host: pump submitted/refusal counters (card 1ns-180, lab 1ns).
// Written from the public sources of snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// and returns/in2-139, returns/in2-145. NOT_RUN: no toolchain on this machine; in2 compiles and runs.
// liveSubmittedCount and liveRefusalCount are the names in2-151 adds to FramePump
// (public private(set), beside livePresentedCount at PlaybackCore.swift:609).

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool, _ detail: String = "") {
    if ok { passed += 1 } else { failed += 1; print("FAIL \(label)\(detail.isEmpty ? "" : " | \(detail)")") }
}

final class FakeClock: PlaybackClock, @unchecked Sendable {
    var t: Double = 0
    func nowSeconds() -> Double { t }
}

final class GateSink: FrameSink, @unchecked Sendable {
    var rule: (Int) -> Bool = { _ in true }
    var shows = 0
    func show(_ f: SourceFrame) async -> Bool { shows += 1; return rule(shows) }
    func show(_ f: SourceFrame, admission: CancelCommit.AdmissionTicket) async -> Bool { shows += 1; return rule(shows) }
}

final class ScriptedSource: FrameSource, @unchecked Sendable {
    var events: [SourceEvent]
    var i = 0
    init(_ events: [SourceEvent]) { self.events = events }
    func nextEvent() async -> SourceEvent {
        if i < events.count { let e = events[i]; i += 1; return e }
        return .ended(.endOfStream)
    }
}

func frame(_ pts: Double, _ digest: String) -> SourceEvent {
    .frame(SourceFrame(ptsSeconds: pts, durationSeconds: 0.04, digest: digest))
}

func makePump(_ src: any FrameSource, _ sink: any FrameSink, _ clock: FakeClock) -> FramePump {
    FramePump(source: src, sink: sink, clock: clock) { seconds in clock.t += seconds; return true }
}

// C1 reset on open: a freshly constructed pump reports zero counters.
do {
    let clock = FakeClock(); let sink = GateSink(); let src = ScriptedSource([])
    let pump = makePump(src, sink, clock)
    let submitted = await pump.liveSubmittedCount
    let refusal = await pump.liveRefusalCount
    check("C1-open-counters-zero", submitted == 0 && refusal == 0, "submitted=\(submitted) refusal=\(refusal)")
}

// C2 a submitted (accepted) frame increments submitted once, refusal stays 0; existing stats unchanged.
do {
    let clock = FakeClock(); let sink = GateSink(); let src = ScriptedSource([frame(0, "a")])
    let pump = makePump(src, sink, clock)
    let stats = await pump.run()
    let submitted = await pump.liveSubmittedCount
    let refusal = await pump.liveRefusalCount
    check("C2-accepted-increments-submitted-once", submitted == 1 && refusal == 0, "submitted=\(submitted) refusal=\(refusal)")
    check("C2-existing-stats-unchanged", stats.shown == 1 && stats.fencedShows == 0 && sink.shows == 1,
          "shown=\(stats.shown) fenced=\(stats.fencedShows) sinkShows=\(sink.shows)")
}

// C3 a refused frame increments refusal once and never submitted; existing stats unchanged.
do {
    let clock = FakeClock(); let sink = GateSink(); sink.rule = { _ in false }
    let src = ScriptedSource([frame(0, "a")])
    let pump = makePump(src, sink, clock)
    let stats = await pump.run()
    let submitted = await pump.liveSubmittedCount
    let refusal = await pump.liveRefusalCount
    check("C3-refused-increments-refusal-once", refusal == 1 && submitted == 0, "refusal=\(refusal) submitted=\(submitted)")
    check("C3-existing-stats-unchanged", stats.shown == 0 && stats.fencedShows == 1 && sink.shows == 1,
          "shown=\(stats.shown) fenced=\(stats.fencedShows)")
}

// C4 mixed run partitions: first frame accepted, second refused.
do {
    let clock = FakeClock(); let sink = GateSink(); sink.rule = { n in n == 1 }
    let src = ScriptedSource([frame(0, "a"), frame(0.04, "b")])
    let pump = makePump(src, sink, clock)
    _ = await pump.run()
    let submitted = await pump.liveSubmittedCount
    let refusal = await pump.liveRefusalCount
    check("C4-mixed-partition", submitted == 1 && refusal == 1 && sink.shows == 2,
          "submitted=\(submitted) refusal=\(refusal)")
}

// C5 counters reset on seek: a mid-run resetPresentation zeroes both counters;
// only post-seek shows count. Source resets between its two frames.
do {
    final class ResetSource: FrameSource, @unchecked Sendable {
        var pump: FramePump?
        var calls = 0
        func nextEvent() async -> SourceEvent {
            calls += 1
            if calls == 1 { return .frame(SourceFrame(ptsSeconds: 0, durationSeconds: 0.04, digest: "pre")) }
            if calls == 2 {
                _ = await pump!.resetPresentation()
                return .frame(SourceFrame(ptsSeconds: 0.1, durationSeconds: 0.04, digest: "post"))
            }
            return .ended(.endOfStream)
        }
    }
    let clock = FakeClock(); let sink = GateSink(); let src = ResetSource()
    let pump = makePump(src, sink, clock)
    src.pump = pump
    _ = await pump.run()
    let submitted = await pump.liveSubmittedCount
    let refusal = await pump.liveRefusalCount
    check("C5-reset-on-seek-zeroes", submitted == 1 && refusal == 0 && sink.shows == 2,
          "submitted=\(submitted) (pre-seek show must not survive the reset)")
}

// C6 defaults leave existing behaviour unchanged: landing-path instrumentation intact.
do {
    let clock = FakeClock(); let sink = GateSink(); sink.rule = { _ in false }
    let src = ScriptedSource([frame(6, "a")])
    let pump = makePump(src, sink, clock)
    _ = await pump.resetPresentation(seekLandingTarget: 5)
    _ = await pump.run()
    let r6 = await pump.liveRefusalCount, s6 = await pump.liveSubmittedCount
    let fs6 = await pump.liveSeekLandingFencedShows, fk6 = await pump.liveSeekLandingFencedSinkFalse, p6 = await pump.livePresentedCount
    check("C6-landing-refusal-counted", r6 == 1 && s6 == 0)
    check("C6-existing-landing-counters-unchanged", fs6 == 1 && fk6 == 1 && p6 == 0)
}
do {
    let clock = FakeClock(); let sink = GateSink()
    let src = ScriptedSource([frame(6, "a")])
    let pump = makePump(src, sink, clock)
    _ = await pump.resetPresentation(seekLandingTarget: 5)
    _ = await pump.run()
    let s7 = await pump.liveSubmittedCount, p7 = await pump.livePresentedCount, r7 = await pump.liveRefusalCount
    check("C6b-landing-accepted-counted", s7 == 1 && p7 == 1 && r7 == 0)
}

// C7 counters are readable while the pump is parked inside nextEvent (no blocking of the pump).
do {
    final class BlockingSource: FrameSource, @unchecked Sendable {
        var enteredSecond = false
        var release: CheckedContinuation<SourceEvent, Never>?
        var calls = 0
        func nextEvent() async -> SourceEvent {
            calls += 1
            if calls == 1 { return .frame(SourceFrame(ptsSeconds: 0, durationSeconds: 0.04, digest: "a")) }
            if calls == 2 {
                enteredSecond = true
                return await withCheckedContinuation { cc in release = cc }
            }
            return .ended(.endOfStream)
        }
    }
    let clock = FakeClock(); let sink = GateSink(); let src = BlockingSource()
    let pump = makePump(src, sink, clock)
    let run = Task { await pump.run() }
    while !src.enteredSecond { try? await Task.sleep(nanoseconds: 1_000_000) }
    let submitted = await pump.liveSubmittedCount
    let refusal = await pump.liveRefusalCount
    check("C7-readable-while-pump-blocked", submitted == 1 && refusal == 0,
          "submitted=\(submitted) read returned with the pump parked in nextEvent")
    src.release?.resume(returning: .ended(.endOfStream))
    _ = await run.value
}

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
