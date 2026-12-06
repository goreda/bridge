# returns/in2-1 — gorav M1b seek and audio-landing state machine (lane in2-1, L2)

Module: `SeekLandingStateMachine.swift` — one pure Swift value-typed state
machine (frame0 gate, audio first-frame landing, mute/unmute, timeout
policy). Foundation only; no AppKit; no new imports. Tests ride inside the
module (`SeekLandingTests.run()`). `main.swift` is the Linux harness entry
point only (not part of the module).

## Defect fixed
RUN5 (archive/STATUS.md:45): the frame0 gate returned nil with
`tornDown=true cancelled=false` (x3) while frames were in the pipeline
(uploads=2, submits=2, nilUploadIDs=0, refusals=[:]); the leg classified the
TEARDOWN nil (EOF/pump finish, STATUS:144) as a timeout and muted audio
(`audioSeek:firstFrameTimeoutMuted`). The machine now classifies gate polls
into presented / timeout (gate alive, window elapsed) / tornDown-with-frames
/ tornDown-empty / cancelled, and a teardown-nil WITH presentable frames
takes the pre-existing supported nil-anchor shape (SeekComposition
parkedVideo docs: resume with nil anchor; landing re-arms at the first
accepted present) instead of muting.

## Done criteria
- RUN4 replay (STATUS:36, verbatim counters): genuine alive-gate window
  elapsed with nothing presentable -> typed frame0Timeout failure, no
  landed frame, no clock start. PASS.
- RUN5 replay (STATUS:45, verbatim counters): ends in a LANDED FRAME
  (rearmed landing -> first accepted present -> first audio landing ->
  landed, unmute + clock start). PASS.
- 189k ordering invariant (clock only after a landed frame): checked over
  22620 reachable transitions via depth-4 BFS from a fresh machine. PASS.
- Parked seek, pre-mutation video refusal, all three post-commit typed
  mutes, empty-teardown guard, terminal absorption. PASS.
- Full log: test.log (40/40 PASS, exit 0), Swift 6.0.3 Linux x86_64, -O.

## Integration note
Caller wiring: on videoCommitted the machine emits the gate effect
(unparked) or resetRingForSeek (parked); after the ring reset the caller
runs `postCommitAudioChain(targetSeconds:)` which yields the ordered
seekAudioProvider + resumeProducer(anchored:) pair for the current phase
(anchored after a presented frame0; nil-anchor after a rearm). The shell
keeps performing the real stop/join/commit/reset/seek/resume; only the
ordering and classification move into this module.
