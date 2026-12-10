# 1ns-205 return (rebased) - SubtitleTrack: subs-with-matching-audio prefers the audio's language

Card: packets/dia-20261210-1150/1ns-205/TASK.md at bridge bea4c9c7. Base: CHAINS ON the rebased 1ns-204 changed file (base-SubtitleTrack.swift here = that file; apply the rebased 1ns-204 first, or take this whole file). The chain from the round-112 return is kept.
REBASE NOTE: same base change as 1ns-204 (.vtt loading at b2521a2); the card's change is IDENTICAL to the round-112 return, re-anchored. Call site per CALL-SITES.md: selectSecondary(_:) at SubtitleController.swift:46 untouched.

## Change (Sources/GorAVSubtitles/SubtitleTrack.swift, whole changed file returned)

- preferredTrackIndex(hints:audioLanguage:subsWithMatchingAudio:slang:) with the one-line precedence comment: with yes, the earliest track matching the audio language wins; only when none matches does the slang order decide. With no, a nil audio language, or no audio match, the result is 1ns-204's slang pick unchanged.

## Test target (SubtitleTrackTests.swift, whole file returned; named in CALL-SITES.md)

New block marked 1ns-205 inside main(): audio beats slang, case-insensitivity, fallback on no match and nil audio, key at no, ties. Pure, no I/O.

## Host (main.swift, unchanged from the round-112 return)

Pure (no I/O), 8 checks. Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).

## Files

- SubtitleTrack.swift: the whole changed file (rebased 1ns-204 file + the change).
- base-SubtitleTrack.swift: the rebased 1ns-204 changed file.
- SubtitleTrackTests.swift: the packet's test file plus the 1ns-205 block.
- main.swift: the host.

EXECUTED here: base identity (rebased 1ns-204 file), rebase patch application, anchor uniqueness.
NOT_RUN here: the host, the test target and any compile (no Swift toolchain).
