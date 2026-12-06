// DVRPUSideData.swift - gorav block 78 L6: RPU via FFmpeg side data (primary path).
// Base: gorav trunk main c5f06bd (v1.4 exact base, FFmpeg n8.0.1 @ 894da5ca).
// STATUS r4.1: TYPECHECKED + LIVE-RUN on Linux Swift 6.0.3 against the real
// GorAVDVRPU C core and a fake borrow (dovi-selftest/swift, clearly marked).
// NOT YET RUN against the real L3 decoder: L3 v4 is UNCOMPILED upstream
// (R2Y compile + safety review pending; runtime hold stays). Mac build via
// swift build on the trunk is STILL UNRUN.
//
// r4 (architect review part 1/2 findings 1-2):
// - Typed producer fetch: a nil/absent conflation can no longer classify a
//   producer error or an oversize refusal as "non-DV content". .absent is
//   emitted ONLY when the producer proves absence; L3 v3.1's sideDataCopy
//   cannot prove it, so the v3.1 bridge maps nil -> .unavailable.
// - No precondition traps: a nonconforming producer returning more than the
//   bound gets a typed refusal, never a crash.
// - Kind binding: the RPU side-data kind is a pinned constant of this
//   module, not a caller-supplied Int32, so no caller can relabel non-RPU
//   bytes as an RPU receipt. The integration bridge checks the constant
//   against the real AVFrameSideDataType at startup.
// - Semantic receipt: the observation carries the C core's header-parse
//   outcome (not just bytes), so .ok is a parsed-RPU receipt, and parse
//   failure degrades the receipt instead of hiding it.
// Consumer scope (unchanged): never sees an AVFrame pointer, never wraps
// pointer+UInt64, hashes the OWNED copy after it leaves the lease, stores
// nothing borrowed. The borrow protocol does NOT prove producer
// enforcement - budget/scope/token/stream/PTS identity enforcement remains
// L3 v4 producer work.

import Foundation
import GorAVDVRPU

/// AV_FRAME_DATA_DOVI_RPU_BUFFER in the pinned FFmpeg n8.0.1 @ 894da5ca
/// (libavutil/frame.h enum position 23), VERIFIED by a compiled assert
/// against the pinned headers (dovi-selftest/swift/kindcheck.c output in
/// TESTLOG). The integration bridge MUST check this against the real
/// CFFmpeg constant at startup (see DVRPUL3Bridge.swift).
