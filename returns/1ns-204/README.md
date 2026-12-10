# 1ns-204 return - SubtitleTrack: slang orders the automatic pick

Card: packets/dia-20261210-1150/1ns-204/TASK.md. LEDGER row CONF-global-slang, "mpv.conf [global] slang=English,english,en,eng,enm,ar,ara".
BASE FLAG: the card base is goreda/gorav main b2521a2, not publicly readable. The changed file is built on the public gorav tree d323efd5 (identical to LATEST 07091c9c for this file, desk cmp). Find each site by its text.

## Change (Sources/GorAVSubtitles/SubtitleTrack.swift, whole changed file returned)

- `slangDefault`: the row's list verbatim, in order.
- `LanguageHint`: a track's language claim (ISO code, display name, either may be nil).
- `languageMatches(_:_:)`: a slang entry matches a hint by case-insensitive equality on the code OR on the name.
- `preferredTrackIndex(hints:slang:)`: the FIRST slang entry that any track matches wins; among the tracks matching that entry the EARLIEST index wins (a tie keeps the earlier track); nil when nothing matches.

Judgment calls: (1) name matching is equality, not containment (a name like "English track" does not match "english"); (2) the pick operates on hints, not on Track values, because Track carries no language field today: the caller derives hints from the candidate tag or the container metadata; (3) slang is a parameter with slangDefault as the default so the caller can pass the configured row.

## Host (main.swift)

Pure (no I/O), 11 checks: default list order; slang order beats track order; case-insensitive code and name matching; equality not containment; tie keeps the earlier track; one track matching several entries resolves to the earliest entry; nil cases (no match, empty list, empty hint).
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it; build GorAVSubtitles per the subtitle-tests convention, then main.swift with -I/-L).

## Files

- SubtitleTrack.swift: the whole changed file.
- base-SubtitleTrack.swift: the unmodified base (public tree d323efd5).
- main.swift: the host.

EXECUTED here: base identity cmp across the two public trees; anchor uniqueness for the edit.
NOT_RUN here: the host and any compile (no Swift toolchain); b2521a2 was not read.
