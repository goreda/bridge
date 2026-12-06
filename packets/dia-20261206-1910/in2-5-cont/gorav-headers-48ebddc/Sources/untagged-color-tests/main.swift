import Foundation
import GorAVPlaybackCore

// untagged-color-tests (arch-196x item 2, v4.4 amendment, lane b): Linux proof
// of the mpv-parity colour policy for the DIRECT 8-bit lease path, plus the
// matrix-parameterized RGB stage it drives.
//
//   1. guessMatrix boundaries: bt709 at width >= 1280 or height > 576, else
//      bt601 (the default mpv path's guess), both branches and edges.
//   2. resolveDirectMatrix: tagged matrix wins at any resolution; untagged +
//      no HDR side data guesses; HDR side data / HDR transfer / unknown tags /
//      unmapped matrix names stay UNRESOLVED (nil = facade fallback-to-mpv).
//   3. Converter goldens: byte-exact RGBA for known YUV triples under both
//      matrices (golden values computed independently with Python's integer
//      arithmetic on the documented fixed-point formula, 2026-11-16).
//   4. Regression: the refactored converter's .bt601 output is byte-identical
//      to the legacy hard-coded formula, and the defaulted `matrix:` keeps
//      existing callers byte-identical.
//   5. Negative control: a deliberately wrong golden is caught (the suite can
//      fail), then the suite's own totals are reported honestly.
//
// Marker line: `untagged-color-tests: <N> PASS, 0 FAIL`. Exit 0 = all green.

