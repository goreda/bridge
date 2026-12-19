// portable/main.swift
// WTCropSamplePlan portable check: crop-detect sampling cadence (usable ranges, even spread, farthest-point order, playhead window doubling, cache-tail fallback) of WTCropSamples extracted verbatim from the real Stereo/Source.swift by run.sh. Linux headless; not native, no product code.
// Uses: Foundation
// Engine: none
import Foundation

var bad = 0, n = 0
func check(_ ok: Bool, _ what: String) { n += 1; if !ok { bad += 1; print("MISMATCH", what) } }
func near(_ a: Double, _ b: Double) -> Bool { (a - b).magnitude < 1e-9 }

check(WTCropSamples.sampleCount == 12 && WTCropSamples.tailMargin == 1.5 && WTCropSamples.minRange == 3.0, "constants")
check(WTCropSamples.tailWindow == 240.0 && WTCropSamples.manualHalfSpan == 12.0 && WTCropSamples.autoBaseHalfSpan == 12.0, "window constants")

// usable: tail margin kept, sub-minRange dropped, start clamped, sorted
let u = WTCropSamples.usable([(10.0, 20.0), (0.5, 2.0), (-5.0, 8.0)])
check(u.count == 2 && near(u[0].0, 0) && near(u[0].1, 6.5) && near(u[1].0, 10) && near(u[1].1, 18.5), "usable margins and filter")
check(WTCropSamples.usable([(1.0, 2.0)]).isEmpty, "short range dropped")

// spread: even over the union length, chronological
let sp = WTCropSamples.spread([(0, 10), (20, 30)], count: 4)
check(sp == [2.5, 7.5, 22.5, 27.5], "spread over union length")
check(WTCropSamples.spread([(0, 10)], count: 0).isEmpty, "zero count empty")

// spreadOrder: seed-nearest first, then always farthest from taken
check(WTCropSamples.spreadOrder([0, 10, 20, 30], seed: 9) == [10, 30, 0, 20], "farthest-point order")

// manual: +/-12s around the frame on screen, widenLevel irrelevant
let man = WTCropSamples.plan(ranges: [(0, 300)], playhead: 100, manual: true, widenLevel: 5)
check(man.count == 12 && man.allSatisfy { $0 >= 88 && $0 <= 112 }, "manual window")
check(near(man.first ?? 0, 99), "manual starts at the sample nearest the frame on screen")

// automatic: playhead-anchored window doubles per widen level
let a0 = WTCropSamples.plan(ranges: [(0, 300)], playhead: 100, manual: false, widenLevel: 0)
let a1 = WTCropSamples.plan(ranges: [(0, 300)], playhead: 100, manual: false, widenLevel: 1)
check(a0.count == 12 && a0.allSatisfy { $0 >= 88 && $0 <= 112 }, "auto level 0 window")
check(a1.count == 12 && a1.allSatisfy { $0 >= 76 && $0 <= 124 } && a1.contains { $0 < 88 || $0 > 112 }, "auto level 1 doubles the window")
check(a1.count == a0.count, "sample count never grows with the window")

// window stays inside downloaded ranges: playhead outside cache clamps to the nearest range
let off = WTCropSamples.plan(ranges: [(0, 50), (200, 300)], playhead: 100, manual: false, widenLevel: 0)
check(off.count == 12 && off.allSatisfy { $0 >= 36.5 && $0 <= 48.5 }, "clamped to nearest downloaded range")

// no playhead: newest 240s of cache, newest sample first
let tail = WTCropSamples.plan(ranges: [(0, 100), (200, 500)], playhead: nil, manual: false, widenLevel: 0)
check(tail.count == 12 && tail.allSatisfy { $0 >= 258.5 && $0 <= 498.5 } && near(tail.first ?? 0, tail.max() ?? -1), "cache-tail fallback newest first")
check(WTCropSamples.plan(ranges: [], playhead: 100, manual: false).isEmpty, "nothing usable, nothing sampled")

print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
