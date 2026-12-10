// embedded-volume-tests/main.swift
// Portable harness for mute/restore and launch initial state through EmbeddedVolumeState and PlayerControlPlane with a recording sink.
// Uses: Darwin, Glibc, GorAVPlaybackCore
// Engine: gorav

import GorAVPlaybackCore
#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif

// Exit 0 = all pass.
// LEDGER M1 item 2 r2 portable controls: mute/restore + launch initial
// state through the PRODUCTION EmbeddedVolumeState and PlayerControlPlane
// (both GorAVPlaybackCore, compiled from the packet's own source copies -
// no fake Session model, no mirror-only state component). The recording
// sink closure is the test harness standing in for
// AudioUnitSink.setVolume's Bool acceptance; every state mutation must
// still be earned through the production transactional path.

var failures = 0
func check(_ n: String, _ ok: Bool) { print(ok ? "PASS \(n)" : "FAIL \(n)"); if !ok { failures += 1 } }

// M1: initial state. Nothing accepted yet - no fabricated readback.
var s = EmbeddedVolumeState()
let sink = HarnessSink()
check("M1 default is gor launch default 1.0 unmuted, no accepted record", s.rememberedLevel == 1.0 && !s.muted && s.acceptedState == nil && !s.isSealed)
check("M2 validating init refuses invalid level", EmbeddedVolumeState(level: -0.1, muted: false) == nil && EmbeddedVolumeState(level: 1.1, muted: false) == nil && EmbeddedVolumeState(level: .nan, muted: true) == nil)
check("M3 validating init accepts bounds", EmbeddedVolumeState(level: 0, muted: true) != nil && EmbeddedVolumeState(level: 1, muted: false) != nil)

// M4-M9: mute/restore with exact remembered level, repeated cycles.
check("M4 setLevel applies through the sink", s.setLevel(0.5, apply: sink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.5, muted: false, effectiveLevel: 0.5)) && s.rememberedLevel == 0.5 && sink.calls == [0.5])
for i in 1...3 {
    check("M5.\(i) mute silences, level remembered", s.setMuted(true, apply: sink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.5, muted: true, effectiveLevel: 0)) && s.muted && s.rememberedLevel == 0.5 && sink.calls.last == 0)
    check("M6.\(i) unmute restores the exact remembered level", s.setMuted(false, apply: sink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.5, muted: false, effectiveLevel: 0.5)) && !s.muted && sink.calls.last == 0.5)
    check("M7.\(i) toggle re-mutes (mpv cycle mute)", s.toggleMuted(apply: sink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.5, muted: true, effectiveLevel: 0)) && s.muted)
    check("M8.\(i) toggle back restores", s.toggleMuted(apply: sink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.5, muted: false, effectiveLevel: 0.5)) && !s.muted && s.rememberedLevel == 0.5)
}
check("M9 accepted record tracks the last accepted state", s.acceptedState == EmbeddedAudioState(rememberedLevel: 0.5, muted: false, effectiveLevel: 0.5))

// M10-M11: level change while muted restores the NEW level on unmute.
_ = s.setMuted(true, apply: sink.apply)
check("M10 setLevel while muted advances only the remembered level", s.setLevel(0.8, apply: sink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.8, muted: true, effectiveLevel: 0)) && s.rememberedLevel == 0.8 && sink.calls.last == 0)
check("M11 unmute restores the new level", s.setMuted(false, apply: sink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.8, muted: false, effectiveLevel: 0.8)) && sink.calls.last == 0.8)

// M12-M13: invalid inputs refuse typed, state and sink untouched.
let beforeInvalid = (s.rememberedLevel, s.muted, s.acceptedState, sink.calls.count)
check("M12 non-finite and out-of-range refuse invalid", s.setLevel(.nan, apply: sink.apply) == .refusedInvalid && s.setLevel(.infinity, apply: sink.apply) == .refusedInvalid && s.setLevel(-0.01, apply: sink.apply) == .refusedInvalid && s.setLevel(1.01, apply: sink.apply) == .refusedInvalid)
check("M13 invalid left state and sink untouched", (s.rememberedLevel, s.muted, s.acceptedState, sink.calls.count) == beforeInvalid)

// M14-M16: transactional sink refusal - nothing mutates on a refused apply.
sink.accepts = false
let beforeRefusal = (s.rememberedLevel, s.muted, s.acceptedState)
check("M14 setLevel refusal is transactional", s.setLevel(0.3, apply: sink.apply) == .refusedSink && (s.rememberedLevel, s.muted, s.acceptedState) == beforeRefusal)
check("M15 combined-set refusal is transactional", s.set(level: 0.3, muted: true, apply: sink.apply) == .refusedSink && (s.rememberedLevel, s.muted, s.acceptedState) == beforeRefusal)
check("M16 refused apply never reaches the sink record", sink.calls.last == 0.8)
sink.accepts = true

// M17-M19: THE host transaction - combined level+mute, one call, accepted snapshot.
check("M17 combined set applies level+mute in one call", s.set(level: 0.25, muted: true, apply: sink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.25, muted: true, effectiveLevel: 0)) && sink.calls.last == 0)
check("M18 accepted state is the returned snapshot, not an assumed flag", s.acceptedState == EmbeddedAudioState(rememberedLevel: 0.25, muted: true, effectiveLevel: 0))
check("M19 combined set refuses invalid level whole", s.set(level: 2, muted: false, apply: sink.apply) == .refusedInvalid && s.acceptedState?.muted == true)

// M20: host rollback source - after a refusal the caller restores from acceptedState.
sink.accepts = false
_ = s.set(level: 0.9, muted: false, apply: sink.apply)   // refused, state untouched
sink.accepts = true
check("M20 refusal leaves acceptedState as the rollback target", s.acceptedState == EmbeddedAudioState(rememberedLevel: 0.25, muted: true, effectiveLevel: 0))
_ = s.setMuted(false, apply: sink.apply)

// M21-M22: fence/teardown seal refuses everything typed, sink untouched.
s.seal()
let callsAtSeal = sink.calls.count
check("M21 sealed refuses level, mute and combined typed", s.setLevel(0.5, apply: sink.apply) == .refusedSealed && s.setMuted(true, apply: sink.apply) == .refusedSealed && s.set(level: 0.5, muted: false, apply: sink.apply) == .refusedSealed)
check("M22 seal never calls the sink and is idempotent", sink.calls.count == callsAtSeal && { s.seal(); return s.isSealed }())

// L1-L6: launch initial state, distinct from accepted live sink state.
// r2.3: level+mute combined; no startPaused parameter exists at all.
check("L1 launch state validates the volume", LaunchAudioState(initialVolume: -1, muted: false) == nil && LaunchAudioState(initialVolume: .nan, muted: true) == nil && LaunchAudioState(initialVolume: 1.2, muted: false) == nil)
let launch = LaunchAudioState(initialVolume: 0.4, muted: false)
check("L2 launch request holds its values", launch?.initialVolume == 0.4 && launch?.initialMuted == false)
var live = EmbeddedVolumeState()
let launchSink = HarnessSink()
_ = live.setLevel(launch!.initialVolume, apply: launchSink.apply)   // open() applies the request before producer/pump start
check("L3 launch apply precedes any audible frame in program order", launchSink.calls == [0.4])
_ = live.setLevel(0.9, apply: launchSink.apply)                     // later live change
check("L4 live changes never rewrite the launch request", launch?.initialVolume == 0.4 && live.rememberedLevel == 0.9)
check("L5 accepted record came from applies, not from the request", live.acceptedState?.effectiveLevel == 0.9 && launchSink.calls == [0.4, 0.9])

// L6-L8 (architect r2.3): muted initial open never audibly emits the
// remembered level; launch refusal fails typed with state untouched.
var mutedOpen = EmbeddedVolumeState()
let moSink = HarnessSink()
let mutedLaunch = LaunchAudioState(initialVolume: 0.7, muted: true)!
_ = mutedOpen.set(level: mutedLaunch.initialVolume, muted: mutedLaunch.initialMuted, apply: moSink.apply)   // open()'s launch apply
check("L6 muted initial open applies effective 0, remembered .7 preserved", moSink.calls == [0] && mutedOpen.rememberedLevel == 0.7 && mutedOpen.muted && mutedOpen.acceptedState == EmbeddedAudioState(rememberedLevel: 0.7, muted: true, effectiveLevel: 0))
_ = mutedOpen.setMuted(false, apply: moSink.apply)   // later unmute restores .7
check("L7 unmute after muted open restores the remembered .7", moSink.calls == [0, 0.7] && mutedOpen.acceptedState == EmbeddedAudioState(rememberedLevel: 0.7, muted: false, effectiveLevel: 0.7))
var refusedOpen = EmbeddedVolumeState()
let roSink = HarnessSink(); roSink.accepts = false
check("L8 refused launch apply fails typed, fresh state untouched", refusedOpen.set(level: 0.4, muted: false, apply: roSink.apply) == .refusedSink && refusedOpen.rememberedLevel == 1.0 && !refusedOpen.muted && refusedOpen.acceptedState == nil)

// ACC1 (architect acceptance condition): volume=.4 -> mute -> setvolume=.7
// while muted -> unmute. Observed (remembered) volume is preserved and
// never reports 0 on a mute transition; the actual sink sees 0 then the
// restored .7; mute is a separate bool throughout.
var acc = EmbeddedVolumeState()
let accSink = HarnessSink()
_ = acc.setLevel(0.4, apply: accSink.apply)
let accObs1 = (acc.rememberedLevel, acc.muted)
_ = acc.setMuted(true, apply: accSink.apply)
let accObs2 = (acc.rememberedLevel, acc.muted)
_ = acc.setLevel(0.7, apply: accSink.apply)
let accObs3 = (acc.rememberedLevel, acc.muted)
_ = acc.setMuted(false, apply: accSink.apply)
let accObs4 = (acc.rememberedLevel, acc.muted)
check("ACC1 observed volume preserved .4/.4/.7/.7, never 0", accObs1 == (0.4, false) && accObs2 == (0.4, true) && accObs3 == (0.7, true) && accObs4 == (0.7, false))
check("ACC2 sink actually saw 0.4, 0, 0, then restored 0.7", accSink.calls == [0.4, 0, 0, 0.7])
check("ACC3 accepted state after unmute is (.7, unmuted, .7)", acc.acceptedState == EmbeddedAudioState(rememberedLevel: 0.7, muted: false, effectiveLevel: 0.7))

// A1: PROP-ao-mute is typed unavailable, never a session-mute synonym.
check("A1 output-device global mute is typed unavailable", EmbeddedVolumeState.setOutputDeviceGlobalMute(true) == .unavailable && EmbeddedVolumeState.setOutputDeviceGlobalMute(false) == .unavailable)

// B1-B3 (G-016b): the gor seam drives mute through ONE setAudioState
// transaction (set(level:muted:)), never setVolume(0) as a mute proxy.
var bst = EmbeddedVolumeState()
let bSink = HarnessSink()
_ = bst.setLevel(0.6, apply: bSink.apply)
check("B1 mute in one transaction silences, remembered level survives", bst.set(level: 0.6, muted: true, apply: bSink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.6, muted: true, effectiveLevel: 0)) && bst.rememberedLevel == 0.6 && bSink.calls.last == 0)
check("B2 unmute in one transaction restores the remembered level", bst.set(level: 0.6, muted: false, apply: bSink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 0.6, muted: false, effectiveLevel: 0.6)) && bSink.calls.last == 0.6)
bSink.accepts = false
let bBefore = (bst.rememberedLevel, bst.muted, bst.acceptedState, bSink.calls.count)
check("B3 refused combined mute leaves state and sink untouched", bst.set(level: 0.6, muted: true, apply: bSink.apply) == .refusedSink && (bst.rememberedLevel, bst.muted, bst.acceptedState, bSink.calls.count) == bBefore)

// P1-P7: pause/resume/close through the PRODUCTION plane, mute independent.
var plane = PlayerControlPlane()
var vs = EmbeddedVolumeState()
let psink = HarnessSink()
_ = plane.apply(.beginLoad); _ = plane.apply(.loadReady); _ = plane.apply(.play)
check("P1 mute/unmute legal while playing", vs.setMuted(true, apply: psink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 1.0, muted: true, effectiveLevel: 0)) && vs.setMuted(false, apply: psink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 1.0, muted: false, effectiveLevel: 1.0)))
_ = plane.apply(.pause)
check("P2 mute/unmute legal while paused", plane.state == .paused && vs.setMuted(true, apply: psink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 1.0, muted: true, effectiveLevel: 0)) && vs.setMuted(false, apply: psink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 1.0, muted: false, effectiveLevel: 1.0)))
check("P3 repeated pause is a typed plane refusal, not a no-op", plane.apply(.pause) == .failure(.illegalTransition(from: .paused, control: .pause)))
check("P4 resume then re-pause is legal (repeated cycle)", plane.apply(.resume) == .success(.playing) && plane.apply(.pause) == .success(.paused))
check("P5 close from paused reaches closing", plane.apply(.close) == .success(.closing))
check("P6 volume still legal while closing; seal happens at teardown", vs.setMuted(true, apply: psink.apply) == .applied(EmbeddedAudioState(rememberedLevel: 1.0, muted: true, effectiveLevel: 0)))
_ = plane.apply(.closed)
vs.seal()
check("P7 after close, plane is terminal and volume sealed", plane.apply(.play) == .failure(.terminal(.closed)) && vs.setMuted(false, apply: psink.apply) == .refusedSealed && psink.calls.last == 0)

// V1-V8 (1ns-216, LAUNCH-volume): the stored default -> launch percent rule is
// a pure function with a typed branch; the percent is the product, unrounded.
check("V1 0 gives 0, exact", LaunchAudioState.launchVolumePercent(storedDefault: 0) == .exact(0))
check("V2 1 gives 100, exact", LaunchAudioState.launchVolumePercent(storedDefault: 1) == .exact(100))
check("V3 0.5 gives 50, exact", LaunchAudioState.launchVolumePercent(storedDefault: 0.5) == .exact(50))
check("V4 0.999 gives the product, no rounding", LaunchAudioState.launchVolumePercent(storedDefault: 0.999) == .exact(0.999 * 100) && LaunchAudioState.launchVolumePercent(storedDefault: 0.999) != .exact(100))
check("V5 1.2 clamps to the upper bound, reported", LaunchAudioState.launchVolumePercent(storedDefault: 1.2) == .clamped(100))
check("V6 -0.1 clamps to the lower bound, reported", LaunchAudioState.launchVolumePercent(storedDefault: -0.1) == .clamped(0))
check("V7 NaN and infinity are refused invalid", LaunchAudioState.launchVolumePercent(storedDefault: .nan) == .refusedInvalid && LaunchAudioState.launchVolumePercent(storedDefault: .infinity) == .refusedInvalid && LaunchAudioState.launchVolumePercent(storedDefault: -.infinity) == .refusedInvalid)
check("V8 percent accessor carries the product, nil on refusal", LaunchAudioState.launchVolumePercent(storedDefault: 0.999).percent == 0.999 * 100 && LaunchAudioState.launchVolumePercent(storedDefault: .nan).percent == nil)

print(failures == 0 ? "embedded-volume-tests: all pass" : "embedded-volume-tests: \(failures) FAIL")
exit(failures == 0 ? 0 : 1)

