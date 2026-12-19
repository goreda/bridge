// LANE-0 CONTRACT (architect block 80b, 2026-10-25): the CANONICAL shared
// signatures every lane codes against. Base: trunk c5f06bd + the L1
// timing/lifecycle work (the integrated slice). The architect reviews THIS
// branch before any lane rebases onto it. No main merge, no kit, no
// acceptance claim.
//
// 1. FrameSink.show RETURNS Bool (PlaybackCore.swift) - SETTLED. true =
//    the frame was ADMITTED onto the display path; false = fenced/refused
//    (typed reason logged). Bool means ADMISSION, NOT GPU completion
//    (L2 r7 fact): no display-completion semantics are carried here.
//    The retired Void variant cannot express a fenced upload.
//    FramePump count semantics are pinned WITH the signature (L2 r7 fact):
//    shown counts only accepted shows; fencedShows is separate; dropped
//    counts decision drops; waits counts waits; a cancelled wait is a
//    typed cancel, never an elapsed wait; non-finite/out-of-order pts are
//    typed drops, never traps.
//    SourceFrame carries 8-bit RGBA ONLY (L2 r7 fact): no 16F/HDR carrier
//    exists in the slice; any HDR pixel claim for this slice is FALSE.
//
// 2. AudioSink (below): the canonical audio-output seam. Boundary refusals
//    are TYPED COUNTS, never traps; construction is failable, never
//    fatalError.
//
// 3. Clock: PlaybackClock.nowSeconds() MUST be MONOTONIC
//    (CACurrentMediaTime or equivalent). A wall-clock source is a
//    contract violation: waits, drains and deadlines assume time never
//    jumps.
//
// 4. Stop/close receipts: an orderly stop RETURNS EVIDENCE, not void.
//    Audio: PCMRingReceipt snapshotted BEFORE any ring reset. Decoder:
//    CloseReport via closeAndReport. A stop receipt with residual==0 is
//    LOCAL QUIESCENCE of a bounded drain (L2 r7 fact) - NOT a provider
//    guarantee about future callbacks; callback lifetime is governed by
//    the admission cell (constraint A), not by any SDK claim.
//    A teardown that cannot produce its receipt is TERMINAL.
//
// RESOURCE POLICY (architect 80b constraints A-D, summary):
///  A. Callback admission CAS (AdmissionCell): bit63 RETIRED + reader
///     count on one lock-free C cell. Post-retire callbacks touch NO
///     payload and render silence. Owner retires FIRST, then drains
///     admitted readers to zero before reset/reuse/dispose.
///  B. Shared rings are reused ONLY after retire + readers==0 + producer
///     join, in that order. Stale callbacks write NOTHING (no shared
///     event-ring producer across generations).
///  C. Tombstones hold the sink WEAKLY: a retired registration retains
///     only its small context, never the sink/rings/ledger. A
///     PROCESS-GLOBAL registry bounds retained terminal payloads
///     (count + byte estimate); start() refuses TYPED at the ceiling.
///     The ceiling VALUES (8 payloads / 64 MiB in AudioUnitSink) are
///     LANE-0 REVIEW VALUES - no approved numeric cap claim.
///  D. ANY teardown error/timeout: no reset, no reuse, no new start;
///     typed failed, payload retained + registered.
//
// SESSION IDENTITY (architect full verdict S4 - SETTLED): playback
// identity is OWNER-ISSUED and opaque, minted ONLY by
// PlaybackIdentityAuthority (GorAVCore), shared across
// decoder/audio/display/ledger for a run, with a SEPARATE
// seek/presentation revision (a seek bumps the revision, never the
// session). Issuance is atomic with TYPED EXHAUSTION at wrap. The
// SessionID public init carries NO authority (test fixtures only);
// per-lane minting, String->Int hashing, and fixed shell epochs are
// contract violations. The shell's fixed SessionID(epoch: 1/2) sites are
// migrated to authority issuance in this branch.
//
// SUBTITLES: L2's setSubtitlePlanAuthority exists with NO caller/wiring
// (OPEN). It is OUT of the first slice; no barrier is claimed closed.
