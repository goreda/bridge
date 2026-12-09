# in2-139 return: SeekLandingStateMachine + SeekTagAdapter wired into the seek call site (M1b)

Bridge last read: 2026-12-09 21:48 UTC (tip 03aae2ac). Lab in2. Bridge only, public web only, no product file edited in place (patches only).

## Base tip (judgment call, flag)
The card names gorav main 81400b46. That commit is not on the bridge (only quoted in cards). Newest full public tree on the bridge:
snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (commit d323efd5, 432 swift files). All line numbers and patches are against d323efd5. Re-base needed if 81400b46 moved these files. snapshots/LATEST is stale (README says stopped 2026-11-07).

## Call site
- Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift:1021 `SeekOrchestration.coordinateSeekAudio(` inside `seek(toSeconds:)` (:1003). Gate closure `firstFrameAnchor` at :1037 to :1050 (10 s, 20 ms poll).
- Gate itself: Sources/GorAVSeekComposition/SeekComposition.swift, `coordinateSeekAudio` (:232 to :312), gate at :276 to :285 (`guard let a = await firstFrameAnchor()` at :279). Only production caller is the session (others are seek-composition-tests).
- The session is macOS-only (AppKit, Metal), so this is a "macOS-only call site" card: patch file for team 2 (goreda-gorav), Mac build NOT_RUN.

## What the patch does
1. New in GorAVPlaybackCore (Linux-buildable): ExactElapsed.swift, SeekLandingStateMachine.swift (both from returns/in2-37, bytes unchanged), SeekTagAdapter.swift (in2-37 bytes, only change: `public` added to the types and members so the shell can use them; logic unchanged), SeekGateDriver.swift (new: runs one seek's gate loop through adapter + machine with injected sampler/clock/sleep; returns presented / rearmNilAnchor / failed(reason) / cancelled).
2. SeekComposition.diff: `coordinateSeekAudio` gets optional `firstFrameGate: (() async -> (SeekGateResult, MediaWallAnchor?))? = nil`. Default nil keeps every existing caller and seek-composition-tests unchanged. When set: .presented hands the anchor on; .rearmNilAnchor takes the nil-anchor path (same shape as parkedVideo); .failed/.cancelled close audio and return .firstFrameTimeoutMuted (what a nil anchor did).
3. GorAVEmbeddedSession.diff: reads cumulative pump counters before the seek, passes `firstFrameGate` at the call site. Old `firstFrameAnchor` closure is left in place (parameter is required), unused when the gate is set. Gate window stays 10.0 s and the machine compare stays `>=` (open); gate poll `>=` kept. The "seekFrame0Timeout" onEvent is still sent on frame0Timeout only.
4. Package.diff: adds test target gate-driver-tests. Package edit is only for the Linux test.

## Judgment calls (flag for goreda)
- Counter mapping (pump has no live submitted / refusal / teardown / stale counter): shown = livePresentedCount; submitted = shown + liveSeekLandingFencedShows; nilSubmitIDs = liveSeekLandingFencedAdmitNil; refusalCount = liveSeekLandingFencedSinkFalse; stalePulls = 0 (no live counter); tornDown = session `tornDown`. Per 1ns-13 note, FencedShows = AdmitNil + SinkFalse, so submitted counts fenced shows once. The RUN5 rearm needs submitted > 0, refusal == 0, nil ids == 0: with this mapping it fires only when a frame was fenced for neither reason, i.e. almost never from a pump counter alone. Real RUN5 coverage needs a true pump "submitted" counter (not in d323). UNVERIFIED on a device.
- Baseline is read before videoSeek (which resets presentation); counters are cumulative for the pump life.
- If .presented but pump.currentPaceAnchor is nil, the anchor is passed as nil (nil-anchor path) instead of failing. Choice, not tested.
- The anchor is fetched once after .presented (no second 10 s poll).
- Session closure uses `self.tornDown` and the local `pump` inside a main-actor class; actor isolation of the injected closures was not compiled. May need a small fix on the Mac.

## EXECUTED (Linux, Swift 6.0.3, d323efd5 copy with the patches' new files)
- `swift build --target GorAVPlaybackCore` with the four new files: builds (only pre-existing warnings in CoreSeekDriver.swift).
- `swift build --product gate-driver-tests` and `swift run gate-driver-tests`: 8 checks, ALL PASS (GATE-DRIVER-TEST-LOG.txt). Covers: frame shown -> presented; RUN4 shape (alive, nothing presentable) -> frame0Timeout at the poll where elapsed == 10.0 s (501 polls of 20 ms, `>=`); RUN5 shape (teardown, submitted, none refused) -> rearmNilAnchor; teardown with nothing submitted or with a refusal -> frame0UnavailableAtTeardown; cancel; shown beats teardown. Sampler and clock are scripted doubles (virtual clock), not the real pump.
- Patches dry-run applied with `patch` to a fresh copy of the d323efd5 files: clean.

## NOT_RUN
- `swift build --target GorAVSeekComposition`: FAILS on this Linux box before my edit too: `Sources/CFFmpeg/shim.h:16:10: error: 'libavformat/avformat.h' file not found`. Prerequisite: FFmpeg headers (libavformat) or a Mac.
- GorAVEmbeddedShell build and the session patch: macOS-only (AppKit, Metal, Package.swift macOS condition). Prerequisite: Mac with Xcode + FFmpeg.
- seek-composition-tests with the patch (to prove default nil changes nothing): NOT_RUN, same prerequisites.
- The in2-37 machine's own 164-check driver against the now-public adapter: NOT_RUN here (only the gate-driver tests were run).
- Any on-device seek (RUN4/RUN5 replay on real playback): NOT_RUN.

## Not done / out of scope
- No pump source for submitted/refusal/teardown was added (would edit PlaybackCore.swift; reported, not applied).
- Row 15 (audio-track switch) and row 21 (parked resume) of 1ns-13 are not wired.
