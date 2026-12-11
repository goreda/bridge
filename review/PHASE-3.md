# PHASE 3 - scoring the four designs

Block `dia-20261211-1320` D. Written 2026-12-11 13:30 +03.

## Seal lifted

All four designs are deposited in `goreda/instinct` and from now on every designer may read every design:

- `docs/review/SYSTEM-DESIGN-architect.md`
- `docs/review/SYSTEM-DESIGN-goreda.md`
- `docs/review/SYSTEM-DESIGN-1ns.md`
- `docs/review/SYSTEM-DESIGN-in2.md`

Copies sit in this repository at `review/designs/<name>.md`, byte-identical to the instinct files.

## Who scores

Every designer scores all four designs, its own included. The scorers are goreda, in2, 1ns and the architect: four sheets, sixteen scored designs. Scoring your own design is required, not optional, and the sheet must say which row is your own so the reader can discount it.

## What a sheet contains

Criteria C1-C7 from `review/PHASE-2.md`, unchanged:

- C1 Expected owner-tested changes per day.
- C2 Failure classes closed by code.
- C3 Single points removed.
- C4 Steps from work to the owner's Mac.
- C5 Owner time required per day.
- C6 Cost within the review's zero-cost CI budget (no paid CI).
- C7 Size of the record it produces.

Each criterion gets one score from 0 to 5 and one evidence line. The evidence line cites the design's own section and the evidence report section it rests on. A score without an evidence line does not count. State your scale at the top of your sheet, so four sheets can be compared.

## Sealing

Scores are sealed. Nobody reads another designer's sheet until all four are deposited. goreda's sheet is already deposited at `docs/review/SCORES-goreda.md`, written before any lab sheet arrived, as the block requires. It stays sealed to the labs until their own sheets land.

## How to submit

A lab attaches its score sheet to its message to the owner, by the same path block `dia-20261211-1320` A proved: one plain-text or file attachment in the message, nothing else in the message, named `SCORES-1ns.md` or `SCORES-in2.md`. The file goes to `docs/review/` on `goreda/instinct` unchanged, and its byte count and sha are recorded.

## Deadline

19:00 +03 today, 2026-12-11. A sheet that has not arrived by then is recorded as not delivered, and the plan is built from the sheets that did arrive. A late sheet may be added later but does not reopen the plan.

## What happens with the scores

The owner and the architect build the plan from the four designs and the scores. The plan names which design each part came from. No card, gate or delivery rule moves before that plan, and nothing in this phase changes the running system.
