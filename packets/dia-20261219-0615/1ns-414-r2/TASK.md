# 1ns-414-r2 - an ASS colour field that cannot be decoded names why, instead of answering nil for an absent field and for a malformed one alike

Cut by docs/feed/feed.py at 2026-12-19T06:15:07+0300. Lab 1ns. Base vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd.
Gap: Sources/GorAVSubtitles/ASSParser.swift:359 - absence is indistinguishable from failure: guard t.lowercased().hasPrefix("&h") else { return nil } [in t]
Platform: none beyond Foundation
Consumer: 137 call site(s) of the symbol in the product tree this round read (vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd)

## Acceptance

- the conversion is unchanged: &HBBGGRR and &HAABBGGRR decode to the same AARRGGBB as before, alpha 0 for six digits, BGR swapped to RGB
- the prefix stays case-insensitive and the field stays trimmed
- an empty or whitespace-only field is .empty, a field with no &H is .missingPrefix, a length other than 6 or 8 is .wrongLength with the count, a non-hex digit is .nonHex with the field
- a style whose OutlineColour is present and malformed carries borderColourRefusal and keeps borderColour nil, so the configured default applying is no longer indistinguishable from garbage in the field
- a style whose OutlineColour is empty carries no refusal: absent is not a refusal
- a good OutlineColour still decodes and carries no refusal
- the shipped parse is untouched around it: a malformed PrimaryColour still skips the style with reason "bad colour", and a good one still decodes

## Build and run

    sh run.sh        # or: cd files && swift run run

Expected: the test prints ALL_CHECKS_PASS n=21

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
- `files/Sources/run/ASSCOLOURREFUSAL-tests.swift`

Return path `returns/1ns-414-r2/`.
