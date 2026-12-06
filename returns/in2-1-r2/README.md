# returns/in2-1-r2 - in2-1 revision 2 (packets/dia-20261206-1810/in2-1-r2)

Whole-file revision of SeekLandingStateMachine.swift (r1 = H-0757, sha256
0ca73c31..., git blob 11dfac51c6dd9844a23df576911a077fe5d66e64, verified
byte-identical to the packet attachment before editing).

The four required changes (TASK.md):
1. beginSeek accepted from EVERY phase (universal case): new generation from
   landed/muted/failed, supersede from seeking/gating/rearmedLanding/
   awaitingAudioLanding. advance(_:taggedGeneration:) drops events tagged
   with a superseded generation. Tests: reseekTwiceLands (two seeks both
   land, old-generation event ignored by tag), scrubFiveLandsLast (5 seeks,
   only the last lands; a landed machine takes a clean new seek).
2. Landing deadline: tick(elapsedSeconds:) in rearmedLanding and
   awaitingAudioLanding; at the grounded 10 s window -> typed
   failSeek("landingTimeout") plus reportAudioState(unmuted: true) (the
   landing path never mutes; muting exists only as closeAudioTypedMute).
   Test: landingTimeoutVector (RUN5 shape, no firstPresentedFrame, typed
   failure at the window, plus the awaitingAudioLanding twin).
3. The machine owns the post-commit ordering: beginSeek stores
   targetSeconds; ringResetDone emits
   [seekAudioProvider(target), resumeProducer(anchored: anchorPresented)]
   itself (anchored=false in rearmedLanding, true in awaitingAudioLanding).
   postCommitAudioChain() kept as a PURE READ of the same data. Tests:
   run5/parked vectors now drive ringResetDone and assert the exact ordered
   pair; the pure read is asserted equal.
4. cancelRequested honoured in gating/rearmedLanding/awaitingAudioLanding
   (seeking already had it). Test: cancelInFlightPhases.

Scope: EXECUTED on Swift 6.0.3 Linux -O, 64/64 PASS (test.log): the four r2
requirements, the RUN4/RUN5/parked/refusal/teardown/terminal vectors from
r1 unchanged in outcome, and the 189k clock-never-before-landed BFS
invariant widened with the new events (tick, ringResetDone, re-seek).
NOT_RUN: anything on the owner's Darwin build (unchanged from r1).

Judgment calls:
- reportAudioState(unmuted:) is a new effect because the TASK requires the
  unmuted audio state to be REPORTED with the typed failure; the machine
  reports only what is true by construction (no mute effect ever emitted on
  the landing path).
- Generation tagging is opt-in per event (taggedGeneration defaults to nil
  = current) so existing untagged call sites keep working; the scrub test
  proves the tag path.
