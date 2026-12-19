// GorAVHDR L5 - L3 v4 bounded acquisition factory (PRODUCTION binding seam).
// STATUS: AUTHORED 2026-10-25 against the L3 v4 API delivered via Main
// (l3-patch-v4-2026-10-25 zip; that pack is UNCOMPILED/not-accepted upstream
// and the unsafe-L3 runtime hold STILL stands). This file is module-gated
// on GorAVFFmpegAdapter: it never affects the standalone harness build and
// is itself NOT_COMPILED / NOT_RUN until L3 v4 compiles safely. R2Y's
// independent check (13:11) confirmed the r5 L3Binding is value-mapping
// only with no real producer integration - THIS file is the missing real
// acquisition half:
//   1. acquire the scoped borrow with REQUIRED expectedPTS (+ optional
//      presentation-epoch pin) - L3 typed-refuses stale sessions, epoch
//      mismatches, missing/mismatched PTS, invalid leases, reentrancy;
//   2. take TYPED bounded plane copies (L3CopyResult bytes/absent/refused)
//      INSIDE the live borrow turn - the frame pointer is nilled at turn
//      end, so bytes escape only as owned copies;
//   3. assert each copy's length equals the visible-geometry derivation
//      (rowBytes x rows from the canonical 10-bit 4:2:0 layout) - a
//      copy-length mismatch is a typed failure, never a reinterpretation;
//   4. build the L5 snapshot from OWNED bytes + the borrow's own HDR
//      descriptor (tri-state signal values, mastering xy, chroma location)
//      and run the pure-Swift binding/adapt OUTSIDE the borrow turn.
// KNOWN PRODUCER-CONTRACT GAP (L4/L3 review 13:12; cap figure corrected
// r2 after independent review B): the v4 per-copy cap at current trunk is
// borrowPerCopyCap = 32 MiB (FFmpegSoftwareDecoder.swift, "per copy 32 MiB
// covers ONE DCI-4K"), NOT the 1 MiB this comment previously stated - a
// 1080p luma plane (1920x1080x2 = 4,147,200 bytes) now FITS the cap. The
// gap that remains is contract feasibility for LARGER-than-DCI-4K single
// copies; the stale 1 MiB number overstated it. The producer bounded-copy contract feasibility is
// with the L3 writers; until a contract that covers real geometry lands,
// this factory propagates the typed refusal (copyRefused) - it never
// chunks, never reinterprets, and never consumes the L3 DERIVED 8-bit
// "SDR" plane product (force-tagged bt709, NOT a tone-map transform) as
// SDR input. Originals only, or refusal.
