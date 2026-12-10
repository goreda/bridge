import Foundation
import GorAVPlaybackCore

// 1ns-193 standalone harness for LabMusicMode (card 1ns-193, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/LabMusicMode.swift. NOT_RUN: no toolchain on this machine.
// Grep of the d323efd5 tree: no test target references LabMusic*; the card's
// statement holds. Imports: none beyond the Swift standard library (no
// Foundation import in the product file), so no Linux-missing framework.
// All inventory numbers below are invented lab data.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }

// every input combination of the evaluate precedence (:250-263)
var s = LabMusicModeSession()
let p0 = s.evaluate()
check("M1-default-video", p0.engineMode == .video && p0.reason == .none && p0.background == .video)
s.setTrackInventory(audioTracks: 2, nonAttachedVideoTracks: 1)
check("M2-audio-and-video", s.evaluate().engineMode == .video && s.evaluate().reason == .none)
s.setTrackInventory(audioTracks: 2, nonAttachedVideoTracks: 0)
let p2 = s.evaluate()
check("M3-music-rule", p2.engineMode == .audioOnly && p2.reason == .noVideoTrack)
check("M4-music-background", p2.background == .blackNoArt)
check("M5-artwork-always-false", p2.artworkAvailable == false)
s.setTrackInventory(audioTracks: 0, nonAttachedVideoTracks: 0)
check("M6-silence-no-video", s.evaluate().engineMode == .video && s.evaluate().reason == .none)
s.setTrackInventory(audioTracks: 0, nonAttachedVideoTracks: 3)
check("M7-video-only", s.evaluate().engineMode == .video)
// explicit toggle wins over every inventory state (:251-253)
var t = LabMusicModeSession()
t.setExplicitAudioOnly(true)
t.setTrackInventory(audioTracks: 0, nonAttachedVideoTracks: 4)
let p7 = t.evaluate()
check("M8-explicit-over-video", p7.engineMode == .audioOnly && p7.reason == .explicitToggle)
t.setTrackInventory(audioTracks: 5, nonAttachedVideoTracks: 0)
check("M9-explicit-over-music-rule", t.evaluate().reason == .explicitToggle)
check("M10-explicit-background", t.evaluate().background == .blackNoArt)
t.setExplicitAudioOnly(false)
check("M11-toggle-off-restores", t.evaluate().reason == .noVideoTrack)
// negative inputs clamped to zero (:244-245)
var c = LabMusicModeSession()
c.setTrackInventory(audioTracks: -3, nonAttachedVideoTracks: -2)
check("M12-negative-clamped", c.evaluate().engineMode == .video && c.evaluate().reason == .none)
// reset: inventory cleared, generation bumped, explicit toggle survives (:232-236)
var r = LabMusicModeSession()
r.setTrackInventory(audioTracks: 1, nonAttachedVideoTracks: 0)
_ = r.evaluate()
let g0 = r.presentation.sessionGeneration
r.reset()
check("M13-reset-bumps-generation", r.presentation.sessionGeneration == g0 &+ 1)
check("M14-reset-clears-inventory", r.evaluate().engineMode == .video && r.evaluate().reason == .none)
var r2 = LabMusicModeSession()
r2.setExplicitAudioOnly(true)
r2.reset()
check("M15-toggle-survives-reset", r2.evaluate().reason == .explicitToggle)
// attached-picture exclusion is the caller's input: nonAttached count only (:243-246)
var a = LabMusicModeSession()
a.setTrackInventory(audioTracks: 1, nonAttachedVideoTracks: 0)
check("M16-attached-picture-not-video", a.evaluate().engineMode == .audioOnly)

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
