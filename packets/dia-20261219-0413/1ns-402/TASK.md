# 1ns-402 - a slot with no cue says whether it is hidden, empty or between cues

Cut by docs/feed/feed.py at 2026-12-19T04:13:34+0300. Lab 1ns. Base snapshot:gorav-4b651d8d-modules@4b651d8d.
Gap: Sources/GorAVSubtitles/SubtitleController.swift:138 - absence is indistinguishable from failure: guard secondaryVisible, let s = secondarySchedule else { return nil } [in s]
Consumer: 47 call site(s) of the symbol in the product tree this round read (snapshot:gorav-4b651d8d-modules@4b651d8d)

## Acceptance

- activeCueOutcome names three refusals: hidden, noTrack, noCueAtThisTime, and returns the cue when one covers the shifted time
- a hidden slot answers hidden even when a track is loaded
- the per-slot delay moves the window the outcome is computed at
- activeCue keeps its old answer for its callers, and activeCueIdentity still returns an identity
- selectPrimary, selectSecondary, setDelay, setVisible, reset and the schedule lookup are unchanged

## Build and run

    sh run.sh        # or: cd files && swift run run

Expected: the test prints ALL_CHECKS_PASS n=12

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
- `files/Sources/run/ACTIVECUE-tests.swift`

Return path `returns/1ns-402/`.
