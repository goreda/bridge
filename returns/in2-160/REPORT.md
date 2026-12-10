# in2-160 return: SeekLandingStateMachine inputs at the pump's fence points
Bridge read 23:46 UTC, tip bc23b5e0. Tree: gorav d323efd5 + in2-149 series + in2-151 + in2-159 (diffs apply on that tree, dry-run EXECUTED). The RUN5 contract text is not on the bridge; only what the machine already defines is wired.

## What was already wired (finding)
SeekLandingStateMachine already has a production call site: SeekGateDriver.run (beginSeek, videoCommitted/videoFeed, gatePoll with the adapter's tagged counters), called from GorAVEmbeddedSession seek firstFrameGate. The machine's Frame0Poll inputs are shown, submitted, nilSubmitIDs, refusalCount, stalePulls. After in2-151 four of five came from live pump counters; stalePulls was the one still hard-coded 0.

## Wiring (this patch)
- PlaybackCore.swift, actor FramePump: `liveStalePullCount`, bumped at the four existing stale-fence sites that already do stats.seekStalePulls += 1 (barrier pull fence, stale-revision pull fence, stale-pause fence, stale-wait fence), restarts on every successful resetPresentation like the in2-151 counters. Defaults/behaviour unchanged (additive).
- GorAVEmbeddedSession.swift gateCounters: stalePulls = liveStalePullCount (was 0). Mac-only target.
- New Linux host stale-pull-tests (7 checks) + Package entry.

## EXECUTED (Linux, Swift 6.0.3)
- stale-pull-tests: TOTAL 7 fails 0 ALL PASS: zero on open; a source that seeks during its own pull is fenced (live == terminal seekStalePulls == 1, frame never shown); restarts on seek; clean run stays 0.
- gate-driver-tests ALL PASS (15, with in2-159's), GorAVPlaybackCore build rc=0. 1ns-180 host not re-run on this tree (counter edit is additive, beside those counters).
## NOT_RUN
- GorAVEmbeddedShell (macOS): session edit is a one-line property read; file + patch for team 2, Mac build NOT_RUN. FFmpeg targets.

## Inputs I could not source (one line each)
- tag at the drop/fence points: the seek tag lives in the session (SeekTagAdapter at SeekGateDriver.run), the pump only has a presentation revision, not the tag; not passed into the pump.
- preSeekLanding drops (liveSeekLandingDrops, PlaybackCore ~:1142): the machine defines no event or poll field for a pre-target drop; counter exists, nothing to feed.
- elapsed at the fence points: the elapsed clock is the session's gate loop (ContinuousClock), not the pump's.
- firstPresentedFrame, firstAudioLanding, ringResetDone/Refused, audioSeekReady/Refused, resumeRefused, tick: need the RUN5 landing contract (not on bridge); no site invented.
