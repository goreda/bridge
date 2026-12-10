# 1ns-202 return (rebased) - SubtitleAutoLoad: sub-auto=all policy

Card: packets/dia-20261210-1150/1ns-202/TASK.md at bridge bea4c9c7. Base: the packet's own export of Sources/GorAVSubtitles/SubtitleAutoLoad.swift at gorav b2521a2 (base-SubtitleAutoLoad.swift here).
REBASE NOTE: the round-112 return was built against public gorav d323efd5. The b2521a2 export differs only by "vtt" joining SubtitleAutoLoad.extensions; the change itself is IDENTICAL to the round-112 return, re-anchored onto the packet base (patch applied cleanly). Call sites per CALL-SITES.md: discover(forVideoPath:) callers at SubtitleSidecarSession.swift:57 and SidecarFixtureRows.swift:61, Candidate built at SubtitleSidecarSession.swift:62 and exposed at GorAVEmbeddedSession.swift:638 are untouched (signatures unchanged).

## Change (Sources/GorAVSubtitles/SubtitleAutoLoad.swift, whole changed file returned)

- New SubAuto enum, orderedForSubAutoAll, preferenceRank, and discover(forVideoPath:subAuto:languagePreference:): with sub-auto=all every loadable sidecar is a candidate ordered by the language preference; the existing discover(forVideoPath:) is untouched.

## Host (main.swift, unchanged from the round-112 return)

Pure (no I/O), 9 checks. Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it; build GorAVSubtitles per the subtitle-tests convention, then main.swift with -I/-L).

## Files

- SubtitleAutoLoad.swift: the whole changed file (packet b2521a2 export + the change).
- base-SubtitleAutoLoad.swift: the packet's export this change started from.
- main.swift: the host.

EXECUTED here: base identity (packet export), rebase patch application, anchor uniqueness.
NOT_RUN here: the host and any compile (no Swift toolchain).
