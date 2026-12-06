// DVRPUL3Bridge.swift - L6 <-> L3 integration bridge.
// REBIND CHECK v4.3 (pack 2026-10-25, 4664af14, sha256 79d97547...0152):
// the ENTIRE bound surface (L3BorrowError 8 cases, L3CopyRefusal 7 incl.
// malformedNilData, L3CopyResult, L3FrameBorrow public fields,
// sideDataCopy body, withFrameLease signature) is BYTE-IDENTICAL to v4.2 -
// diff-verified. v4.3's changes are elsewhere: ptsTimeBaseNum/Den land on
// FrameObservation (metadata API), NOT on the borrow; copy caps are now
// 32 MiB per copy / 128 MiB aggregate (the lane's own 1 MiB bound stays
// tighter by design); HDR-gate/plane-copy and joint-seek work is not on
// this consumer path. No rebind change needed beyond this note.
// STATUS: AUTHORED-UNCOMPILED. L3 v4.3 is itself UNCOMPILED upstream -
// R2Y compile + safety review pending, runtime hold STAYS. This file exists so the ACTUAL call-site shape is reviewed
// before integration. Do not ship in swift build until L3 compiles and
// clears review. (No mock-FFmpeg typecheck is claimed anywhere in the lane:
// the swiftbinding harness compiles DVRPUSideData.swift only, never this
// file.)
//
// r4.3 rebind to v4.2 (actual source read, not interface assumption);
// v4.3 rebind check above:
// - withFrameLease signature IDENTICAL (handle/session/expectedPTS:
//   Int64/expectedPresentationEpoch: UInt64?/body) - verified by diff.
// - L3FrameBorrow public fields IDENTICAL (sessionEpoch, presentationEpoch,
//   streamIndex, handle, pts: Int64, ...); only isLive internals changed
//   (v4.1 critical-section fix, no consumer impact).
// - L3BorrowError: same 8 cases - exhaustive switch below unchanged.
// - L3CopyRefusal gains .malformedNilData: a side-data ENTRY with a nil
//   payload pointer is a malformed frame, typed-refused - it no longer
//   collapses to .absent (the architect's v4 present-but-NULL finding,
//   fixed producer-side in v4.2 source; UNVERIFIED until compile+review).
// - framePlaneCopySDR removal / framePlaneCopyDerived and the audio-seek /
//   L3AVCoordinator work are NOT on this consumer path (side data only;
//   per Main: derived previews are not for HDR/RPU consumption).
// - v4.2 note (Main): presentationEpoch wraps (&+=) - a generation pin,
//   not an alias proof; the optional pin below is a consistency check,
//   never an identity guarantee.
//
// r4.2 (R2Y actual-compile facts + architect nested-type finding):
// - Types are FULLY QUALIFIED against the actual v4 source: L3FrameBorrow,
//   L3BorrowError, L3CopyResult and L3CopyRefusal are NESTED inside
//   FFmpegSoftwareDecoder (FFmpegSoftwareDecoder.swift:1215-1345).
// - SessionID comes from GorAVCore (trunk Sources/GorAVCore/Boundary.swift)
//   - explicit import, no re-export assumption.
// - sideDataCopy returns NON-OPTIONAL L3CopyResult - no guard let.
// - expectedPTS is a REQUIRED Int64; the caller must refuse nil PTS before
//   calling (v4 typed-refuses missing/ mismatched PTS itself).
// - The kind conversion happens IN THE BODY: the Int32 constant is
//   converted to AVFrameSideDataType with a round-trip check AND compared
//   to the real AV_FRAME_DATA_DOVI_RPU_BUFFER on every call, not only at
//   startup.
// - All eight v4 L3BorrowError cases are switched exhaustively with their
//   actual associated values.

import Foundation
import CFFmpeg
import GorAVCore
import GorAVFFmpegAdapter

