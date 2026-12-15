// L2 presenter (block 78d), revision 3 (architect L2 r2 findings 1/3/4/7 +
// L8 r3 seam flag): ONE surface negotiation contract, shared with L5
// (HDR10/HLG/EDR) and L8 (subtitles) BEFORE any render fork.
// r3: FrameIdentity is the full immutable frame lease identity
// (sessionID + generation + unique sequence + trackRevision +
// surfaceRevision) - a bare generation UInt64 is NOT collision-free across
// allocators (L8 r3). Transfer covers sRGB/linear/PQ/HLG with a typed
// colorspace mapping table; HDR provenance is range/finite-validated;
// EDR/16F/signal consistency is validated typed (no HDR implied by enum
// cases). Public memberwise init (r2 finding 7: the synthesized one is
// internal, external lanes could not construct). AUTHORED NEW 2026-10-25.
