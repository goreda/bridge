# 1ns-203 return (rebased) - SubtitleAutoLoad: sub-file-paths search order

Card: packets/dia-20261210-1150/1ns-203/TASK.md at bridge bea4c9c7. Base: CHAINS ON the rebased 1ns-202 changed file (base-SubtitleAutoLoad.swift here = that file; apply the rebased 1ns-202 first, or take this whole file). The chain from the round-112 return is kept.
REBASE NOTE: same base change as 1ns-202 ("vtt" in extensions at b2521a2); the card's change is IDENTICAL to the round-112 return, re-anchored. Call sites per CALL-SITES.md: discover(forVideoPath:) at SubtitleSidecarSession.swift:57 and SidecarFixtureRows.swift:61 untouched.

## Change (Sources/GorAVSubtitles/SubtitleAutoLoad.swift, whole changed file returned)

- subFilePathsDefault; matchSidecar/isLoadableFile/joinedPath extracted verbatim; resolveSearchOrder; discover(forVideoPath:searchPaths:). Basename match is case-sensitive, the extension match is not.

## Host (main.swift, unchanged from the round-112 return)

Pure (no I/O), 8 checks; expectations re-derived independently in Python (the case rules above were caught that way). Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).

## Files

- SubtitleAutoLoad.swift: the whole changed file (rebased 1ns-202 file + the change).
- base-SubtitleAutoLoad.swift: the rebased 1ns-202 changed file.
- main.swift: the host.

EXECUTED here: base identity (rebased 1ns-202 file), rebase patch application, anchor uniqueness, Python re-derivation.
NOT_RUN here: the host and any compile (no Swift toolchain).


## Revision 2 (ops host-run fix, 2026-12-10)

Ops ran the host on gorav main 8cd72d5a (log returns/1ns-203/HOST-RUN-20261210.log): build error "extra argument in call" at SubtitleAutoLoad.swift:152:77 and :157:92.
ROOT CAUSE: mine. The two new listings sites in discover(forVideoPath:searchPaths:) called the one-parameter helper joinedPath(_ parts: [String]) with TWO arguments (joinedPath([dir], $0) and joinedPath([dir, name], $0)). Every other call site passed a single array, which is why nothing else flagged. A local toolchain would have caught it; none here.
FIX (general, not a test tweak): the two sites now pass one array, joinedPath([dir, $0]) and joinedPath([dir, name, $0]); the helper and everything else are unchanged. An empty film dir still yields the bare entry name, matching today's discover(forVideoPath:).
Run status of the fix here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).
