// L2 presenter (block 78d), revision 4 (architect r6 findings 2/3/6 + L8
// r7 seam): resize applies the TYPED geometry outcome and re-reads the
// CANONICAL retained identity from the renderer (no hand-copied ghost
// identity); renegotiate clears the retained identity via the same
// canonical query; sequence overflow is a typed stop (never an alias);
// the seal outcome surfaces typed; the L8 at-commit generation authority
// and plan revoke capabilities pass through.
// CAMetalLayer window + FrameSink replacement for the v1.4 DisplaySink.
// r3 close semantics (finding 1): windowShouldClose is a SYNCHRONOUS
// MainActor close-intent fence - it seals the instance and the renderer
// BEFORE the window closes, so any queued show/resize/fullscreen work is a
// typed drop from that instant; async bounded quiescence follows.
// programmaticClose seals the same way; close() seals, quiesces, THEN
// closes the window, holding its lifetime until teardown. Session identity:
// the presenter mints full FrameIdentity values (sessionID + generation +
// unique sequence + surfaceRevision, r2 finding 3 / L8 r3). Telemetry is
// session-scoped (no recreate contamination). AUTHORED NEW 2026-10-25.
// P31-STEREO-LOOK shared-caller seam (2026-11-22, lane: stereo/photon;
// narrow shared-adapter ownership per Ops assignment): the live
// admission/render seam drives the QUALIFIED v7 stage adapter per
// admitted frame through the StereoLookPresenterSubmission binding
// (StereoLookPresenterBinding.swift, same module - this file is its
// consumer, so the binding is no alias-only "integration"). Admitted
// FrameIdentity minted here flows to the stage UNPROJECTED (full core
// equality, SurfaceContract.swift); production happens AFTER the
// accepted upload and BEFORE renderAndPresent (ticketed path: inside
// the same commit section, so a stage payload can never straddle an
// admission). Stage lifecycle follows the Ops grounding: invalidate +
// fresh-install on surface/geometry/stream/source changes, retire on
// seal/close. The render seam reads stereoStageBlock(admitted:) -
// typed stale-refusal answers nil, never a substitute key. The runtime
// owner (VRRuntimeOwner/StereoProjectionMetal) is untouched: nothing
// here publishes, acknowledges or activates; the title path stays
// disabled; no 180/360 derivation. Host state is an EXPLICIT host
// input (setStereoHostState); this seam invents no pose, geometry or
// layout. NOT_RUN: no compile/native acceptance has run for this seam.
// v9: rebased onto the canonical mac-source-sync presenter (763 lines,
// instinct 55fa3618) per Z4C evidence 09629212.
