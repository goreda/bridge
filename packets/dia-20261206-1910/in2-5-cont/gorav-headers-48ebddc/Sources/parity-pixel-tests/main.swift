import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVPlaybackCore

// parity-pixel-tests (arch-196x item 2): proves the untagged mpv-parity rule
// END TO END at the pixel level, on the real product path:
//   FFmpegSoftwareDecoder.open -> frameDecoded -> framePlaneCopyDerived
//   (v4.4 amendment: untagged + no HDR side data -> .sdrCompatible;
//   matrix guess bt709 at w>=1280 or h>576 else bt601, named in provenance)
//   -> YUV420Converter with the provenance-named matrix -> per-channel
//   FNV-1a-64 vs the kit golden (kits/e1-corpus/*.golden.json).
// The golden's reference chain mirrors the CFFmpeg shim's sws flags and the
// converter's fixed-point formula exactly, so a match is byte-exact; a
// wrong-matrix product path (e.g. 601 applied to 1080p) CANNOT match.
// Usage: swift run parity-pixel-tests <fixture> <golden.json> [sampleFrame]
// Exit 0 PASS, 1 FAIL, 2 NOT_RUN (typed decoder/admission refusal).

