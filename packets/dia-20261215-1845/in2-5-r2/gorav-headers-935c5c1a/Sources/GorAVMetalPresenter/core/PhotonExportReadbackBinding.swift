// Packages/gorav/Sources/GorAVMetalPresenter/core/PhotonExportReadbackBinding.swift
// The real rgba16Unorm renderer readback binding for gor's Export As Seen (architect decision 2026-11-26).
//
// What this is:
//   - The (a) seam: renderOffscreen gained a small, explicit, DEFAULTED offscreen render-target format parameter
//     (OffscreenTargetFormat.fromSurfaceContract); every pre-existing caller's behavior is byte-for-byte unchanged.
//     ONLY the qualified export call below may request .rgba16Unorm - the qualification is structural (the
//     PhotonExportReadbackContract value can only come from GorAVCore's throwing eligibility gate). No display
//     surface PixelFormat case was added to SurfaceNegotiator, and the render-pass/commit-wait lifecycle is the
//     SHARED renderOffscreen one, not a copy: the same admission barrier, the same locked overlay gating, the same
//     P31/R1 completion-handler-before-commit and commit-under-gate-lock with the generation check, the same
//     bounded monotonic poll (no waitUntilCompleted), the same timeout-keeps-lease discipline.
//   - The pipeline/render-attachment configuration for the RGBA64 target: same shader source and output transform
//     as the live render state (keyed by its kernel/arm provenance), color attachment .rgba16Unorm, and the correct
//     bytesPerRow (width * 8) at getBytes. The pixel FORMAT alone proves no colour semantics - those come from the
//     qualified contract (matrix/primaries/transfer gated separately) and from the real render route below.
//   - The decision ORDER is the renderer-neutral PhotonExportReadbackCore in GorAVCore (shared with the Linux
//     synthetic-renderer tests): acquire the full frame/revision lease by the four identity legs, EDR/HDR arm
//     refusals on the lease's LIVE state, the alpha gate from the real base route (VT conversion shader writes
//     alpha as the literal 1.0 and the photon chain preserves it; CPU-upload alpha is unproven in this tree and
//     refuses TYPED - no alpha=1 writing anywhere), the overlay DIRECTIVE evaluated at the shared gating point
//     (excludeVideoOnly -> no composite; includeComposited -> the existing path; unresolved + a usable overlay ->
//     contract refusal BEFORE encode), then full-payload hash and a receipt bound to the frame identity legs and
//     the PLANNED output raster. The run/epoch legs on the receipt are caller-claimed labels (owner ACK/seal
//     verification is open BUILD wiring; the hash binds the payload, not the label), with a
//     renderer-neutral close token the gor-side adapter routes back through the producer feed lease's release hook.
//   - On a bounded-poll timeout the staging/lease stay HELD by the completion handler until real GPU completion;
//     the run reports teardownPending and the exportTeardownPending gauge moves; the late completion settles it
//     (exportTeardownSettled). Resources are never released while the GPU may still read them.
//
// NOT_RUN: this file is macOS/Metal-only (#if canImport(AppKit) && canImport(Metal)); it does not compile on Linux
// and its pixel truth (format/range/alpha behaviour of the real GPU path) is UNVERIFIED until the Mac gate runs.
// The decision logic it drives IS covered on Linux through PhotonExportReadbackCore + the synthetic fake renderer
// (Packages/gorav/Sources/photon-export-binding-tests).
