import Foundation
import GorAVPlaybackCore
import StereoLookNativeContract

// 1ns-197 standalone harness for StereoLookStageAdapter / StereoLookStageSource /
// StereoLookStageSubmission (card 1ns-197, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/StereoLookStage{Adapter,Source,Submission}.swift.
// NOT_RUN: no toolchain on this machine. Grep of the d323efd5 tree: no test
// target references these types; the card's statement holds. Imports:
// Foundation + StereoLookNativeContract, both on Linux. FrameKeys are
// invented strings; all host states are invented lab data.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }
func throwsRefusal(_ label: String, _ want: StereoLookStageConsumeRefusal, _ body: () throws -> Void) {
    do { try body(); check(label, false) }
    catch let e as StereoLookStageConsumeRefusal { check(label, e == want) }
    catch { check(label, false) }
}
func host(enabled: Bool = true, layout: Int = 3) -> StereoLookHostState {
    StereoLookHostState(session: StereoLookSession(enabled: enabled, toolsActive: false, layout: layout),
                        controls: StereoLookControls(), geometry: StereoLookGeometry(), tune: StereoLookTune())
}

// --- adapter: installation epoch and frame outcomes (Adapter :73-88, Source :200-220)
let ad = StereoLookStageAdapter<String>()
throwsRefusal("A1-frame-before-install", .uninstalled) { _ = try ad.frame("f1", host: host()) }
let e1 = ad.installStage()
check("A2-epochs-monotonic", e1 == 1 && ad.installStage() == 2 && ad.installedEpoch == 2)
let (p1, o1) = try! ad.frame("f1", host: host())
if case .produced = o1 { check("A3-produced", p1 != nil && p1!.stageGeneration == ad.installedEpoch!) } else { check("A3-produced", false) }
let (p2, o2) = try! ad.frame("f1", host: host())
check("A4-unchanged-replay", p2 == nil && o2 == .unchanged)
let (p3, o3) = try! ad.frame("f2", host: host())
if case .produced = o3 { check("A5-new-frame-produces", p3 != nil) } else { check("A5-new-frame-produces", false) }
let (p4, o4) = try! ad.frame("f2", host: host(enabled: false))
check("A6-gated", p4 == nil && o4 == .gated)
let (p5, o5) = try! ad.frame("f3", host: host(enabled: false))
check("A7-gated-not-deduped", p5 == nil && o5 == .gated)
// producer refusal propagates typed, accepted state untouched (Source :147-148)
do { _ = try ad.frame("f9", host: host(layout: 9)); check("A8-producer-refusal", false) }
catch let e as StereoLookProducerError { check("A8-producer-refusal", e == .invalidLayout(9)) }
let (_, o9) = try! ad.frame("f9", host: host())
if case .produced = o9 { check("A9-retry-after-refusal", true) } else { check("A9-retry-after-refusal", false) }
// consume refusals (Adapter :94-110)
throwsRefusal("A10-consume-stale-frame", .staleFrame) {
    _ = try ad.consume(p1!, admitted: "other", installed: ad.installedEpoch!, revision: p1!.revision) }
throwsRefusal("A11-consume-stale-epoch", .staleStageEpoch) {
    _ = try ad.consume(p1!, admitted: "f1", installed: ad.installedEpoch! &+ 1, revision: p1!.revision) }
throwsRefusal("A12-consume-stale-revision", .staleRevision) {
    _ = try ad.consume(p1!, admitted: "f1", installed: p1!.stageGeneration, revision: ParameterBlockRevision(p1!.revision.value &+ 1)) }
check("A13-consume-match", try! ad.consume(p1!, admitted: "f1", installed: ad.installedEpoch!, revision: p1!.revision) != nil)
// invalidation (Adapter :116-119, Source :226-230)
ad.invalidate(.surfaceChange)
check("A14-invalidate-clears", ad.installedEpoch == nil)
throwsRefusal("A15-frame-after-invalidate", .uninstalled) { _ = try ad.frame("f1", host: host()) }
_ = ad.installStage()
let (_, o10) = try! ad.frame("f1", host: host())
if case .produced = o10 { check("A16-reinstall-reproduces", true) } else { check("A16-reinstall-reproduces", false) }
// --- submission: outcome lifecycle (Submission :74-148)
let sub = StereoLookStageSubmission<String>()
check("S1-no-submission", sub.current == nil && sub.installedEpoch == nil)
_ = sub.install()
let oc1 = try! sub.frame("f1", host: host())
if case .produced(let rev) = oc1 { check("S2-produced-installs-current", sub.current != nil && sub.current!.revision == rev) } else { check("S2-produced-installs-current", false) }
_ = try! sub.frame("f1", host: host())
check("S3-unchanged-keeps-current", sub.current != nil)
let epochBefore = sub.installedEpoch!
let oc2 = try! sub.frame("f1", host: host(enabled: false))
check("S4-gated-clears-and-rebinds", oc2 == .gated && sub.current == nil
    && sub.installedEpoch != nil && sub.installedEpoch! != epochBefore)
let oc3 = try! sub.frame("f1", host: host())
if case .produced = oc3 { check("S5-reopen-reproduces", sub.current != nil) } else { check("S5-reopen-reproduces", false) }
// block query (Submission :135-148)
check("S6-block-match", sub.block(admitted: "f1") != nil)
check("S7-block-wrong-frame-nil", sub.block(admitted: "nope") == nil && sub.current != nil)
sub.invalidate(.retire)
check("S8-invalidate-clears-all", sub.current == nil && sub.installedEpoch == nil && sub.block(admitted: "f1") == nil)
_ = sub.install()
let epochA = sub.installedEpoch!
sub.authorityChanged()
check("S9-authority-rebinds", sub.installedEpoch != nil && sub.installedEpoch! != epochA && sub.current == nil)
sub.invalidate(.rebind)
sub.authorityChanged()
check("S10-authority-noop-uninstalled", sub.installedEpoch == nil)
// a payload from a dead epoch stays refused under its own epoch AND under
// the live rebound one (Submission :26-30, Adapter :103-105)
let adZ = StereoLookStageAdapter<String>()
let ez = adZ.installStage()
let (pz, _) = try! adZ.frame("f1", host: host())
adZ.invalidate(.rebind)
_ = adZ.installStage()
throwsRefusal("S11-dead-epoch-refused", .staleStageEpoch) {
    _ = try adZ.consume(pz!, admitted: "f1", installed: ez, revision: pz!.revision) }
throwsRefusal("S12-dead-payload-live-epoch-refused", .staleStageEpoch) {
    _ = try adZ.consume(pz!, admitted: "f1", installed: adZ.installedEpoch!, revision: pz!.revision) }

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
