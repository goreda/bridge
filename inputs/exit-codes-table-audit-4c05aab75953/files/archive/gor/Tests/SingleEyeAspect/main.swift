import Foundation

func require(_ c: Bool, _ m: String) { if !c { print("FAIL \(m)"); exit(1) } }
func near(_ a: Double?, _ b: Double) -> Bool { a.map { abs($0 - b) < 1e-9 } ?? false }

// 3840x1080 side-by-side: one eye is 1920x1080.
require(near(CropSourcePacking.singleEyeAspect(packedAspect: 3840.0 / 1080.0, stereo: true, topBottom: false), 1920.0 / 1080.0), "sbs halves the width")
// 1920x2160 over-under: one eye is 1920x1080.
require(near(CropSourcePacking.singleEyeAspect(packedAspect: 1920.0 / 2160.0, stereo: true, topBottom: true), 1920.0 / 1080.0), "ou halves the height")
// Mono keeps its aspect, also when the top-bottom flag is stale.
require(near(CropSourcePacking.singleEyeAspect(packedAspect: 16.0 / 9.0, stereo: false, topBottom: false), 16.0 / 9.0), "mono unchanged")
require(near(CropSourcePacking.singleEyeAspect(packedAspect: 16.0 / 9.0, stereo: false, topBottom: true), 16.0 / 9.0), "mono ignores stale topBottom")
// Unusable input is nil, never an invented aspect.
for bad in [nil, 0.0, -1.0, Double.nan, Double.infinity] as [Double?] {
    require(CropSourcePacking.singleEyeAspect(packedAspect: bad, stereo: true, topBottom: false) == nil, "unusable aspect \(String(describing: bad))")
}
// The flags the controller feeds in are the ones the helper consumes.
let sbs = CropSourcePacking.flags("flat-sbs"), tb = CropSourcePacking.flags("flat-tb"), mono = CropSourcePacking.flags("mono")
require(near(CropSourcePacking.singleEyeAspect(packedAspect: 2.0, stereo: sbs.stereo, topBottom: sbs.topBottom), 1.0), "flat-sbs flags")
require(near(CropSourcePacking.singleEyeAspect(packedAspect: 2.0, stereo: tb.stereo, topBottom: tb.topBottom), 4.0), "flat-tb flags")
require(near(CropSourcePacking.singleEyeAspect(packedAspect: 2.0, stereo: mono.stereo, topBottom: mono.topBottom), 2.0), "mono flags")
print("PASS single-eye window aspect for sbs, over-under, mono and unusable input")
