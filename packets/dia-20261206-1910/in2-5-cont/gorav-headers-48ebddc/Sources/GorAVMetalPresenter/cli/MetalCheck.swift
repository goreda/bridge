// L2 presenter (block 78d), revision 5 (architect r6 findings 1-6 + L8 r7 seam):
// gorav-metal-check witness matrix. Every section states what it PROVES;
// offscreen readback is offscreen evidence, never scanout proof; the
// owner's visual/audio verdict stays the display evidence (78c).
// A per-frame readback identity, both sinks (GPU witness EVERY frame)
// B orientation probe              C REAL window resize + drawable geometry
// D fullscreen round-trip receipts E seal fence / QUEUED race / stale /
//   recreate / in-flight stress    G invalid-input + byte-budget rejections
// H decode-error cleanup witness   F real-fixture ordered parity vs v1.4
// I HDR contract validation        J 16F upload + float readback path
// K overlay identity/geometry/space witnesses   R renegotiate epoch witness
// AUTHORED NEW 2026-10-25, L2 lane.
