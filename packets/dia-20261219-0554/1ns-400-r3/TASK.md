# 1ns-400-r3 - a refused cue sample names why instead of answering nil for four different reasons (re-cut: the live byte is the r1 base)

Cut by docs/feed/feed.py at 2026-12-19T05:54:47+0300. Lab 1ns. Base snapshot:gorav-4b651d8d-modules@4b651d8d.
Gap: Sources/GorAVSubtitles/SubtitleCueDelivery.swift:30 - re-cut at the live byte: base 8f8d3906 is main's own file, post 402736ee, expect 11
Platform: none beyond Foundation
Consumer: 13 call site(s) of the symbol in the product tree this round read (snapshot:gorav-4b651d8d-modules@4b651d8d)

## Acceptance

- sample answers nil for four different refusals (closed, foreign session, stale generation, non-finite film time) and lastRefusal names which one
- a valid call with no cue due returns nil and leaves lastRefusal nil: nothing to show is not a refusal
- the refusal carries both values where two are involved (session, generation)
- close stays terminal and a sample after it is named .closed
- the returned batch, its sequence, the generation fence and the cue output are unchanged

## Build and run

    sh run.sh        # or: cd files && swift run run

Expected: the test prints ALL_CHECKS_PASS n=11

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
- `files/Sources/run/SAMPLEREFUSAL-tests.swift`

Return path `returns/1ns-400-r3/`.
