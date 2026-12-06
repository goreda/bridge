// AUTHORED NEW (2026-10-25, L3 formats/hardware-decode lane).
// swscale-backed conversion of admitted 10-bit software frames to yuv420p
// 8-bit, the format the trunk's bounded plane allowlist and the display sink
// already model. Conversion is measured (context cached per geometry/format),
// bounded (refusal, never a guess, on any conversion failure), and honest:
// 10-bit to 8-bit is a bit-depth reduction for the 8-bit pipeline, NOT tone
// mapping; that is stated in PATCH_NOTES, not hidden.
import Foundation
import CFFmpeg

