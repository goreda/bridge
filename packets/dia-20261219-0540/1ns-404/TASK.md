# 1ns-404 - a sub-start read says whether it was the wrong session, a bad clock, or no cue

Cut by docs/feed/feed.py at 2026-12-19T05:40:15+0300. Lab 1ns. Base snapshot:gorav-4b651d8d-modules@4b651d8d.
Gap: Sources/GorAVSubtitles/SubtitleCueOutput.swift:96 - absence is indistinguishable from failure: guard session == self.session, clock.isFinite else { return nil }
Consumer: 0 call site(s) of the symbol in the product tree this round read (snapshot:gorav-4b651d8d-modules@4b651d8d)

## Acceptance

- subStartOutcome names three refusals: foreignSession, nonFiniteClock, noCueOnScreen
- a cue that starts at 0 answers .start(0), a real zero and not a placeholder
- a cue on screen answers its own start
- subStart keeps its old answer for its callers
- no other member of the output, the emit stream or the counters changes

## Build and run

    sh run.sh        # or: cd files && swift run run

Expected: the test prints ALL_CHECKS_PASS n=10

Run: NOT_RUN here: no Swift toolchain on this host; the seat's run is the number

## Files

- `files/Package.swift`
- `files/Sources/GorAVSubtitles/ASSParser.swift`
- `files/Sources/GorAVSubtitles/EmbeddedCuePacket.swift`
- `files/Sources/GorAVSubtitles/EmbeddedCueSession.swift`
- `files/Sources/GorAVSubtitles/SRTParser.swift`
- `files/Sources/GorAVSubtitles/SubtitleAutoLoad.swift`
- `files/Sources/GorAVSubtitles/SubtitleController.swift`
- `files/Sources/GorAVSubtitles/SubtitleCue.swift`
- `files/Sources/GorAVSubtitles/SubtitleCueDelivery.swift`
- `files/Sources/GorAVSubtitles/SubtitleCueOutput.swift`
- `files/Sources/GorAVSubtitles/SubtitlePacketSequencer.swift`
- `files/Sources/GorAVSubtitles/SubtitlePlan.swift`
- `files/Sources/GorAVSubtitles/SubtitleSchedule.swift`
- `files/Sources/GorAVSubtitles/SubtitleSidecarPlan.swift`
- `files/Sources/GorAVSubtitles/SubtitleSidecarSession.swift`
- `files/Sources/GorAVSubtitles/SubtitleTrack.swift`
- `files/Sources/GorAVSubtitles/SubtitleTypography.swift`
- `files/Sources/GorAVSubtitles/VTTParser.swift`
- `files/Sources/run/SUBSTART-tests.swift`

Return path `returns/1ns-404/`.
