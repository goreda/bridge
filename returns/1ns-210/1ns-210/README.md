# 1ns-210 return - SubtitleController: the secondary id, and selecting secondary leaves primary untouched

Card: packets/dia-20261210-1245/1ns-210/TASK.md. LEDGER row PROP-secondary-sid, "mpv property secondary-sid". Base: CHAINS ON the 1ns-209 changed file (base-SubtitleController.swift here = that file; apply 1ns-209 first, or take this whole file).

## Change (Sources/GorAVSubtitles/SubtitleController.swift, whole file returned)

Stated plainly: NO product change. 1ns-209's selectedTrackID(slot:) already takes the slot, so the secondary read path exists the moment 209 lands (the doc comment names both rows). This card's content is the invariant, pinned in tests: selectSecondary does not change the primary's id, delay, visibility or active cue, and the two slots may hold the same content with independent behaviour. SubtitleController.swift here is byte-identical to the 1ns-209 changed file.

## Test target (Sources/subtitle-tests/SubtitleControllerTests.swift, whole file returned; chains on 209's test file)

New block S210-1..S210-7: secondary -1 before selection; non-negative after selectSecondary; primary id, delay and active cue identical before and after (the delayed cue absence at 2.0 and presence at 3.5 both survive); primary visibility untouched; same content in both slots reports the same id; a secondary delay does not move the primary; reset returns the secondary to -1. Every existing case unchanged, including 209's block.
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: Linux Swift 6.0.3, swift run subtitle-controller-tests (goreda or in2 runs it).

## Files

- SubtitleController.swift: the whole file (identical to the 1ns-209 changed file).
- base-SubtitleController.swift: the 1ns-209 changed file.
- SubtitleControllerTests.swift: 209's test file plus the S210 block.

EXECUTED here: chain identity (1ns-209's file), anchor uniqueness.
NOT_RUN here: the test target and any compile (no Swift toolchain).

## On-default marking (2026-12-10 21:00 UTC)

Returned ON DEFAULT: owner block phonemsg-01M9GVY4YHM1W52ADYH41KP155 (architect
dia-20261211-0000) instructs proceeding on the default stated in the G1179
clarification: the read paths reflect the SURVIVING primary track/cue, with
-1/nil only for an empty slot (reset keeps the primary, as B13 pins). That is
the reading this return already implements; no code change. If the desk's
answer to G1179 lands differently, this card reopens.
