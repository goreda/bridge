# 1ns-401-r2 - a packet that produces no cue says why instead of returning an empty array (re-cut: the refusal conforms to Error)

Cut by docs/feed/feed.py at 2026-12-19T06:37:16+0300. Lab 1ns. Base vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd.
Gap: Sources/GorAVSubtitles/EmbeddedCuePacket.swift: - EmbeddedCueDecoder.cues answers [] for five different reasons: non-finite timing, non-positive duration, empty payload, bytes that are not UTF-8, and a parser refusal
Platform: none beyond Foundation
Consumer: 22 call site(s) of the symbol in the product tree this round read (vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd)

## Acceptance

- cuesChecked names five refusals: non-finite timing, non-positive duration, empty payload, not UTF-8, parser refused
- cues keeps its old answer for callers that do not want the reason (empty array on every refusal)
- a good packet still decodes one cue at pts .. pts+duration
- EmbeddedCueSession counts the refusal in counters.cuesRefused and names it in lastRefusal
- a good packet clears lastRefusal and routes its events as before

## Build and run

    sh run.sh        # or: cd files && swift run run

Expected: the test prints ALL_CHECKS_PASS n=17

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
- `files/Sources/run/CUEREFUSAL-tests.swift`

Return path `returns/1ns-401-r2/`.
