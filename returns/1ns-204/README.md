# 1ns-204 return (rebased) - SubtitleTrack: slang default track language preference

Card: packets/dia-20261210-1150/1ns-204/TASK.md at bridge bea4c9c7. Base: the packet's own export of Sources/GorAVSubtitles/SubtitleTrack.swift at gorav b2521a2 (base-SubtitleTrack.swift here).
REBASE NOTE: the round-112 return was built against public gorav d323efd5. The b2521a2 export adds .vtt loading (load(path:) and the format comment); the card's change is IDENTICAL to the round-112 return, re-anchored onto the packet base (patch applied cleanly). Call sites per CALL-SITES.md: selectPrimary(_:) at SubtitleController.swift:39 and SubtitleTrack.load(path:) at SubtitleSidecarSession.swift:38 untouched.

## Change (Sources/GorAVSubtitles/SubtitleTrack.swift, whole changed file returned)

- slangDefault (English,english,en,eng,enm,ar,ara), LanguageHint, languageMatches (case-insensitive equality on code or name), preferredTrackIndex(hints:slang:): the first slang entry any track matches wins; a tie keeps the earlier track.

## Test target (SubtitleTrackTests.swift, whole file returned; named in CALL-SITES.md)

New block marked 1ns-204 inside main(): the slang list, order-over-track-order, case-insensitive code and name, equality-not-contains, tie, multi-entry, nil cases. Pure, no I/O.

## Host (main.swift, unchanged from the round-112 return)

Pure (no I/O), 11 checks. Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).

## Files

- SubtitleTrack.swift: the whole changed file (packet b2521a2 export + the change).
- base-SubtitleTrack.swift: the packet's export this change started from.
- SubtitleTrackTests.swift: the packet's test file plus the 1ns-204 block.
- main.swift: the host.

EXECUTED here: base identity (packet export), rebase patch application, anchor uniqueness.
NOT_RUN here: the host, the test target and any compile (no Swift toolchain).
