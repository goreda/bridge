# Acceptance card closed, 2026-12-28

The card was: the acceptance column must not read like a bare live counter. It is closed, and this file is its
closure record, written on the day so that tomorrow does not find the card closed with no record of why.

## What the card asked for

Three things, and each is met:

1. **The vocabulary is generated, not hand-written.** `docs/bridge/ACCEPTANCE-VALUES.tsv` is the source and
   `tools/gen-acceptance-doc.py` writes the document from it. `--check` is green at `71edccaad`
   (`ACCEPTANCE_DOC_OK values=16`), so the doc and the vocabulary cannot drift apart without the gate saying so.
2. **A count carries its label.** The round line reads `accepted=0(historical)`, with the label, because the word
   moves when the vocabulary moves and a bare zero would read as a live counter. The card's gate was "it must not
   look like a bare live count", not "the token must not appear".
3. **A row that holds more than one acceptance row is named, not counted.** `name-acceptance-transitions.py` runs in
   prepush and names each transition.

## What was measured on the day

`tools/dispatch-status.py --acceptance` at `71edccaad`: rows 1063, accepted 0 (historical), not-accepted 0,
disputed 0, unrecorded 838, accepted-pending-landing 14 (historical), landed 10, derived-not-verified 42,
unjudgeable 85, witnessed 0, nothing-to-land 2, no-ledger 3, unmeasurable-here 65, pending-measurement 4,
stale-pin 0, unrecognised 0. The number that matters is `unrecorded=838`: it is the denominator, and a definition
compared without it is a comparison against an unknown population (rule 55, landed the same day).

## What this record does not claim

It does not claim the acceptance column is complete. `unrecorded=838` says it is not. It claims the column now
states its own population and its own history, which is what the card asked for.

## What the record must not pass over silently

Rounds 389, 390 and 391 exist only on an orphaned lineage in one clone's object database - they are on no branch and
have no counterpart on `main`. A reader who jumps from 388 to 392 in this repository will find a gap and may read it
as a lost measurement; it is not lost, it is on a branch that was never pushed, and the round log for that period
lives with the clone that made it.

The same orphaned lineage carries a commit that numbers the denominator rule 55. That rule is on `main` as rule 56
(`docs/bridge/DESK-RULES.md` before it moved to the private record, and `guides/DESK-RULES.md` there), so the content
is not missing - only the numbering differs, and 55 is a different rule on `main`. Any future landing from that
lineage must renumber rather than carry the number across.
