import Foundation
var failures = 0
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
exit(Int32(failures))
