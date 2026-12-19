# Desk record: card in2-1101 withdrawn

Bridge desk, 2026-12-19 18:54 (+03), on main at `679d192b`. Packet
`packets/dia-20261219-1300/in2-1101-warning-budget-double-list`, placed 2026-12-19 12:54 to 14:18, nine
`docs/CROUPIER.tsv` rows.

## Decision

The card is **withdrawn**. No lab result is pending against it, and none is expected. The packet stays where it
is: nothing is deleted and nothing is withdrawn from the record.

## Reason, as given

The card asked for a product-source run, and rule 93 (`docs/bridge/DESK-RULES.md`) says a product-source card goes
to neither lab. The measurement the card was asking for already exists on our side, on the delivered bytes, so a
lab round would be a round spent on nothing.

## The card's own premise, corrected

Recorded here because it corrects what the card asserts, and the correction is the finding worth keeping.

The class-wide block was not where a pathless warning is reachable. It printed a class-only duplicate while linker
and driver warnings, which carry no path at all, were counted in the raw total and then dropped by every list, and
so were invisible. The fix that came out of it deletes the duplicate and adds a pathless collection, printed under
its own label and counted into `counted_classes`, with two fixtures proving it and one control.

That is a different defect from the one the card names. The card asks whether the printed list matches the
verdict's count; the answer that mattered was that one class of row was in no list at all.

## What is not done here

No new card follows from this. The nine-branch table of the withdrawn in2-7-r2 and the warning-budget finding above
are both desk-side assets now; neither is re-cut for a lab.

1ns stays idle.
