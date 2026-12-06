// L2 presenter (block 78d), revision 5 (architect r6 FULL review findings
// 1-6 + L8 r7 seam coordination):
// 1 COMMIT GATE: post-drawable + pre-commit sealed re-checks; a blocked
//   nextDrawable can never commit after seal/window close. seal() returns
//   a TYPED outcome with a keepalive-stall barrier (progress heartbeat at
//   admission/drawable/gate; a stalled bracket expires typed). Offscreen
//   renders take the SAME admission barrier; their completion wait is
//   BOUNDED (monotonic poll; on timeout the completion handler keeps the
//   lease/admission/bytes - no unsafe early release).
// 2 RETAINED FRAME: geometry changes are validated + typed; the retained
//   frame is REBOUND under a canonical renderer-issued identity at the new
//   revision (textures are drawable-independent); its stored overlay plan
//   is re-keyed and re-stamped, never silently dropped; renegotiate clears
//   the ring AND the retained identity (no presenter ghost identity).
// 3 PER-FRAME OVERLAY LEASES: a STORE keyed by FULL FrameIdentity (a bare
//   present of frame B never clobbers frame A's plan); registration is
//   PRE-COMMIT at the final gate (no post-commit race); validation is FULL
//   identity equality + epoch under lock; plan revisions echo in records,
//   receipts and readbacks; L8 can REVOKE plans (typed). L8 r7 at-commit
//   CURRENT-GENERATION check: a registered authority is queried at the
//   final gate; a superseded/withdrawn plan is a typed refusal there,
//   never only a post-hoc echo.
// 4 16F: payload length checked in BYTES (r6 passed the WORD count against
//   a byte expectation, refusing EVERY 16F upload); length first, then the
//   NaN/Inf scan.
// 5 BYTES: ghost retired bytes reclaimed when no legacy readers exist;
//   temporaries accounted in a GLOBAL in-use ledger (renderer-internal
//   bound 256 MiB) ON TOP of the per-call 64 MiB seam cap aligned with
//   L8 r7 OverlayBudget.maxBytes (67_108_864) - the seam never produces a
//   buffer this renderer must refuse on size.
// 6 TRANSITIONS: state/revision derived INSIDE the serialized transition
//   (geometry during the drain is carried, never overwritten); mutation
//   only via the TransitionContext surface; CAMetalLayer applies hop to
//   the MainActor with admission still sealed; epoch/revision/sequence
//   overflow seals typed, never aliases; close() splits ONE monotonic
//   budget between the barrier and the drain; all seconds validated
//   finite/positive (no NaN/negative UInt64 trap).
// AUTHORED NEW 2026-10-25, L2 lane.
