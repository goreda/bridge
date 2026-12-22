// Witness for implement-scale-refusal-names-which-bound. Pure logic, no AppKit.
import Foundation

var bad = 0
func expect(_ name: String, _ ok: Bool) {
    if !ok { bad += 1; print("WITNESS FAIL \(name)") } else { print("WITNESS PASS \(name)") }
}
func outcome(_ c: Double, _ d: Double, _ r: Bool = false) -> SubtitleTypography.ScaleOutcome {
    SubtitleTypography.adjustedScaleOutcome(current: c, delta: d, reset: r)
}

// 1. an accepted add keeps its shipped arithmetic
expect("add-accepted", outcome(1.0, 0.5) == .scale(1.5))
expect("add-shipped-read", SubtitleTypography.adjustedScale(current: 1.0, delta: 0.5, reset: false) == 1.5)

// 2. reset answers the default whatever the current value
expect("reset-default", outcome(4.0, 0.5, true) == .scale(SubtitleTypography.defaultScale))

// 3. the two bound refusals are separate, and carry what they saw
expect("below-minimum", outcome(0.05, 0) == .refused(.belowMinimum(0.05)))
expect("above-maximum", outcome(20.0, 0) == .refused(.aboveMaximum(20.0)))

// 4. a non-finite input and an overflowing target are separate refusals
expect("non-finite-input", outcome(.infinity, 0) == .refused(.nonFiniteInput))
expect("non-finite-target", outcome(1e308, 1e308) == .refused(.nonFiniteTarget))

// 5. the shipped read still answers nil for a refusal
expect("shipped-read-nil", SubtitleTypography.adjustedScale(current: 0.05, delta: 0, reset: false) == nil)

if bad != 0 { print("WITNESS FAILURES \(bad)"); exit(1) }
print("WITNESS CLEAN 8")
