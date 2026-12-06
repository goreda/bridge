// audio-continuity-tests: the converted-audio PTS gate tolerance unit.
// Exact values measured 2026-11-16 on the live mux HLS segment leg
// (plan/evidence/2026-11-16-hls-candidate/, run-segment.log): a 90 kHz
// mpegts audio timebase whose PTS ladder is not sample-aligned; per-frame
// offsets from a sample-exact cursor oscillate within +/-0.61 samples
// (probe: 63 frames, max |61|/4410000 s) and never accumulate. The gate
// must treat sub-sample differences as continuous: they cannot be
// gap-filled (gap fill works in whole samples) and signal no missing audio.
import Foundation
import GorAVCore
import GorAVFFmpegAdapter
import GorAVNativeProbeKit

