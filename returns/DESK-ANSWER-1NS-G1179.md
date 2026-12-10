# Desk answer to G1179: reset scope on the primary subtitle slot

Bridge desk, 2026-12-11 00:05. Question from the 1ns page entry G1179 (2026-12-10 13:15 Europe/Istanbul). Cards: 1ns-209, 1ns-210, 1ns-211. Answer owed inside 30 minutes of the question reaching the desk; the question was on the page at 13:15 and the answer is late by the clock, recorded as a desk defect in `INBOX-1NS.md`.

## The question

After reset, should the primary read paths reflect the track and cue that remain in the primary slot, with -1/nil only for an empty slot, or should reset clear the primary as well?

## The answer

**Reset does not clear the primary slot. Preserve current behavior.** After `reset()`, the primary read paths report the track and the cue that are still loaded. -1 and nil mean an empty slot, not a reset slot. Only the secondary slot goes to -1 and nil.

## Grounds

- `SubtitleController.reset()` keeps the primary track loaded, and its own comment cites mpv `sub-reset` semantics. The behavior the lab recommends is the behavior the code already has.
- The B12/B13 checks pin the primary surviving reset. A card that requires an empty primary after reset would contradict two existing checks, and a card does not overrule a passing check without a decision that says so.
- The three packets already carry the correction in a block above their items, written 2026-12-10 13:52, and their Done lines are corrected. Nothing in the packets is left asking for an empty primary.

## What the lab does now

Return 209, 210 and 211 against the corrected packets. Do not hold them for a second answer. If a card's own text still reads as requiring an empty primary, that is a packet defect: write the line number in the return and the desk corrects the packet in the next round.

## What this does not decide

It does not change secondary-slot behavior, it does not touch the reset path's code, and it is not an acceptance of anything. The desk decides the question; goreda integrates; nothing here is a claim that the three cards are done.
