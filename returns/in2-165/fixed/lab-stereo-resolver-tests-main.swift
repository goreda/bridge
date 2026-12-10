import Foundation
@testable import GorAVPlaybackCore

// 1ns-192 standalone harness for LabStereoResolver (card 1ns-192, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/LabStereoResolver.swift. NOT_RUN: no toolchain on this machine.
// Grep of the d323efd5 tree: no test target references LabStereo*; the card's
// statement holds. Imports: none beyond the Swift standard library (no
// Foundation import in the product file), so no Linux-missing framework.
// All observations below are invented lab data.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }

// stereoViewWord: every layout x eye combination (:101-111)
check("S1-mono-no-eye", LabStereoResolver.stereoViewWord(layout: .mono, eye: nil) == "mono")
check("S2-mono-left", LabStereoResolver.stereoViewWord(layout: .mono, eye: .leftFirst) == "mono")
check("S3-mono-right", LabStereoResolver.stereoViewWord(layout: .mono, eye: .rightFirst) == "mono")
let stereoLayouts: [LabStereoLayout] = [.sideBySide, .topBottom, .frameSequential, .rowInterleaved,
                                        .columnInterleaved, .checkerboard, .anaglyph]
for (i, lay) in stereoLayouts.enumerated() {
    check("S4-\(i)-left", LabStereoResolver.stereoViewWord(layout: lay, eye: .leftFirst) == "left")
    check("S5-\(i)-right", LabStereoResolver.stereoViewWord(layout: lay, eye: .rightFirst) == "right")
    check("S6-\(i)-no-eye", LabStereoResolver.stereoViewWord(layout: lay, eye: nil) == nil)
}
// projectionWord: every projection (:113-119); "vr180" is unreachable (:20-22)
check("S7-proj-flat", LabStereoResolver.projectionWord(.flat) == "flat")
check("S8-proj-equirect", LabStereoResolver.projectionWord(.equirect) == "equirect")
check("S9-proj-cubemap", LabStereoResolver.projectionWord(.cubemap) == nil)
check("S10-proj-mesh", LabStereoResolver.projectionWord(.mesh) == nil)
// resolve: empty input (:125-127)
check("S11-empty", LabStereoResolver.resolve([:]).stereoView == nil && LabStereoResolver.resolve([:]).projection == nil)
// precedence codecSEI > containerSideData > trackMetadata (:96-97, :130-146)
func obs(_ l: LabStereoLayout?, _ e: LabStereoEyeOrder? = nil, _ p: LabStereoProjection? = nil,
         _ u: [LabStereoUnknown] = []) -> LabStereoObservation {
    LabStereoObservation(layout: l, eyeOrder: e, projection: p, unknowns: u)
}
let r1 = LabStereoResolver.resolve([.codecSEI: obs(.sideBySide, .rightFirst),
                                    .containerSideData: obs(.sideBySide, .leftFirst),
                                    .trackMetadata: obs(.mono)])
check("S12-sei-wins", r1.stereoView == "right")
check("S13-conflict-typed", r1.conflicts.count == 2 && r1.conflicts[0].keptTier == .codecSEI
    && r1.conflicts[0].droppedTier == .containerSideData && r1.conflicts[0].kept == "right"
    && r1.conflicts[0].dropped == "left" && r1.conflicts[0].field == .layout)
check("S14-conflict-second", r1.conflicts[1].droppedTier == .trackMetadata && r1.conflicts[1].dropped == "mono")
let r2 = LabStereoResolver.resolve([.containerSideData: obs(.topBottom, .leftFirst),
                                    .trackMetadata: obs(.sideBySide, .rightFirst)])
check("S15-container-over-track", r2.stereoView == "left" && r2.conflicts.count == 1
    && r2.conflicts[0].keptTier == .containerSideData)
// agreeing tiers: no conflict (:137-141)
let r3 = LabStereoResolver.resolve([.codecSEI: obs(.sideBySide, .leftFirst),
                                    .trackMetadata: obs(.sideBySide, .leftFirst)])
check("S16-agree-no-conflict", r3.stereoView == "left" && r3.conflicts.isEmpty)
// stereo without explicit eye: never guessed, preserved as unknown (:132-135)
let r4 = LabStereoResolver.resolve([.codecSEI: obs(.sideBySide)])
check("S17-no-eye-nil", r4.stereoView == nil)
check("S18-no-eye-unknown", r4.unknowns.count == 1 && r4.unknowns[0].field == .eyeOrder
    && r4.unknowns[0].tier == .codecSEI)
// layout and eye never combined across tiers (:72-73)
let r5 = LabStereoResolver.resolve([.codecSEI: obs(.sideBySide),
                                    .trackMetadata: obs(nil, .leftFirst)])
check("S19-no-cross-tier-eye", r5.stereoView == nil)
// lower mappable tier still wins when higher tier is unmappable (:130-146)
let r6 = LabStereoResolver.resolve([.codecSEI: obs(.sideBySide), .trackMetadata: obs(.mono)])
check("S20-lower-tier-fills", r6.stereoView == "mono" && r6.conflicts.isEmpty)
// unmappable projection preserved, mappable lower tier fills (:148-166)
let r7 = LabStereoResolver.resolve([.codecSEI: obs(nil, nil, .cubemap),
                                    .trackMetadata: obs(nil, nil, .equirect)])
check("S21-proj-lower-fills", r7.projection == "equirect")
check("S22-proj-unknown-row", r7.unknowns.contains { $0.field == .projection && $0.tier == .codecSEI })
// projection conflict (:157-161)
let r8 = LabStereoResolver.resolve([.codecSEI: obs(nil, nil, .flat),
                                    .containerSideData: obs(nil, nil, .equirect)])
check("S23-proj-conflict", r8.projection == "flat" && r8.conflicts.count == 1
    && r8.conflicts[0].field == .projection && r8.conflicts[0].dropped == "equirect")
// parser-carried unknowns pass through in pinned tier order (:168)
let unk = LabStereoUnknown(tier: .trackMetadata, field: .layout, format: "mkv", rawValue: 99)
let r9 = LabStereoResolver.resolve([.trackMetadata: obs(.mono, nil, nil, [unk]),
                                    .codecSEI: obs(nil, nil, nil, [LabStereoUnknown(tier: .codecSEI, field: .projection, format: "h264", rawValue: 7)])])
check("S24-unknowns-order", r9.unknowns.first?.tier == .codecSEI && r9.unknowns.last?.rawValue == 99)
check("S25-unknowns-verbatim", r9.unknowns.contains(unk))

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
