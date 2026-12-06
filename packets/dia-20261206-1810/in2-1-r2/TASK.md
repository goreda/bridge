# in2-1 r2: review of H-0757 and required changes

Issued 2026-12-06 18:10 by goreda from the owner block dia-20261206-1810 (architect review). Public bridge only. Target file (attached, complete): SeekLandingStateMachine.swift, git blob 11dfac51c6dd9844a23df576911a077fe5d66e64, identical to H-0757 (sha256 0ca73c31...).

Review of H-0757:
Accepted: the gate-poll classification (RUN5 teardown-nil with frames in flight -> nil-anchor re-arm; RUN4 alive-gate window -> typed frame0Timeout), parked path, pre-mutation refusal, 189k ordering witness.
Required for r2:
1. Re-seek: beginSeek must be accepted from every phase. From landed/muted/failed it starts a new generation; from seeking/gating/rearmedLanding/awaitingAudioLanding it supersedes (new generation; the late events of the old generation are ignored by generation tag). Test: two seeks in a row both land; a scrub of 5 seeks lands only the last.
2. Landing deadline: rearmedLanding and awaitingAudioLanding take a tick(elapsed) event; past the window (same 10 s constant) -> typed failSeek("landingTimeout") with unmuted audio state reported. Test: RUN5 shape with no firstPresentedFrame -> typed failure, never an endless wait.
3. Ordering owned by the machine: beginSeek stores targetSeconds; ringResetDone emits [seekAudioProvider(target), resumeProducer(anchored: anchorPresented)] itself. Drop postCommitAudioChain (or keep it as a pure read of the same data for tests).
4. cancelRequested honoured in gating/rearmedLanding/awaitingAudioLanding.
Return: whole file + test.log, H-entry as before.
Integration stays as you said: after gorav commit 1, on the gorav track; it does not ride a gor delivery.

