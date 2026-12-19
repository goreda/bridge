# 1ns-403-r2 - a dropped sidecar candidate says whether its path or its format was empty (re-cut: non-failable admission)

Cut by docs/feed/feed.py at 2026-12-19T05:39:28+0300. Lab 1ns. Base snapshot:gorav-4b651d8d-modules@4b651d8d.
Gap: Sources/GorAVSubtitles/SubtitleSidecarPlan.swift:35 - stale: line 35 of Sources/GorAVSubtitles/SubtitleSidecarPlan.swift changed since mining
Consumer: 104 call site(s) of the symbol in the product tree this round read (snapshot:gorav-4b651d8d-modules@4b651d8d)

## Acceptance

- make names two refusals: emptyPath and emptyFormat
- the failable initialiser keeps its old answer (nil on either refusal, a candidate otherwise)
- a valid candidate carries its path, tag and format unchanged
- an empty path wins over an empty format when both are empty, and the reason says so
- no other member of the plan, the selector or the ledger changes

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
- `files/Sources/run/CANDIDATE-tests.swift`

Return path `returns/1ns-403-r2/`.
