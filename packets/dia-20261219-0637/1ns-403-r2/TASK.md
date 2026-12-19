# 1ns-403-r2 - a dropped sidecar candidate says whether its path or its format was empty (re-cut: non-failable admission)

Cut by docs/feed/feed.py at 2026-12-19T06:37:16+0300. Lab 1ns. Base vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd.
Gap: Sources/GorAVSubtitles/SubtitleSidecarPlan.swift: - SubtitleSidecarCandidate.init? answers nil for two different reasons: an empty path and an empty format
Platform: none beyond Foundation
Consumer: 104 call site(s) of the symbol in the product tree this round read (vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd)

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
