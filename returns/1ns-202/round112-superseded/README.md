# 1ns-202 return - SubtitleAutoLoad: sub-auto=all loads every sidecar

Card: packets/dia-20261210-1150/1ns-202/TASK.md. LEDGER row CONF-global-sub-auto, "mpv.conf [global] sub-auto=all".
BASE FLAG: the card base is goreda/gorav main b2521a2, which is not publicly readable. The changed file is built on the public gorav tree snapshots/gorav-d323efd5 (byte-identical to snapshots/LATEST/gorav 07091c9c for this file, desk cmp). Line numbers and text are that tree's, NOT b2521a2; goreda finds each site by its text.

## Change (Sources/GorAVSubtitles/SubtitleAutoLoad.swift, whole changed file returned)

- New `SubAuto` enum (no, exact, fuzzy, all).
- New pure `orderedForSubAutoAll(_:languagePreference:)`: with the key at all, every sidecar beside the film is kept (not only the first match) and ordered by language preference, then by file name. A tag equal to an earlier preference entry (case-insensitive) sorts first; unmatched and untagged candidates sort after all matched ones; ties sort by path.
- New `discover(forVideoPath:subAuto:languagePreference:)`: with all, the full discovery list ordered as above; with any other value today's discover(forVideoPath:) unchanged.
- `discover(forVideoPath:)` itself is byte-untouched.

Judgment calls: (1) a tag matches a preference entry by case-insensitive equality (mpv slang semantics as the card states them); (2) untagged exact-basename matches rank after matched tags when a preference list is given (their language is unknown); (3) the preference list is a parameter (the slang row's list is 1ns-204's default in SubtitleTrack.swift; this module takes any list so the rows stay independent).

## Host (main.swift)

Pure (no I/O): pins orderedForSubAutoAll over synthetic candidate lists: all sidecars kept; preference order English/english/en before ar/ara; first matching slang entry wins; case-insensitive tags; same-rank ties by file name; unmatched after matched; untagged last; empty preference is pure file-name order; idempotence. 9 checks.
Build and run (Linux): build GorAVSubtitles with `swiftc -emit-module -emit-library -module-name GorAVSubtitles Sources/GorAVSubtitles/*.swift`, then compile main.swift against it with -I/-L (subtitle-tests convention, exact command in the card run line below).
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).

## Files

- SubtitleAutoLoad.swift: the whole changed file (base + the additions above).
- base-SubtitleAutoLoad.swift: the unmodified base (public tree d323efd5).
- main.swift: the host.

EXECUTED here: the base file was cmp-verified identical across the two public gorav trees; the change is a pure insertion before discover(forVideoPath:) (anchor checked, exactly one occurrence).
NOT_RUN here: the host and any compile (no Swift toolchain); b2521a2 was not read (not publicly readable).
