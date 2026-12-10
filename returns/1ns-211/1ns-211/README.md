# 1ns-211 return - SubtitleController: the end time of the active cue

Card: packets/dia-20261210-1245/1ns-211/TASK.md. LEDGER row PROP-sub-end, "mpv property sub-end". Base: CHAINS ON the 1ns-210 changed file (base-SubtitleController.swift here = that file, itself identical to 1ns-209's changed file; apply 1ns-209 first, or take this whole file). SubtitleCue.swift is named in the card's Files and is UNCHANGED (its endSeconds is the field reported; the file is included for reference).

## Change (Sources/GorAVSubtitles/SubtitleController.swift, whole changed file returned)

- New `activeCueEnd(at:slot:) -> Double?`: nil exactly when activeCue(at:slot:) is nil; otherwise the cue's endSeconds shifted by the slot's delay, so the reported end moves by the same delay the cue is shown with (the card's delay sentence). The half-open active rule stays inside activeCue (called, not restated): a cue is not active at its own end instant.

## Test target (Sources/subtitle-tests/SubtitleControllerTests.swift, whole file returned; chains on 210's test file)

New block S211-1..S211-6: end reported mid-cue; nil at the end instant; nil with no cue; the secondary slot's own end; delay +0.5 moves the end 3.0 -> 3.5; nil after reset. Every existing case unchanged, including the 209/210 blocks.
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: Linux Swift 6.0.3, swift run subtitle-controller-tests (goreda or in2 runs it).

## Files

- SubtitleController.swift: the whole changed file (210's file + the addition above).
- base-SubtitleController.swift: the 1ns-210 changed file.
- SubtitleCue.swift: the packet's export, unchanged, for reference.
- SubtitleControllerTests.swift: 210's test file plus the S211 block.

EXECUTED here: chain identity (1ns-210's file), anchor uniqueness, delay arithmetic review.
NOT_RUN here: the test target and any compile (no Swift toolchain).

## On-default marking (2026-12-10 21:00 UTC)

Returned ON DEFAULT: owner block phonemsg-01M9GVY4YHM1W52ADYH41KP155 (architect
dia-20261211-0000) instructs proceeding on the default stated in the G1179
clarification: the read paths reflect the SURVIVING primary track/cue, with
-1/nil only for an empty slot (reset keeps the primary, as B13 pins). That is
the reading this return already implements; no code change. If the desk's
answer to G1179 lands differently, this card reopens.
