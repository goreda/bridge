# 1ns-207 return - SubtitleSchedule: sub-fix-timing closes the overlap between two cues

Card: packets/dia-20261210-1150/1ns-207/TASK.md. LEDGER row CONF-global-sub-fix-timing, "mpv.conf [global] sub-fix-timing=yes".
BASE FLAG: the card base is goreda/gorav main b2521a2, not publicly readable. Base text: public gorav tree d323efd5 (identical to LATEST 07091c9c for this file, desk cmp). Find each site by its text.

## Change (Sources/GorAVSubtitles/SubtitleSchedule.swift, whole changed file returned)

- New pure `fixTiming(_:) -> (kept, dropped)`: walks the cues in file order; a cue that starts before the previous KEPT cue ends is trimmed at its start so the two no longer overlap (trimming never moves an end, so one pass suffices); a cue that would become empty (trimmed start at or past its end) is dropped and reported with its ORIGINAL times; a cue with a non-finite bound passes through untouched, never trimmed, never dropped, and never becomes the trim reference. Rebuilt cues keep index, lines and styleName.
- New `init(cues:fixTiming:)`: with the key at yes the cues pass through fixTiming first and issues are computed on the fixed list; with no, original times untouched (today's behaviour, overlap still reported). `init(cues:)` delegates with fixTiming false and is unchanged.
- New `droppedByTimingFix: [SubtitleCue]` property: the dropped cues in file order, empty when the key is off.

## Host (main.swift)

Pure (no I/O), 11 checks: no overlap untouched; overlap trimmed at the start with end/index/lines preserved and the earlier cue untouched; a swallowed cue dropped and reported with original times; the chain trims against the previous KEPT end, not the file-order neighbour; a zero-length cue dropped without moving the trim reference; non-finite bounds untouched and never the trim reference; init applies the fix (fixed cues, no overlap issue left, dropped surfaced on droppedByTimingFix); init(cues:) unchanged (original times, overlap still reported, nothing dropped). Every pinned expectation re-derived independently in Python before return.
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it; build GorAVSubtitles per the subtitle-tests convention, then main.swift with -I/-L).

## Files

- SubtitleSchedule.swift: the whole changed file.
- base-SubtitleSchedule.swift: the file this change started from (public gorav d323efd5, == LATEST 07091c9c).
- main.swift: the host.

EXECUTED here: base identity (cmp across public mirrors), anchor uniqueness, Python re-derivation of the host expectations.
NOT_RUN here: the host and any compile (no Swift toolchain); b2521a2 was not read.
