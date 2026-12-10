# 1ns-207 return (rebased) - SubtitleSchedule: sub-fix-timing closes the overlap between two cues

Card: packets/dia-20261210-1150/1ns-207/TASK.md at bridge bea4c9c7. Base: the packet's own export of Sources/GorAVSubtitles/SubtitleSchedule.swift at gorav b2521a2 (base-SubtitleSchedule.swift here).
REBASE NOTE: the round-112 return was built against public gorav d323efd5. The b2521a2 export rewrote the issue scan (OverlapIndex Fenwick, issueTotal, witnesses bounded at 64). fixTiming itself is IDENTICAL to the round-112 return; the init change was re-applied onto the new body: init(cues:) delegates to init(cues:fixTiming:), the fixed list feeds the NEW Fenwick scan, and droppedByTimingFix sits beside issueTotal. Call sites per CALL-SITES.md: SubtitleSchedule(cues:) at SubtitleController.swift:41 and :48 untouched (delegating init keeps today's behaviour).

## Change (Sources/GorAVSubtitles/SubtitleSchedule.swift, whole changed file returned)

- Pure fixTiming(_:) -> (kept, dropped): trim starts against the previous KEPT cue's end, drop and report would-be-empty cues with their ORIGINAL times, non-finite bounds untouched and never the trim reference; rebuilt cues keep index, lines and styleName.
- init(cues:fixTiming:) applies the fix when the key is yes (issues and issueTotal computed on the fixed list); init(cues:) delegates with the key off and is unchanged.
- droppedByTimingFix: the dropped cues in file order, empty when the key is off.

## Test target (SubtitleTrackTests.swift, whole file returned; named in CALL-SITES.md)

New block marked 1ns-207 inside main(): untouched on no overlap, trim preserves end/index, swallowed cue reported with original times, chain against the previous kept end, init yes/no behaviour, non-finite passthrough. Pure, no I/O.

## Host (main.swift, unchanged from the round-112 return)

Pure (no I/O), 11 checks; expectations re-derived independently in Python. Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).

## Files

- SubtitleSchedule.swift: the whole changed file (packet b2521a2 export + the change).
- base-SubtitleSchedule.swift: the packet's export this change started from.
- SubtitleTrackTests.swift: the packet's test file plus the 1ns-207 block.
- main.swift: the host.

EXECUTED here: base identity (packet export), rebase patch application plus manual re-application of the init change onto the new scan body, Python re-derivation.
NOT_RUN here: the host, the test target and any compile (no Swift toolchain).


## Revision 2 (ops host-run fix, 2026-12-10)

Ops ran the host on gorav main 8cd72d5a (log returns/1ns-207/HOST-RUN-20261210.log): 13 pass, 1 FAIL, "non-finite cue passes through untouched".
ROOT CAUSE: the check, not the module. It used Equatable contains on a cue whose startSeconds is NaN, and NaN != NaN, so the passthrough could never be observed that way. The module behaved correctly: the sibling check ("never becomes the trim reference", which compares the FOLLOWING cue) passed, proving the NaN cue was kept in place and dropped nothing. SubtitleSchedule.swift is UNCHANGED in this revision.
FIX (correct expectation, same requirement): the check now verifies the passthrough structurally (kept count, the cue's index, startSeconds.isNaN, endSeconds, lines, styleName, and empty dropped), in both the host and the SubtitleTrackTests.swift block.
Run status of the fix here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).
