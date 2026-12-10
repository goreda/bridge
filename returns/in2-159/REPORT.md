# in2-159 return: SeekTagAdapter r2 at its seek-path call site
Bridge read 2026-12-09 23:46 UTC, tip bc23b5e0. Tree: gorav d323efd5 + in2-149 series + in2-151 (renamed counters, returns/in2-151 r2). Diffs apply on that tree (dry-run EXECUTED).

## Finding: the card's premise is partly out of date
SeekTagAdapter already has a production call site from in2-139/149: SeekGateDriver.run (SeekGateDriver.swift) mints the tag (beginSeek, tag at begin), and consumes it (late, poll, teardown with capturedTag). The driver is called from GorAVEmbeddedSession.seek(...) firstFrameGate (GorAVEmbeddedSession.swift, the SeekGateDriver.run call ~:1090 on this tree). Not yet consumed: the r2.1 entry videoFeed(_:capturedTag:); the driver hard-coded late(.videoCommitted).

## Wiring (this patch)
- SeekGateDriver.swift: new parameter `videoOutcome: SeekTagAdapter.VideoOutcome = .committedAndReset` (default = old behaviour); the video result now enters through adapter.videoFeed. noChange -> .videoRefused -> machine goes idle, driver returns .failed("videoRefused") without polling the pump; other -> no machine event (dropped with outcomeHasNoMachineEvent).
- GorAVEmbeddedSession.swift (seek, firstFrameGate): passes the same ShellSeekWiringOutcome the seek just produced, mapped committedAndReset/noChange/other. In today's flow the gate only runs after a commit, so this is a consistency wiring, no behaviour change in the shipping path.
- gate-driver-tests: 4 new checks (below).

## EXECUTED (Linux, Swift 6.0.3)
- gate-driver-tests: ALL PASS (11 existing unchanged + 4 new): committedAndReset == default; noChange -> failed("videoRefused"), 0 polls; counters zeroed by the seek (in2-151 resets on resetPresentation, below the baseline read before the seek) -> that poll is dropped, baseline restarts, frame still presents; reset then RUN5 teardown -> rearmNilAnchor. The reset case is the real interplay between in2-151 and this call site.
- swift build --target GorAVPlaybackCore rc=0.
## NOT_RUN
- GorAVEmbeddedShell (the session edit, a macOS-only target): file:line + patch for team 2, Mac build NOT_RUN. The edit is a closure mapping three enum cases, unverified by compiler.
- GorAVSeekComposition / FFmpegAdapter (FFmpeg headers).
## Judgment calls / open
- .other leaves the machine in .seeking with no event; the poll then depends on the machine accepting a poll there (not tested; unreachable today).
- "videoRefused" reason string is mine (SeekGateResult has no refused case); adding a case would touch SeekComposition's switch.
- SeekLandingStateMachine call site is in2-160, not touched here.
