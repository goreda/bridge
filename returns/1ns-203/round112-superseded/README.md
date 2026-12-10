# 1ns-203 return - SubtitleAutoLoad: sub-file-paths searches the six named folders

Card: packets/dia-20261210-1150/1ns-203/TASK.md. LEDGER row CONF-global-sub-file-paths, "mpv.conf [global] sub-file-paths=sub;Sub;subs;Subs;subtitles;Subtitles".
BASE FLAG: the card base is goreda/gorav main b2521a2, not publicly readable. The changed file is built on the public gorav tree d323efd5 (identical to LATEST 07091c9c for this file, desk cmp) and CHAINS ON 1ns-202's changed file (apply 1ns-202 first, or take this whole file, which contains both). Find each site by its text.

## Change (Sources/GorAVSubtitles/SubtitleAutoLoad.swift, whole changed file returned)

- New `subFilePathsDefault`: the row's six folders in order: sub, Sub, subs, Subs, subtitles, Subtitles.
- New pure `resolveSearchOrder(filmDir:baseName:listings:)`: the film's folder first (folder ""), then each named folder in the given order; the FIRST folder holding a file name wins, the same name in a later folder is shadowed; within one folder today's order (exact-basename matches by path, then tagged matches by path). Candidate paths are only ever filmDir[/folder]/entry: nothing outside the film's folder is constructed.
- New `discover(forVideoPath:searchPaths:)`: the I/O wrapper. Named folders are single path components (empty, ".", ".." and separator-containing names are skipped), so the search never leaves the film's folder; unreadable or missing folders contribute nothing; with an empty searchPaths the result equals today's discover.
- Refactor with no behaviour change: the entry matcher and the symlink probe moved verbatim into `matchSidecar` and `isLoadableFile`, shared by both discovery paths. discover(forVideoPath:) keeps its exact result.

Case-sensitivity, as the code names it: the extension match is case-insensitive; the basename match is case-sensitive (today's rule); folder names are passed to FileManager as given, so whether "Sub" and "subs" are one folder is the file system's property. Shadowing is by the exact file-name string.

## Host (main.swift)

Pure (no I/O), 8 checks: the default folder order constant; first hit per name wins across folders (film folder shadows sub, sub shadows subs); within a folder exact then tagged by path; non-matching entries skipped; every path under the film's folder; case rules (basename case-sensitive, extension not, case-differing names not shadowed); relative paths when the film is in the working directory; empty listings; ssa->ass normalization in subfolders.
Every pinned order was cross-checked with an independent re-derivation of the algorithm (EXECUTED); one wrong expectation (the case rules) was caught that way and corrected before return.
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it; build GorAVSubtitles per the subtitle-tests convention, then main.swift with -I/-L).

## Files

- SubtitleAutoLoad.swift: the whole changed file (1ns-202's file + the additions above).
- base-SubtitleAutoLoad.swift: the file this change started from (= 1ns-202's changed file).
- main.swift: the host.

EXECUTED here: base identity cmp across the two public trees; anchor uniqueness for every edit; independent re-derivation of the host's pinned orders.
NOT_RUN here: the host and any compile (no Swift toolchain); b2521a2 was not read.
