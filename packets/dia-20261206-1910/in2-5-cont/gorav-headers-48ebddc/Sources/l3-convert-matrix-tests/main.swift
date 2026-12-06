import Foundation

// l3-convert-matrix-tests: golden conversion-matrix checker for packet
// W-gdb-013 (N9 format/rate conversion, rewrites W-0279).
//
// Replays matrix.json under the fixed packed s16le stereo 44.1 kHz output
// contract against every enabled lane:
//   - reference: portable ReferenceConverter (always built; no FFmpeg)
//   - provider:  the real pinned L3SampleConverter (only when the product
//                package defines L3_PROVIDER for this target)
// Usage: swift run l3-convert-matrix-tests [path-to-matrix.json]
// Final stdout line: "l3-convert-matrix-tests: <N> PASS, <M> FAIL".
// Exit 0 iff M == 0.

