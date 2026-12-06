import Foundation
import GorAVCore
import GorAVPlaybackCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVSeekComposition

// W-gdb-073: per-codec decode-to-checksum fixtures for the full-codec
// provider (arch-196y item 4(d)). v2: rows run through shapes the product
// admission guard accepts (lane b run 1 RED on bare-file admission); codecs
// admission refuses run as expected-refusal rows asserting the typed
// AudioOpenError.rejected("admission: ...") - findings, not dropped rows.
// v3: negative control flips flac (D3-clean); the five priming-codec rows
// fail D3 by real product behaviour (architect-held finding, not weakened).
// v4 (G0834): per-row lines print d1/d2/d3 digests so D1==D2 is positively
// visible; the packet command runs the control unconditionally in the same
// receipt (base; rc1; control; rc2; test rc1==1 && rc2==0). Every row opens its fixture through the
// REAL FFmpegSoftwareAudioDecoder, pumps the whole stream through the REAL
// BoundAudioPump (packed s16le via the product L3SampleConverter path) and
// FNV-1a digests the PCM. Lane-only: needs the full-codec FFmpeg provider.
//
// Legs per row:
//   D1: full decode -> digest
//   D2: second decoder, same fixture -> digest must equal D1 (determinism)
//   D3: seek(0) on the first decoder, pump again -> digest must equal D1
//       (seek-reset cleanliness of the decoder/converter state)
// Digests are NOT in matrix.json: they exist only on the lane's pinned 7.1
// provider and are attested in the run receipt (attested-marker pattern).
// Negative control: --negative-control flips the FIRST row's D3 expectation
// (D3 must equal D1^1); the control passes iff exactly that row fails with
// its codec id printed.

