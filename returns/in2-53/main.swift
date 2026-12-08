import Foundation
nonisolated(unsafe) var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
typealias C = SeekTagAdapter.Counters

// 1. tag minted once per seek, in order, and the mirror equals the real machine
var a = SeekTagAdapter()
var m = SeekLandingStateMachine()
check(a.currentTag == nil, "no tag before the first seek")
let b1 = a.beginSeek(seconds: 8, cumulative: C(shown: 100, submitted: 120, nilSubmitIDs: 0, refusalCount: 3, stalePulls: 1))
_ = m.advance(b1.event)
check(b1.tag.seek == 1 && b1.tag.machineGeneration == 1, "first seek mints tag 1")
check(b1.tag.machineGeneration == m.generation, "tag.machineGeneration equals the machine's generation", "\(m.generation)")
check(a.currentTag == b1.tag && a.currentTag == a.currentTag, "tag is stable until the next seek")
check(b1.event == .beginSeek(seconds: 8), "begin event is beginSeek(seconds:)")
let b2probe = a.late(.videoCommitted, capturedTag: b1.tag)
check(b2probe.feed?.taggedGeneration == 1, "closure event with the current tag passes with the machine tag")
check(m.advance(b2probe.feed!.event, taggedGeneration: b2probe.feed!.taggedGeneration) == [.awaitFrame0Gate], "machine accepts the adapter's feed")

// 2. late event after a new seek is dropped (adapter reason) and the machine would drop it too
let b2 = a.beginSeek(seconds: 12, cumulative: C(shown: 150, submitted: 190, nilSubmitIDs: 0, refusalCount: 5, stalePulls: 2))
_ = m.advance(b2.event)
check(b2.tag.seek == 2 && b2.tag.machineGeneration == m.generation, "second seek mints tag 2, mirror still equals the machine", "\(m.generation)")
let late = a.late(.videoCommitted, capturedTag: b1.tag)
check(late.drop == .staleTag(eventSeek: 1, currentSeek: 2), "late event of seek 1 dropped with staleTag", "\(late)")
let machineDirect = m.advance(.videoCommitted, taggedGeneration: b1.tag.machineGeneration)
check(machineDirect.isEmpty && m.phase == .seeking, "machine independently drops the same stale tag (second line of defence)")
let latePoll = a.poll(cumulative: C(shown: 160), cancelled: false, elapsedSeconds: 0.2, capturedTag: b1.tag)
check(latePoll.drop == .staleTag(eventSeek: 1, currentSeek: 2), "late poll of seek 1 dropped with staleTag")
check(a.lastSeen == C(shown: 150, submitted: 190, nilSubmitIDs: 0, refusalCount: 5, stalePulls: 2), "a dropped stale poll does not move the counters")

// 3. baseline delta across two seeks
var a2 = SeekTagAdapter()
let s1 = a2.beginSeek(seconds: 1, cumulative: C(shown: 100, submitted: 120, nilSubmitIDs: 1, refusalCount: 3, stalePulls: 4))
let p1 = a2.poll(cumulative: C(shown: 103, submitted: 125, nilSubmitIDs: 1, refusalCount: 3, stalePulls: 6), cancelled: false, elapsedSeconds: 0.1, capturedTag: s1.tag)
var d1: Frame0Poll? = nil
if case .gatePoll(let p, _)? = p1.feed?.event { d1 = p }
check(d1 == Frame0Poll(tornDown: false, cancelled: false, shown: 3, submitted: 5, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 2), "seek 1 delta = reading - baseline", "\(String(describing: d1))")
let s2 = a2.beginSeek(seconds: 2, cumulative: C(shown: 180, submitted: 200, nilSubmitIDs: 2, refusalCount: 9, stalePulls: 7))
let p2 = a2.poll(cumulative: C(shown: 181, submitted: 204, nilSubmitIDs: 2, refusalCount: 12, stalePulls: 7), cancelled: false, elapsedSeconds: 0.1, capturedTag: s2.tag)
var d2: Frame0Poll? = nil
if case .gatePoll(let p, _)? = p2.feed?.event { d2 = p }
check(d2 == Frame0Poll(tornDown: false, cancelled: false, shown: 1, submitted: 4, nilSubmitIDs: 0, refusalCount: 3, stalePulls: 0), "seek 2 delta uses the seek 2 baseline, not seek 1", "\(String(describing: d2))")
check(p2.feed?.taggedGeneration == 2, "poll feed carries the seek 2 machine tag")
let p2b = a2.poll(cumulative: C(shown: 181, submitted: 204, nilSubmitIDs: 2, refusalCount: 12, stalePulls: 7), cancelled: true, elapsedSeconds: 0.2, capturedTag: s2.tag)
if case .gatePoll(let p, _)? = p2b.feed?.event { check(p.cancelled && p.shown == 1, "cancelled flag passes through, same counters same delta") } else { check(false, "cancelled poll accepted") }

// 4. counter reset handled
var a3 = SeekTagAdapter()
let r1 = a3.beginSeek(seconds: 1, cumulative: C(shown: 100, submitted: 120, nilSubmitIDs: 0, refusalCount: 3, stalePulls: 0))
let pr = a3.poll(cumulative: C(shown: 5, submitted: 7, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), cancelled: false, elapsedSeconds: 0.1, capturedTag: r1.tag)
check(pr.drop == .counterWentBackwards(field: "shown", was: 100, now: 5), "counter reset: poll dropped with the field and values", "\(pr)")
let pr2 = a3.poll(cumulative: C(shown: 7, submitted: 9, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), cancelled: false, elapsedSeconds: 0.2, capturedTag: r1.tag)
var dr: Frame0Poll? = nil
if case .gatePoll(let p, _)? = pr2.feed?.event { dr = p }
check(dr?.shown == 7 && dr?.submitted == 9, "after a reset the next poll counts since the reset (baseline restarts at zero)", "\(String(describing: dr))")
let one = a3.beginSeek(seconds: 3, cumulative: C(shown: 7, submitted: 9))
let neg = a3.poll(cumulative: C(shown: 7, submitted: 8), cancelled: false, elapsedSeconds: 0, capturedTag: one.tag)
check(neg.drop == .counterWentBackwards(field: "submitted", was: 9, now: 8), "a single field going backwards is enough to drop")
// delta is never negative on accepted polls
check(d1!.shown >= 0 && d2!.shown >= 0 && dr!.shown >= 0, "accepted deltas are never negative")

// 5. teardown applies to every generation
var a4 = SeekTagAdapter()
var m4 = SeekLandingStateMachine()
let t0 = a4.teardown(cumulative: C(), elapsedSeconds: 0)
check(t0.drop == .noSeekInFlight && a4.tornDown, "teardown before any seek: nothing to feed, flag remembered")
let t1 = a4.beginSeek(seconds: 1, cumulative: C(shown: 10, submitted: 12))
_ = m4.advance(t1.event)
let first = a4.poll(cumulative: C(shown: 10, submitted: 12), cancelled: false, elapsedSeconds: 0.1, capturedTag: t1.tag)
if case .gatePoll(let p, _)? = first.feed?.event { check(p.tornDown, "a later seek's polls carry tornDown from the earlier teardown") } else { check(false, "poll accepted") }
let t2 = a4.beginSeek(seconds: 2, cumulative: C(shown: 10, submitted: 12))
_ = m4.advance(t2.event)
let td = a4.teardown(cumulative: C(shown: 10, submitted: 15), elapsedSeconds: 0.3)
check(td.feed?.taggedGeneration == t2.tag.machineGeneration, "teardown is fed to the CURRENT generation, never dropped as stale", "\(td)")
if let f = td.feed { _ = m4.advance(.videoCommitted, taggedGeneration: t2.tag.machineGeneration)
    let fx = m4.advance(f.event, taggedGeneration: f.taggedGeneration)
    check(m4.phase == .rearmedLanding && fx == [.resetRingForSeek], "machine takes the teardown poll with submitted frames as the supported nil-anchor shape", "\(m4.phase)") }
let tdOld = a4.late(.cancelRequested, capturedTag: t1.tag)
check(tdOld.drop == .staleTag(eventSeek: 1, currentSeek: 2), "teardown does not make other old-seek events valid")

// 6. no seek in flight
let fresh = SeekTagAdapter()
check(fresh.late(.videoCommitted, capturedTag: .init(seek: 1, machineGeneration: 1)).drop == .noSeekInFlight, "event before any seek dropped: noSeekInFlight")

// 7. replay of the packet's RUN5 shape through adapter + machine
var a5 = SeekTagAdapter(), m5 = SeekLandingStateMachine()
let g = a5.beginSeek(seconds: 8, cumulative: C(shown: 50, submitted: 60, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0))
var fx: [SeekLegEffect] = []
fx += m5.advance(g.event)
fx += m5.advance(a5.late(.videoCommitted, capturedTag: g.tag).feed!.event, taggedGeneration: g.tag.machineGeneration)
_ = a5.teardown(cumulative: C(shown: 50, submitted: 62, stalePulls: 1), elapsedSeconds: 0.4)
let tp = a5.poll(cumulative: C(shown: 50, submitted: 62, stalePulls: 1), cancelled: false, elapsedSeconds: 0.4, capturedTag: g.tag).feed!
fx += m5.advance(tp.event, taggedGeneration: tp.taggedGeneration)
check(m5.phase == .rearmedLanding, "RUN5 shape through the adapter re-arms (cumulative counters turned into deltas)", "\(m5.phase)")

// ---- in2-18 additions ----
// (1) video feeds
var av = SeekTagAdapter(), mv = SeekLandingStateMachine()
let v0 = av.videoFeed(.committedAndReset, capturedTag: .init(seek: 1, machineGeneration: 1))
check(v0.drop == .noSeekInFlight, "video feed before any seek: noSeekInFlight")
let vb = av.beginSeek(seconds: 4, cumulative: C())
_ = mv.advance(vb.event)
let vc = av.videoFeed(.committedAndReset, capturedTag: vb.tag)
check(vc.feed == .init(event: .videoCommitted, taggedGeneration: vb.tag.machineGeneration), "committedAndReset -> tagged videoCommitted", "\(vc)")
check(mv.advance(vc.feed!.event, taggedGeneration: vc.feed!.taggedGeneration) == [.awaitFrame0Gate] && mv.phase == .gating, "machine takes videoCommitted: gating, awaitFrame0Gate")
var av2 = SeekTagAdapter(), mv2 = SeekLandingStateMachine()
let vb2 = av2.beginSeek(seconds: 4, cumulative: C()); _ = mv2.advance(vb2.event)
let vn = av2.videoFeed(.noChange, capturedTag: vb2.tag)
check(vn.feed == .init(event: .videoRefused, taggedGeneration: vb2.tag.machineGeneration), "noChange -> tagged videoRefused", "\(vn)")
check(mv2.advance(vn.feed!.event, taggedGeneration: vn.feed!.taggedGeneration) == [.resumeProducerIntact] && mv2.phase == .idle, "machine takes videoRefused: idle, resumeProducerIntact")
let vo = av2.videoFeed(.other, capturedTag: vb2.tag)
check(vo.drop == .outcomeHasNoMachineEvent(.other), "other outcome: dropped, outcomeHasNoMachineEvent", "\(vo)")
let vb3 = av2.beginSeek(seconds: 5, cumulative: C()); _ = mv2.advance(vb3.event)
check(av2.videoFeed(.committedAndReset, capturedTag: vb2.tag).drop == .staleTag(eventSeek: 1, currentSeek: 2), "stale committedAndReset dropped with staleTag")
check(av2.videoFeed(.noChange, capturedTag: vb2.tag).drop == .staleTag(eventSeek: 1, currentSeek: 2), "stale noChange dropped with staleTag")
check(av2.videoFeed(.other, capturedTag: vb2.tag).drop == .staleTag(eventSeek: 1, currentSeek: 2), "stale other reports staleTag first, not the unmapped outcome")
check(av2.videoFeed(.committedAndReset, capturedTag: vb3.tag).feed?.taggedGeneration == 2, "current seek 2 committedAndReset passes with machine tag 2")
var mp = SeekLandingStateMachine(parkedVideo: true), ap = SeekTagAdapter()
let pb = ap.beginSeek(seconds: 1, cumulative: C()); _ = mp.advance(pb.event)
let pf = ap.videoFeed(.committedAndReset, capturedTag: pb.tag).feed!
check(mp.advance(pf.event, taggedGeneration: pf.taggedGeneration) == [.resetRingForSeek] && mp.phase == .rearmedLanding, "parked seek: videoCommitted reaches rearmedLanding (wiring rows 4, 21 live)")
// (2) elapsed helper
check(SeekTagAdapter.elapsedSeconds(seconds: 10, attoseconds: 0) == 10.0, "elapsed 10 s + 0 = 10.0 exactly")
check(SeekTagAdapter.elapsedSeconds(seconds: 10, attoseconds: 1_000_000_000) > 10.0, "elapsed 10 s + 1 ns is above 10.0")
check(SeekTagAdapter.elapsedSeconds(seconds: 10, attoseconds: 1_000_000_000) == 10.000000001, "elapsed 10 s + 1 ns == 10.000000001")
check(SeekTagAdapter.elapsedSeconds(seconds: 9, attoseconds: 999_999_999_000_000_000) < 10.0, "elapsed 9.999999999 s is below 10.0")
check(SeekTagAdapter.elapsedSeconds(seconds: 0, attoseconds: 500_000_000_000_000_000) == 0.5, "elapsed 0 s + 0.5 s = 0.5 (sub-second kept)")
check(SeekTagAdapter.elapsedSeconds(Duration.seconds(10)) == 10.0, "Duration.seconds(10) -> 10.0")
check(SeekTagAdapter.elapsedSeconds(Duration.seconds(10) + Duration.nanoseconds(1)) == 10.000000001, "Duration 10 s + 1 ns -> 10.000000001")
check(SeekTagAdapter.elapsedSeconds(Duration.milliseconds(250)) == 0.25, "Duration 250 ms -> 0.25")
check(SeekTagAdapter.elapsedSeconds(seconds: 10, attoseconds: 1) == 10.0, "documented limit: 10 s + 1 attosecond is not distinguishable from 10.0 in a Double")
check(SeekTagAdapter.elapsedSeconds(Duration.seconds(-2) + Duration.milliseconds(-500)) == -2.5, "negative duration stays negative (-2.5)")
// (3) strict 10.0 deadline end to end, elapsed from Duration components
var ad = SeekTagAdapter(), md = SeekLandingStateMachine(parkedVideo: true)
let db = ad.beginSeek(seconds: 1, cumulative: C()); _ = md.advance(db.event)
let df = ad.videoFeed(.committedAndReset, capturedTag: db.tag).feed!; _ = md.advance(df.event, taggedGeneration: df.taggedGeneration)
_ = md.advance(.ringResetDone, taggedGeneration: db.tag.machineGeneration)
let atWindow = ad.late(.tick(elapsedSeconds: SeekTagAdapter.elapsedSeconds(Duration.seconds(10))), capturedTag: db.tag).feed!
check(md.advance(atWindow.event, taggedGeneration: atWindow.taggedGeneration).isEmpty && md.phase == .rearmedLanding, "tick at exactly 10.0 (from Duration) still waits")
let past = ad.late(.tick(elapsedSeconds: SeekTagAdapter.elapsedSeconds(seconds: 10, attoseconds: 1_000_000_000)), capturedTag: db.tag).feed!
let pastFx = md.advance(past.event, taggedGeneration: past.taggedGeneration)
check(md.phase == .failed(reason: "landingTimeout") && pastFx.contains(.failSeek(reason: "landingTimeout")), "tick at 10.000000001 fails landingTimeout", "\(md.phase)")
let justBefore = SeekTagAdapter.elapsedSeconds(seconds: 9, attoseconds: 999_999_999_000_000_000)
var mj = SeekLandingStateMachine(parkedVideo: true); var aj = SeekTagAdapter()
let jb = aj.beginSeek(seconds: 1, cumulative: C()); _ = mj.advance(jb.event); _ = mj.advance(.videoCommitted, taggedGeneration: jb.tag.machineGeneration); _ = mj.advance(.ringResetDone, taggedGeneration: jb.tag.machineGeneration)
check(mj.advance(.tick(elapsedSeconds: justBefore), taggedGeneration: jb.tag.machineGeneration).isEmpty && mj.phase == .rearmedLanding, "tick at 9.999999999 still waits")
check(SeekTagAdapter.elapsedSeconds(seconds: 10, attoseconds: 0) == Double(10) , "whole-seconds-only path (what the wiring note used) agrees at exact seconds")
check(Double(Duration.seconds(10).components.seconds) + 0 == 10.0 && Double((Duration.seconds(10) + Duration.nanoseconds(1)).components.seconds) == 10.0, "whole-seconds-only path loses the nanosecond: 10 s + 1 ns reads 10.0 (the gap this helper closes)")

// the machine's own suite still passes with the same file
let machineFailures = SeekLandingTests.run()
check(machineFailures == 0, "SeekLandingStateMachine r3 suite still ALL PASS in the same build")
print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")

// ===== r4 (in2-32): strict landing deadline on an integer (seconds, attoseconds) pair =====
typealias M4 = SeekLandingStateMachine
let timeoutFx: [SeekLegEffect] = [.failSeek(reason: "landingTimeout"), .reportAudioState(unmuted: true)]
let failedTimeout = SeekLegPhase.failed(reason: "landingTimeout")
func rearmed(window: Double = 10.0) -> M4 {
    var x = M4(gateWindowSeconds: window, parkedVideo: true)
    _ = x.adv(.beginSeek(seconds: 8.0)); _ = x.adv(.videoCommitted)
    return x
}
func awaitingAudio() -> M4 {
    var x = M4()
    _ = x.adv(.beginSeek(seconds: 8.0)); _ = x.adv(.videoCommitted)
    _ = x.adv(.gatePoll(Frame0Poll(tornDown: false, cancelled: false, shown: 1, submitted: 1, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), elapsedSeconds: 0.1))
    _ = x.adv(.ringResetDone)
    return x
}
nonisolated(unsafe) var table4: [(String, String, String)] = []
func rec4(_ n: String, _ input: String, _ phase: SeekLegPhase) { table4.append((n, input, "\(phase)")) }
var r = rearmed()
check(r.phase == .rearmedLanding, "fixture machine is in rearmedLanding")
let a1 = r.advanceExactTick(seconds: 10, attoseconds: 1, taggedGeneration: r.generation); rec4("10 s + 1 as", "(10, 1)", r.phase)
check(a1.effects == timeoutFx && !a1.refused && r.phase == failedTimeout, "10 s + 1 attosecond is past the deadline (landingTimeout)", "\(r.phase)")
r = rearmed(); let a0 = r.advanceExactTick(seconds: 10, attoseconds: 0, taggedGeneration: r.generation); rec4("10 s + 0", "(10, 0)", r.phase)
check(a0.effects.isEmpty && !a0.refused && r.phase == .rearmedLanding, "10 s + 0 is not past the deadline (still waiting)")
r = rearmed(); let am = r.advanceExactTick(seconds: 9, attoseconds: 999_999_999_999_999_999, taggedGeneration: r.generation)
check(am.effects.isEmpty && r.phase == .rearmedLanding, "9 s + 999999999999999999 as still waits"); rec4("9 s + .999.. as", "(9, 999999999999999999)", r.phase)
r = rearmed(); let an = r.advanceExactTick(seconds: 10, attoseconds: 1_000_000_000, taggedGeneration: r.generation); rec4("10 s + 1 ns", "(10, 1e9)", r.phase)
check(an.effects == timeoutFx, "10 s + 1 ns is past the deadline")
r = rearmed(); _ = r.advanceExactTick(seconds: 11, attoseconds: 0, taggedGeneration: r.generation); check(r.phase == failedTimeout, "11 s fails")
r = rearmed(); _ = r.advanceExactTick(seconds: 0, attoseconds: 0, taggedGeneration: r.generation); check(r.phase == .rearmedLanding, "0 s waits")
// awaitingAudioLanding: same deadline
var w = awaitingAudio(); check(w.phase == .awaitingAudioLanding, "fixture machine is in awaitingAudioLanding")
check(w.advanceExactTick(seconds: 10, attoseconds: 0, taggedGeneration: w.generation).effects.isEmpty && w.phase == .awaitingAudioLanding, "awaitingAudioLanding: 10 s + 0 waits")
let wf = w.advanceExactTick(seconds: 10, attoseconds: 1, taggedGeneration: w.generation); rec4("awaiting, 10 s + 1 as", "(10, 1)", w.phase)
check(wf.effects == timeoutFx && w.phase == failedTimeout, "awaitingAudioLanding: 10 s + 1 attosecond fails, effects identical")
// Duration
r = rearmed(); let d10 = Duration.seconds(10); let dc = d10.components
check(r.advanceExactTick(seconds: dc.seconds, attoseconds: dc.attoseconds, taggedGeneration: r.generation).effects.isEmpty, "Duration.seconds(10) components wait")
let d10p = Duration.seconds(10) + Duration.nanoseconds(1); let dcp = d10p.components
check(r.advanceExactTick(seconds: dcp.seconds, attoseconds: dcp.attoseconds, taggedGeneration: r.generation).effects == timeoutFx, "10 s + 1 ns from Duration components fails")
check(ExactElapsed(d10) == ExactElapsed(seconds: 10, attoseconds: 0) && ExactElapsed(d10p)! > ExactElapsed(d10)!, "ExactElapsed from a Duration, ordering")
// wrapper: equals the old Double result
func legacyFails(_ e: Double) -> Bool { e > 10.0 }
var sweepOK = true; var sweepN = 0
var vals: [Double] = [0, 0.5, 9.99, 10.0, 10.001, 11, 99, 1e6, 10.0.nextDown, 10.0.nextUp, 9.999999999999998, 10.000000000000002]
var seed: UInt64 = 99; for _ in 0..<3000 { seed = seed &* 6364136223846793005 &+ 1442695040888963407; vals.append(Double(seed >> 11) / Double(1 << 53) * 20) }
for v in vals { var x = rearmed(); let fx = x.adv(.tick(elapsedSeconds: v)); sweepN += 1
    let failed = x.phase == failedTimeout
    if failed != legacyFails(v) || (failed && fx != timeoutFx) || (!failed && !fx.isEmpty) { sweepOK = false; print("MISMATCH \(v)") } }
check(sweepOK, "wrapper .tick(elapsedSeconds:) equals the old Double compare on \(sweepN) values (incl. 10.0, the Doubles next to 10.0)")
r = rearmed(); let w10 = r.adv(.tick(elapsedSeconds: 10.0)); rec4("wrapper 10.0", "tick(10.0)", r.phase)
check(w10.isEmpty && r.phase == .rearmedLanding, "wrapper at 10.0 equals the old result: waits")
r = rearmed(); _ = r.adv(.tick(elapsedSeconds: 10.0.nextUp)); check(r.phase == failedTimeout, "wrapper at the next Double above 10.0 fails (strict)")
// refused input
for (n, s, a) in [("negative seconds", Int64(-1), Int64(0)), ("negative attoseconds", Int64(10), Int64(-1)), ("attoseconds = 1e18 (not normalised)", Int64(9), Int64(1_000_000_000_000_000_000)), ("both negative", Int64(-5), Int64(-5)), ("Int64.min", Int64.min, Int64(0))] {
    r = rearmed(); let x = r.advanceExactTick(seconds: s, attoseconds: a, taggedGeneration: r.generation); rec4("refused: " + n, "(\(s), \(a))", r.phase)
    check(x.refused && x.effects.isEmpty && r.phase == .rearmedLanding, "refused: \(n): no effect, phase unchanged, refused flagged")
}
for (n, v) in [("-1.0", -1.0), ("-0.0 is zero", -0.0), ("NaN", Double.nan), ("+inf", Double.infinity), ("-inf", -Double.infinity), ("1e30", 1e30)] {
    r = rearmed(); let fx = r.adv(.tick(elapsedSeconds: v)); rec4("wrapper " + n, "tick(\(v))", r.phase)
    check(fx.isEmpty && r.phase == .rearmedLanding, "wrapper \(n): refused or zero, no failure, keeps waiting")
}
check(ExactElapsed(double: -0.0) == ExactElapsed(seconds: 0, attoseconds: 0), "-0.0 splits to (0, 0)")
check(ExactElapsed(double: 10.0) == ExactElapsed(seconds: 10, attoseconds: 0) && ExactElapsed(double: 10.0.nextUp)!.attoseconds > 0, "Double split: 10.0 is (10, 0), the next Double has attoseconds > 0", "\(ExactElapsed(double: 10.0.nextUp)!.attoseconds)")
check(ExactElapsed(double: 2.5) == ExactElapsed(seconds: 2, attoseconds: 500_000_000_000_000_000), "2.5 is (2, 5e17)")
// tags and phases
r = rearmed(); check(r.advanceExactTick(seconds: 11, attoseconds: 0, taggedGeneration: r.generation &+ 1).effects.isEmpty && r.phase == .rearmedLanding, "tick with an old or wrong generation dropped")
check(r.advanceExactTick(seconds: 11, attoseconds: 0, taggedGeneration: nil).effects.isEmpty && r.phase == .rearmedLanding, "untagged exact tick dropped (r3.1 rule)")
var sk4 = M4(); _ = sk4.adv(.beginSeek(seconds: 1)); check(sk4.advanceExactTick(seconds: 99, attoseconds: 0, taggedGeneration: sk4.generation).effects.isEmpty && sk4.phase == .seeking, "exact tick in seeking: no effect")
var idle = M4(); check(idle.advanceExactTick(seconds: 99, attoseconds: 0, taggedGeneration: 0).effects.isEmpty && idle.phase == .idle, "exact tick in idle: no effect")
r = rearmed(); _ = r.advanceExactTick(seconds: 11, attoseconds: 0, taggedGeneration: r.generation); let again = r.advanceExactTick(seconds: 12, attoseconds: 0, taggedGeneration: r.generation)
check(again.effects.isEmpty && r.phase == failedTimeout, "terminal failed absorbs a second tick")
// injected window
var cw = rearmed(window: 2.5)
check(cw.advanceExactTick(seconds: 2, attoseconds: 500_000_000_000_000_000, taggedGeneration: cw.generation).effects.isEmpty, "window 2.5: (2, 5e17) waits")
check(cw.advanceExactTick(seconds: 2, attoseconds: 500_000_000_000_000_001, taggedGeneration: cw.generation).effects == timeoutFx, "window 2.5: (2, 5e17 + 1) fails"); rec4("window 2.5, +1 as", "(2, 5e17+1)", cw.phase)
var badW = rearmed(window: .nan); check(badW.advanceExactTick(seconds: 999, attoseconds: 0, taggedGeneration: badW.generation).effects.isEmpty && badW.phase == .rearmedLanding, "unusable window (NaN): waits, never fails on a guess")
var negW = rearmed(window: -1); check(negW.advanceExactTick(seconds: 999, attoseconds: 0, taggedGeneration: negW.generation).effects.isEmpty && negW.gateWindowExact == nil, "negative window: waits")
check(rearmed().gateWindowExact == ExactElapsed(seconds: 10, attoseconds: 0), "default window is (10, 0)")
// the gate poll (>= window) is not touched
var gp4 = M4(); _ = gp4.adv(.beginSeek(seconds: 1)); _ = gp4.adv(.videoCommitted)
check(gp4.phase == .gating, "gate poll path untouched: still gating before any poll (the >= compare there is the r3 behaviour)")
// ===== r5 (in2-39): gate poll strictness as one Config value =====
func gating(_ cmp: GatePollComparison?, window: Double = 10.0) -> M4 {
    var x = cmp.map { M4(gateWindowSeconds: window, parkedVideo: false, gatePollComparison: $0) } ?? M4(gateWindowSeconds: window, parkedVideo: false)
    _ = x.adv(.beginSeek(seconds: 8.0)); _ = x.adv(.videoCommitted)
    return x
}
let alivePoll = Frame0Poll(tornDown: false, cancelled: false, shown: 0, submitted: 0, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0)
let timeoutFx0: [SeekLegEffect] = [.failSeek(reason: "frame0Timeout")]
nonisolated(unsafe) var table5: [(String, String, String)] = []
func gate5(_ name: String, _ cmp: GatePollComparison?, _ elapsed: Double) -> (SeekLegPhase, [SeekLegEffect]) {
    var x = gating(cmp); let fx = x.adv(.gatePoll(alivePoll, elapsedSeconds: elapsed))
    table5.append((name, "gatePoll(\(elapsed))", "\(x.phase)")); return (x.phase, fx)
}
check(gating(nil).gatePollComparison == .atLeast && gating(nil).phase == .gating, "gate poll comparison default is .atLeast")
let gd = gate5("default, at window", nil, 10.0)
check(gd.0 == .failed(reason: "frame0Timeout") && gd.1 == timeoutFx0, "default (.atLeast): elapsed == window fails the gate (earlier behaviour)")
let ga = gate5(".atLeast, at window", .atLeast, 10.0)
check(ga.0 == gd.0 && ga.1 == gd.1, ".atLeast explicitly equals the default at the window")
let gg = gate5(".greaterThan, at window", .greaterThan, 10.0)
check(gg.0 == .gating && gg.1.isEmpty, ".greaterThan: elapsed == window keeps gating")
let ggp = gate5(".greaterThan, just past", .greaterThan, 10.0.nextUp)
check(ggp.0 == .failed(reason: "frame0Timeout") && ggp.1 == timeoutFx0, ".greaterThan: the next Double above the window fails")
let gap = gate5(".atLeast, just past", .atLeast, 10.001)
check(gap.0 == .failed(reason: "frame0Timeout") && gap.1 == timeoutFx0, ".atLeast: 10.001 fails")
let gbd = gate5(".atLeast, before", .atLeast, 9.99), gbg = gate5(".greaterThan, before", .greaterThan, 9.99)
check(gbd.0 == .gating && gbg.0 == .gating && gbd.1.isEmpty && gbg.1.isEmpty, "both settings: 9.99 keeps gating")
// the other poll decisions do not depend on the setting
var sweep5 = true
let polls: [(Frame0Poll, Double)] = [
    (Frame0Poll(tornDown: false, cancelled: true, shown: 0, submitted: 0, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), 99),
    (Frame0Poll(tornDown: false, cancelled: false, shown: 1, submitted: 1, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), 99),
    (Frame0Poll(tornDown: true, cancelled: false, shown: 0, submitted: 2, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), 99),
    (Frame0Poll(tornDown: true, cancelled: false, shown: 0, submitted: 0, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), 99),
    (alivePoll, 0.5), (alivePoll, 999)]
for (p, e) in polls {
    var a = gating(.atLeast), b = gating(.greaterThan)
    let fa = a.adv(.gatePoll(p, elapsedSeconds: e)), fb = b.adv(.gatePoll(p, elapsedSeconds: e))
    if fa != fb || a.phase != b.phase { sweep5 = false }
}
check(sweep5, "cancelled, shown, tornDown and far-past polls: identical under both settings (only the window boundary differs)")
// sweep against the legacy compares
var legacyOK = true; var n5 = 0
for k in 0..<3000 {
    let e = Double(k) * 0.01
    var a = gating(.atLeast); _ = a.adv(.gatePoll(alivePoll, elapsedSeconds: e))
    var g = gating(.greaterThan); _ = g.adv(.gatePoll(alivePoll, elapsedSeconds: e))
    let aFail = a.phase == .failed(reason: "frame0Timeout"), gFail = g.phase == .failed(reason: "frame0Timeout")
    if aFail != (e >= 10.0) || gFail != (e > 10.0) { legacyOK = false }
    n5 += 1
}
check(legacyOK, ".atLeast equals the old >= compare and .greaterThan equals > on \(n5) elapsed values")
// the landing deadline is independent of the gate setting
var gl = gating(.greaterThan); _ = gl.adv(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0, submitted: 2, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), elapsedSeconds: 0)); _ = gl.adv(.ringResetDone)
check(gl.phase == .rearmedLanding && gl.advanceExactTick(seconds: 10, attoseconds: 0, taggedGeneration: gl.generation).effects.isEmpty && gl.advanceExactTick(seconds: 10, attoseconds: 1, taggedGeneration: gl.generation).effects == timeoutFx, "landing deadline (strict, r4) unchanged under .greaterThan")
print(""); print("gate poll case                input                    phase after")
for (n, i, p) in table5 { print("\(n.padding(toLength: 29, withPad: " ", startingAt: 0)) \(i.padding(toLength: 24, withPad: " ", startingAt: 0)) \(p)") }
print(""); print("case                          input                    phase after")
for (n, i, p) in table4 { print("\(n.padding(toLength: 29, withPad: " ", startingAt: 0)) \(i.padding(toLength: 24, withPad: " ", startingAt: 0)) \(p)") }
print(failures == 0 ? "ALL PASS (r4)" : "FAILURES=\(failures)")
exit(Int32(failures))
