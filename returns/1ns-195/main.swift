import Foundation
import GorAVPlaybackCore
import StereoLookNativeContract

// 1ns-195 standalone harness for StereoLookProducer (card 1ns-195, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/StereoLookProducer.swift. NOT_RUN: no toolchain on this machine.
// Grep of the d323efd5 tree: no test target references StereoLookProducer or
// StereoTitleStat (render-graph-tests touches only LookParameterBlock, another
// type); the card's statement holds. Imports: Foundation + the public
// StereoLookNativeContract target, both available on Linux.
// All session/control/geometry values below are invented lab data.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }
func throwsPE(_ label: String, _ want: StereoLookProducerError, _ body: () throws -> Void) {
    do { try body(); check(label, false) }
    catch let e as StereoLookProducerError { check(label, e == want) }
    catch { check(label, false) }
}
func lanes(_ s: StereoLookSession, _ c: StereoLookControls = StereoLookControls(),
           _ g: StereoLookGeometry = StereoLookGeometry(),
           _ t: StereoLookTune = StereoLookTune()) -> [String: Double] {
    var d: [String: Double] = [:]
    for v in try! StereoLookProducer.laneValues(session: s, controls: c, geometry: g, tune: t)! { d[v.name] = v.value }
    return d
}

// publication gate (:117); a closed gate must not mutate a block (:109-112, apply)
let off = StereoLookSession(enabled: false, toolsActive: false, layout: 3)
check("P1-gate-closed-nil", try! StereoLookProducer.laneValues(session: off, controls: StereoLookControls(), geometry: StereoLookGeometry()) == nil)
var block = LookParameterBlock()
check("P2-apply-closed-false", try! StereoLookProducer.apply(to: &block, session: off, controls: StereoLookControls(), geometry: StereoLookGeometry()) == false
    && block == LookParameterBlock())
// every StereoLookProducerError path (:42-57)
throwsPE("P3-invalid-layout-high", .invalidLayout(7)) {
    _ = try StereoLookProducer.laneValues(session: StereoLookSession(enabled: true, toolsActive: false, layout: 7), controls: StereoLookControls(), geometry: StereoLookGeometry()) }
throwsPE("P4-invalid-layout-negative", .invalidLayout(-1)) {
    _ = try StereoLookProducer.laneValues(session: StereoLookSession(enabled: true, toolsActive: false, layout: -1), controls: StereoLookControls(), geometry: StereoLookGeometry()) }
throwsPE("P5-invalid-pack", .invalidPack(5)) {
    _ = try StereoLookProducer.laneValues(session: StereoLookSession(enabled: true, toolsActive: false, layout: 0, flatPack: 5), controls: StereoLookControls(), geometry: StereoLookGeometry()) }
throwsPE("P6-nonfinite-input", .nonFinite(field: "yaw")) {
    _ = try StereoLookProducer.laneValues(session: StereoLookSession(enabled: true, toolsActive: false, layout: 3), controls: StereoLookControls(yaw: .nan), geometry: StereoLookGeometry()) }
throwsPE("P7-nonfinite-applied-ipd", .nonFinite(field: "appliedIpdBase")) {
    _ = try StereoLookProducer.laneValues(session: StereoLookSession(enabled: true, toolsActive: false, layout: 3), controls: StereoLookControls(appliedIpdBase: .infinity), geometry: StereoLookGeometry()) }
throwsPE("P8-nonfinite-raw-roll", .nonFinite(field: "nativeRawRoll")) {
    _ = try StereoLookProducer.laneValues(session: StereoLookSession(enabled: true, toolsActive: false, layout: 3), controls: StereoLookControls(nativeRawRoll: .nan), geometry: StereoLookGeometry()) }
throwsPE("P9-not-representable", .notRepresentable(lane: "vr_head_x")) {
    _ = try StereoLookProducer.laneValues(session: StereoLookSession(enabled: true, toolsActive: false, layout: 3), controls: StereoLookControls(headX: 1e300), geometry: StereoLookGeometry()) }
// lane values: native layout 3, defaults (:124-140, :171-199)
let nat = StereoLookSession(enabled: true, toolsActive: false, layout: 3)
let d0 = lanes(nat)
check("P10-lane-count", d0.count == 33)
check("P11-native-tb-off", d0["vr_native_tb"] == 0.0)
check("P12-source-layout", d0["vr_source_layout"] == 3.0)
check("P13-plain-off", d0["vr_plain"] == 0.0)
check("P14-default-fov", d0["vr_fov"] == 2.356194)
check("P15-swap-default", d0["vr_swap_eyes"] == 1.0)
check("P16-tune-defaults", d0["vr_parallax_strength"] == 0.4 && d0["vr_parallax_disparity"] == -0.4)
check("P17-d3-gain-default", d0["vr_d3_gain"] == 0.02)
check("P18-pk-defaults", d0["vr_pk_conv"] == 0.5 && d0["vr_pk_zoom"] == 1.0 && d0["vr_pk_soft"] == 1.0)
check("P19-native-tb-on", lanes(StereoLookSession(enabled: true, toolsActive: false, layout: 4))["vr_native_tb"] == 1.0
    && lanes(StereoLookSession(enabled: true, toolsActive: false, layout: 6))["vr_native_tb"] == 1.0)
// tools-only session publishes plain (:171-173)
check("P20-tools-plain", lanes(StereoLookSession(enabled: false, toolsActive: true, layout: 3))["vr_plain"] == 1.0)
// flat plain rule (:171-173) and pack passthrough
check("P21-flat-plain", lanes(StereoLookSession(enabled: true, toolsActive: false, layout: 0))["vr_plain"] == 1.0)
check("P22-pack-clears-plain", lanes(StereoLookSession(enabled: true, toolsActive: false, layout: 0, flatPack: 2))["vr_plain"] == 0.0)
check("P23-pack-value", lanes(StereoLookSession(enabled: true, toolsActive: false, layout: 0, flatPack: 2))["vr_pack"] == 2.0)
check("P24-flat-sbs-clears-plain", lanes(StereoLookSession(enabled: true, toolsActive: false, layout: 0, flatSbs: true))["vr_plain"] == 0.0)
check("P25-flat-flags", lanes(StereoLookSession(enabled: true, toolsActive: false, layout: 0, flatSbs: true, flatMono: true))["vr_flat_sbs"] == 1.0)
// composition rules: manual angles only for native (:153-167)
check("P26-native-yaw-compose", lanes(nat, StereoLookControls(yaw: 0.5, manualYaw: 0.25))["vr_yaw"] == 0.75)
check("P27-flat-yaw-no-compose", lanes(StereoLookSession(enabled: true, toolsActive: false, layout: 0), StereoLookControls(yaw: 0.5, manualYaw: 0.25))["vr_yaw"] == 0.5)
check("P28-pitch-clamp", lanes(nat, StereoLookControls(pitch: 2.0))["vr_pitch"] == 1.553343)
check("P29-pitch-clamp-negative", lanes(nat, StereoLookControls(pitch: -2.0))["vr_pitch"] == -1.553343)
check("P30-fov-clamp-min", lanes(nat, StereoLookControls(fov: 1.0))["vr_fov"] == 0.392699)
check("P31-fov-clamp-flat-max", lanes(StereoLookSession(enabled: true, toolsActive: false, layout: 0), StereoLookControls(fov: 500))["vr_fov"] == 3.124139)
check("P32-fov-clamp-spherical-max", lanes(nat, StereoLookControls(fov: 500))["vr_fov"] == 2.748894)
check("P33-raw-roll-path", lanes(nat, StereoLookControls(roll: 0.4, manualRoll: 0.2, nativeRawRoll: 0.1))["vr_roll"] == 0.3)
check("P34-roll-fallback", lanes(nat, StereoLookControls(roll: 0.4, manualRoll: 0.2))["vr_roll"] == 0.6)
check("P35-applied-ipd-wins", lanes(nat, StereoLookControls(baseIpd: 0.064, appliedIpdBase: 0.07))["vr_base_ipd"] == 0.07)
check("P36-base-ipd-fallback", lanes(nat, StereoLookControls(baseIpd: 0.064))["vr_base_ipd"] == 0.064)
// per-lane serialization precision (:83-106)
check("P37-quantize-6f", lanes(nat, StereoLookControls(yaw: 0.123456789))["vr_yaw"] == 0.123457)
check("P38-quantize-1f", lanes(nat, StereoLookControls(crossEye: 0.76))["vr_cross_eye"] == 0.8)
// geometry passthrough (:186-189)
check("P39-geometry", lanes(nat, StereoLookControls(), StereoLookGeometry(eyeAspect: 1.5, sourceW: 0.5))["vr_eye_aspect"] == 1.5
    && lanes(nat, StereoLookControls(), StereoLookGeometry(eyeAspect: 1.5, sourceW: 0.5))["vr_source_w"] == 0.5)
// apply commits all lanes (:219-234)
var b2 = LookParameterBlock()
check("P40-apply-commits", try! StereoLookProducer.apply(to: &b2, session: nat, controls: StereoLookControls(), geometry: StereoLookGeometry())
    && b2.value("vr_fov") == 2.356194 && b2.value("vr_source_layout") == 3.0)
// StereoTitleStat helper (same file, :262-306): degenerate input nil, byte sampling
check("P41-title-degenerate", StereoTitleStat.darkFraction([], width: 0, height: 1, bytesPerRow: 4, order: .rgba) == nil
    && StereoTitleStat.darkFraction([0, 0, 0, 0], width: 1, height: 1, bytesPerRow: 3, order: .rgba) == nil
    && StereoTitleStat.darkFraction([0, 0], width: 1, height: 1, bytesPerRow: 4, order: .rgba) == nil)
check("P42-title-black", StereoTitleStat.darkFraction([0, 0, 0, 255], width: 1, height: 1, bytesPerRow: 4, order: .rgba) == 1.0)
check("P43-title-white", StereoTitleStat.darkFraction([255, 255, 255, 255], width: 1, height: 1, bytesPerRow: 4, order: .bgra) == 0.0)

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
