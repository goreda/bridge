// Witness for implement-colour-refusal-names-its-cause. Pure logic, no AppKit.
import Foundation

var bad = 0
func expect(_ name: String, _ ok: Bool) {
    if !ok { bad += 1; print("WITNESS FAIL \(name)") } else { print("WITNESS PASS \(name)") }
}

// 1. an accepted 6-digit colour keeps its shipped value: &HBBGGRR -> AARRGGBB with aa = 0
expect("six-digit-value", ASSColour.parseColour("&H00FF00") == 0x0000FF00)
expect("six-digit-outcome", ASSColour.parseColourOutcome("&H00FF00") == .argb(0x0000FF00))

// 2. an accepted 8-digit colour keeps its alpha
expect("eight-digit-value", ASSColour.parseColour("&H7F00FF00") == 0x7F00FF00)

// 3. each refusal names its own cause, and the shipped read still answers nil
expect("no-prefix", ASSColour.parseColourOutcome("00FF00") == .refused(.notOverrideColour))
expect("wrong-length", ASSColour.parseColourOutcome("&H0FF0") == .refused(.wrongLength(4)))
expect("not-hex", ASSColour.parseColourOutcome("&HZZFF00") == .refused(.notHexadecimal))
expect("shipped-read-nil", ASSColour.parseColour("&H0FF0") == nil && ASSColour.parseColour("&HZZFF00") == nil)

if bad != 0 { print("WITNESS FAILURES \(bad)"); exit(1) }
print("WITNESS CLEAN 7")
