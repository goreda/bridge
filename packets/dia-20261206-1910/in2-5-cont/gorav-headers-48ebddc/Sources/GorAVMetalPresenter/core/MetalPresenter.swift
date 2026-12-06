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
