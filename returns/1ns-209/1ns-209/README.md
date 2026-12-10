# 1ns-209 return - SubtitleController: the selected track id as a read path

Card: packets/dia-20261210-1245/1ns-209/TASK.md. LEDGER row PROP-sub, "mpv property sub". Base: the packet's own export at goreda/gorav main, read 2026-12-10 12:49 +03 (base-SubtitleController.swift here; SubtitleController.swift is byte-identical to public gorav d323efd5, cmp EXECUTED).

## Change (Sources/GorAVSubtitles/SubtitleController.swift, whole changed file returned)

- New `selectedTrackID(slot:) -> Int`: non-negative when the slot holds a track, -1 when it holds nothing. Derived from the slot's existing private content id (primaryContentID/secondaryContentID) masked to 63 bits: NO second stored copy. Stable while the same content stays selected; different content gives a different id unless the underlying 64-bit content ids themselves collide (the existing identity mechanism's own collision domain, stated in the doc comment).
- Delay, visibility, activeCue and activeCueIdentity are untouched.

## Scope note (reads against existing pinned semantics)

The Done line "reset() returns -1" is pinned as: reset unloads the SECONDARY (its id becomes -1); the PRIMARY survives reset (the target's own B13 case pins "reset keeps primary loaded"), so its id stays non-negative. Case S209-6 pins reset after a secondary-only selection returning -1 for both slots. Flagged so the desk can rule if it meant primary -1 too, which would contradict B13.

## Test target (Sources/subtitle-tests/SubtitleControllerTests.swift, whole file returned)

New block S209-1..S209-6 before the cleanup: fresh controller -1 on both slots; non-negative after selectPrimary; re-select keeps the id; different content changes it; reset behaviour as above. Every existing case unchanged.
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: Linux Swift 6.0.3, swift run subtitle-controller-tests (goreda or in2 runs it).

## Files

- SubtitleController.swift: the whole changed file (packet export + the addition above).
- base-SubtitleController.swift: the packet's export this change started from.
- SubtitleControllerTests.swift: the packet's test file plus the S209 block.

EXECUTED here: base identity (packet export, cmp against the public snapshot), anchor uniqueness.
NOT_RUN here: the test target and any compile (no Swift toolchain).

## On-default marking (2026-12-10 21:00 UTC)

Returned ON DEFAULT: owner block phonemsg-01M9GVY4YHM1W52ADYH41KP155 (architect
dia-20261211-0000) instructs proceeding on the default stated in the G1179
clarification: the read paths reflect the SURVIVING primary track/cue, with
-1/nil only for an empty slot (reset keeps the primary, as B13 pins). That is
the reading this return already implements; no code change. If the desk's
answer to G1179 lands differently, this card reopens.
