import Foundation
import GorAVPlaybackCore

// 1ns-198 standalone harness for PhotonSharpRuntime (card 1ns-198, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift. NOT_RUN: no toolchain on this machine.
// Dependency check per the card: the file imports Foundation only and
// references no other project type; it does NOT pull in any grain file,
// Sensing or Eyes, so the hold is not touched. Grep of the d323efd5 tree:
// no test target references PhotonSharp*; the card's statement holds.
// All feed/command values below are invented lab data.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }
func close(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 1e-12 }
func throwsErr(_ label: String, _ pred: @escaping (PhotonSharpRuntimeError) -> Bool, _ body: () throws -> Void) {
    do { try body(); check(label, false) }
    catch let e as PhotonSharpRuntimeError { check(label, pred(e)) }
    catch { check(label, false) }
}
func isInvalidTime(_ e: PhotonSharpRuntimeError) -> Bool { if case .invalidTime = e { return true }; return false }
func isInvalidRaster(_ e: PhotonSharpRuntimeError) -> Bool { if case .invalidRaster = e { return true }; return false }
func isInvalidValue(_ e: PhotonSharpRuntimeError) -> Bool { if case .invalidValue = e { return true }; return false }

// defaults (:30-46)
let fresh = PhotonSharpRuntime()
check("R1-defaults", !fresh.enabled && fresh.targetEnabled && fresh.factor == 1.0 && fresh.halo == 0.5
    && fresh.algorithm == 0 && fresh.contentAdapt == 1)
check("R2-init-target-false", PhotonSharpRuntime(targetEnabled: false).targetEnabled == false)
// error paths (:52-56, :79-81, :104-106, :124)
var rt = PhotonSharpRuntime()
throwsErr("R3-negative-time", isInvalidTime) { var f = PhotonSharpRuntime.Feed(); f.hasFeed = true; try rt.sceneFeed(f, now: -1) }
throwsErr("R4-nan-time", isInvalidTime) { try rt.sceneFeed(PhotonSharpRuntime.Feed(), now: .nan) }
throwsErr("R5-command-time", isInvalidTime) { _ = try rt.command("photon-sharp-toggle", now: -0.5) }
throwsErr("R6-command-value-nan", isInvalidValue) { _ = try rt.command("photon-sharp-amount", value: .nan, now: 1) }
throwsErr("R7-feed-value-nonfinite", isInvalidValue) { var f = PhotonSharpRuntime.Feed(); f.peak = .infinity; try rt.sceneFeed(f, now: 1) }
throwsErr("R8-feed-optional-nonfinite", isInvalidValue) { var f = PhotonSharpRuntime.Feed(); f.smoothPeak = .nan; try rt.sceneFeed(f, now: 1) }
throwsErr("R9-raster-negative", isInvalidRaster) { try rt.setRaster(sourceHeight: -5, outputPictureHeight: 1080) }
throwsErr("R10-raster-zero", isInvalidRaster) { try rt.setRaster(sourceHeight: 1080, outputPictureHeight: 0) }
throwsErr("R11-raster-nan", isInvalidRaster) { try rt.setRaster(sourceHeight: .nan, outputPictureHeight: nil) }
check("R12-raster-nil-ok", (try { var r = PhotonSharpRuntime(); try r.setRaster(sourceHeight: nil, outputPictureHeight: nil); return true }())!)
check("R13-unknown-command", try! rt.command("photon-sharp-nope", now: 1) == false)
check("R14-amount-nil-value", try! rt.command("photon-sharp-amount", now: 1) == true && rt.factor == 1.0)
// target/enable lifecycle (:64-75)
var lf = PhotonSharpRuntime()
lf.fileLoaded()
check("R15-fileloaded-enables", lf.enabled && lf.targetEnabled)
lf.setTarget(false)
check("R16-set-target-off", !lf.enabled && !lf.targetEnabled)
lf.setTarget(true)
check("R17-set-target-on", lf.enabled)
_ = try! lf.command("photon-sharp-toggle", now: 1)
check("R18-toggle", !lf.enabled && !lf.targetEnabled)
// parameter bounds (:109-123)
var cb = PhotonSharpRuntime()
_ = try! cb.command("photon-sharp-up", now: 1)
check("R19-factor-up", close(cb.factor, 1.1))
cb = PhotonSharpRuntime(); _ = try! cb.command("photon-sharp-amount", value: 1000, now: 1)
check("R20-factor-ceiling", cb.factor == 128)
cb = PhotonSharpRuntime(); _ = try! cb.command("photon-sharp-amount", value: 0.001, now: 1)
check("R21-factor-floor", cb.factor == 0.05)
cb = PhotonSharpRuntime(); _ = try! cb.command("photon-sharp-set-algo", value: 7, now: 1)
check("R22-algo-clamp-high", cb.algorithm == 4)
cb = PhotonSharpRuntime(); _ = try! cb.command("photon-sharp-set-algo", value: -3, now: 1)
check("R23-algo-clamp-low", cb.algorithm == 0)
cb = PhotonSharpRuntime(); _ = try! cb.command("photon-sharp-set-algo", value: 2.7, now: 1)
check("R24-algo-floor", cb.algorithm == 2)
_ = try! cb.command("photon-sharp-cycle-algo", now: 2)
check("R25-algo-cycle", cb.algorithm == 3)
cb = PhotonSharpRuntime(); _ = try! cb.command("photon-sharp-set-algo", value: 4, now: 1)
_ = try! cb.command("photon-sharp-cycle-algo", now: 2)
check("R26-algo-wrap", cb.algorithm == 0)
cb = PhotonSharpRuntime()
_ = try! cb.command("photon-sharp-set-halo", value: 2, now: 1)
_ = try! cb.command("photon-sharp-set-texture", value: -1, now: 1)
_ = try! cb.command("photon-sharp-set-fine", value: 9, now: 1)
_ = try! cb.command("photon-sharp-set-medium", value: 0, now: 1)
_ = try! cb.command("photon-sharp-set-coarse", value: 2.5, now: 1)
_ = try! cb.command("photon-sharp-set-content-adapt", value: 0, now: 1)
_ = try! cb.command("photon-sharp-set-temporal-mode", value: 5, now: 1)
check("R27-value-clamps", cb.halo == 1 && cb.texture == 0 && cb.fine == 4 && cb.medium == 0
    && cb.coarse == 2.5 && cb.contentAdapt == 0 && cb.temporalMode == 1)
// multiplier bounds (:57-63)
var mm = PhotonSharpRuntime()
check("R28-multiplier-no-raster", mm.multiplier == 1)
try! mm.setRaster(sourceHeight: 2160, outputPictureHeight: 1080)
check("R29-multiplier-sqrt", close(mm.multiplier, 0.7071067811865476))
try! mm.setRaster(sourceHeight: 1080, outputPictureHeight: 2160)
check("R30-multiplier-1080-cap", mm.multiplier == 0.40)
try! mm.setRaster(sourceHeight: 1000, outputPictureHeight: 2000)
check("R31-multiplier-sub1080-cap", mm.multiplier == 0.55)
try! mm.setRaster(sourceHeight: 600, outputPictureHeight: 2400)
check("R32-multiplier-sub720-cap", mm.multiplier == 0.675)
mm.setAdaptive(false)
check("R33-multiplier-adaptive-off", mm.multiplier == 1)
// parameters payload (:130-141)
var pr = PhotonSharpRuntime()
check("R34-peak-no-feed", pr.parameters["PHOTON_SHARP_FRAME_PEAK"] == -1)
var dis = PhotonSharpRuntime(targetEnabled: false)
dis.fileLoaded()
var feed = PhotonSharpRuntime.Feed(); feed.hasFeed = true; feed.smoothPeak = 0.8; feed.block = 0.4; feed.ringLevel = 0.2
try! dis.sceneFeed(feed, now: 10)
let dp = dis.parameters
check("R35-disabled-no-smoothing", dp["PHOTON_SHARP_AMOUNT"] == 0.78)
check("R36-feed-lanes", dp["PHOTON_SHARP_FRAME_PEAK"] == 0.8 && dp["PHOTON_SHARP_BLOCK_LEVEL"] == 0.4 * 0.85
    && dp["PHOTON_SHARP_RING_LEVEL"] == 0.2 * 0.85)
var en = PhotonSharpRuntime()
en.fileLoaded()
try! en.sceneFeed(feed, now: 10)
check("R37-enabled-smooths", en.parameters["PHOTON_SHARP_AMOUNT"]! > 0.78 && en.parameters["PHOTON_SHARP_AMOUNT"]! < 3.25)
// manual noise gate holds for 20 s, then the feed value returns (:85, :114)
var ng = PhotonSharpRuntime()
ng.fileLoaded()
_ = try! ng.command("photon-sharp-noise-gate", value: 0.3, now: 10)
var nf = PhotonSharpRuntime.Feed(); nf.hasFeed = true; nf.smoothNoise = 0.9
try! ng.sceneFeed(nf, now: 11)
check("R38-manual-noise-holds", ng.parameters["PHOTON_SHARP_NOISE_LEVEL"] == 0.3)
try! ng.sceneFeed(nf, now: 31)
check("R39-manual-noise-expires", ng.parameters["PHOTON_SHARP_NOISE_LEVEL"] == 0.9)
check("R40-band-active", PhotonSharpRuntime().parameters["PHOTON_SHARP_MEDIUM_BAND_ACTIVE"] == 1
    && cb.parameters["PHOTON_SHARP_MEDIUM_BAND_ACTIVE"] == 0)

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
