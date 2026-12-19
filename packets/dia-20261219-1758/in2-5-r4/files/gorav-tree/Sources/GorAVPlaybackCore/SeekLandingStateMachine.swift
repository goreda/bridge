// SeekLandingStateMachine (lane in2-1, gorav M1b L2): ONE pure Swift state
// machine for the seek leg: frame0 gate, audio first-frame landing,
// mute/unmute, timeout policy. Foundation only, no AppKit, no concurrency
// primitives beyond what the reducer needs (it is value-typed: callers own
// scheduling). Tests ride inside the module (SeekLandingTests.run()).
//
// Grounding (src/gorav@4dbed5f4):
// - 189k PERMANENT ENGINE RULE (ReadinessAnchorSession.swift header): the
//   audio clock starts only after frame 0 of the generation is decoded AND
//   presented; after every seek the queue is flushed, the first frame is
//   presented, then the clock restarts. A clock start before the anchor is
//   REFUSED, never silently permitted.
// - SeekComposition.swift coordinateSeekAudio order: producer stopped+joined
//   -> VIDEO commit -> ONLY on commit: frame0 gate -> ring reset -> audio
//   provider seek -> resume producer. Refusals after commit CLOSE the audio
//   leg (typed mute); a refused VIDEO seek mutates nothing (producer resumed,
//   ring intact).
// - SeekComposition.swift parkedVideo: while the render path is quiesced the
//   frame0 gate is vacuous; the producer is resumed with a NIL shared anchor
//   (the supported video-refused-resumed shape) and the pump's landing
//   discipline re-arms the presentation anchor at the first accepted present
//   after resume. This is the pre-existing supported nil-anchor shape.
// - archive/STATUS.md:144: pumpDidFinish sets tornDown (EOF teardown) - a
//   torn-down gate is a distinct gate outcome, not a timeout.
// - Gate window: 10 s (STATUS.md:13 "10s frame0 catch-up guard restored";
//   the unparked gate window is the grounded constant, STATUS.md:97).
//
// r2 (owner block dia-20261206-1810, architect review of H-0757; target blob
// 11dfac51c6dd9844a23df576911a077fe5d66e64): four required changes.
// 1. beginSeek accepted from EVERY phase: a new generation from
//    landed/muted/failed, a supersede from seeking/gating/rearmedLanding/
//    awaitingAudioLanding. Late events of a superseded generation are
//    ignored by generation tag (advance(_:taggedGeneration:)).
// r4 (in2-32): the strict landing deadline compares an integer (seconds, attoseconds) pair (ExactElapsed);
//    .tick(elapsedSeconds:) is a wrapper over it and advanceExactTick takes the pair directly.
// 2. Landing deadline: rearmedLanding/awaitingAudioLanding take
//    tick(elapsedSeconds:); at the window (same grounded 10 s constant)
//    -> typed failSeek("landingTimeout") with the unmuted audio state
//    reported explicitly (audio was never muted on the landing path;
//    muting exists only as closeAudioTypedMute). Never an endless wait.
// 3. The machine OWNS the post-commit audio-leg ordering: beginSeek stores
//    targetSeconds; ringResetDone itself emits
//    [seekAudioProvider(target), resumeProducer(anchored: anchorPresented)].
//    postCommitAudioChain() remains as a PURE READ of the same data.
// r3 (desk H-0764 audit, block dia-20261207-1415): (1) untagged non-beginSeek
// events are dropped; (2) landing deadline is strictly past the window (>);
// (3) cancel is also honoured in seeking (see README).
// 4. cancelRequested honoured in gating/rearmedLanding/awaitingAudioLanding
//    (it already was in seeking).
//
// RUN witnesses (archive/STATUS.md:36,:45, cut verbatim into the fixtures
// below):
// - RUN4: gate stayed ALIVE, no frame ever became presentable
//   (uploads=0/submits=0, refusals noPixels:4), window elapsed ->
//   seekFrame0Timeout. A genuine timeout refusal: no landed frame exists.
// - RUN5: gate returned NIL with tornDown=true cancelled=false (x3) while
//   frames HAD entered the pipeline (uploads=2, submits=2, nilUploadIDs=0,
//   refusals=[:]) but none was shown yet; the leg classified the teardown
//   nil as a timeout and muted audio (audioSeek:firstFrameTimeoutMuted).
//   The M1b defect: a TEARDOWN nil with presentable frames in flight is not
//   a timeout. The machine re-arms through the supported nil-anchor shape
//   and lands the first accepted present; the RUN5 replay ends in a landed
//   frame.
