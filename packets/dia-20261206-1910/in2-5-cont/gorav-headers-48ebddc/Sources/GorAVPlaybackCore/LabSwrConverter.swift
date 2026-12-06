// Lab streaming audio converter (G0740 / 195b-N9, lab: 1nstinct), additive
// consumer seam: line-faithful Swift port of kits/n9-swr/v3/swc.c v3 - the
// converter STATE MACHINE on top of a libswresample backend: bounded
// timestamp math, int cap checks, zero-input contract, reset error
// propagation, generation/stale/flush semantics, format/layout negotiation.
// The DSP itself stays in real libswresample (v1 own-resampler was REJECTED
// by the lab; the port deliberately does not reimplement resampling): the
// backend is a protocol bound at integration. Parity harness in the kit
// binds this port and the C carrier to the same pinned FFmpeg 7.1 static
// libs (libswresample 5.3.100, libavutil 59.39.100) and diffs full
// behaviour incl. output sample hashes.
// Pinned-7.1 rerun of the lab suite: byte-identical to saved test_output.txt
// (checks 813 failed 0). Mac/Metal NOT_TESTED.

import Foundation

