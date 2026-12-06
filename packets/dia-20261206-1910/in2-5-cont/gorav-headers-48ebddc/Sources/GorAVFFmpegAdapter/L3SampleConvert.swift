// AUTHORED NEW (2026-10-25, L3 formats/hardware-decode lane).
// swresample-backed conversion of any L3-admitted decoded audio frame to the
// audio sink contract: packed s16le stereo 44.1 kHz. M1 admission is AAC
// only on this path; broader codec support is not implied by conversion. Conversion context
// is cached per (format, rate, layout) and re-initialized on change.
// Sync policy (when the sink consumes these chunks) stays with L1; this lane
// owns only the format/rate/channel landing.
import Foundation
import CFFmpeg

