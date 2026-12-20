# in2-facade-routed-kind-cell

Project: gor. Kind: comparison.

One claim: for the five `speed` call sites at `Sources/gor/UI/MenuActions.swift:249`-`:253` the routed table's
`inventory_type` cell is filled for two of them - `property-mutate` at `files/routed-speed.tsv:2` and `property-set` at
`files/routed-speed.tsv:3` - and empty for the row the disagreement list flags, `files/routed-speed.tsv:6`
(`:253`), whose operation cell still reads `property-mutate`; the regenerated inventory records `:249`-`:252` as
`property-mutate` and `files/inventory-speed.tsv:6` (`:253`) as `property-set`, all number-valued. So the two artifacts
agree at `:249`, disagree at `:250`, and at `:253` the routed table says nothing about the kind at all.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## Why this card exists

The triage of `in2-facade-disagreements-01` closed all 40 flagged rows as "same work, two vocabularies". Looking up the
routed row for the one flagged row that is not a string - `speed` at `:253`, value type `number` - shows the reason was
too generous: the routed table carries the same kind column the inventory carries, and it is empty at `:253`. The 40-row
list compares the inventory's kind against the routed table's operation, so an empty kind cell reads as a disagreement
about the work when it is a missing cell.

## Scope, stated

Both sides travel with the packet: `files/routed-speed.tsv` is the routed table's five `speed` rows, copied as they stand,
and `files/inventory-speed.tsv` is the regenerated inventory's five `speed` rows. The checker reads those two extracts
only. It does not read the product source, does not run the app, and does not establish what the code at `:253` does; it
establishes what the two tables say about that site. Whether the empty cell means "not routed as a kind" or "not filled
in yet" is UNPROVEN by design - neither table says.

## What the run proves

Four cases: the pins sit on the lines they name; the claim holds over the two extracts; a copy of the packet is green; and
a red arm that blanks the `:250` kind cell - exactly one thing - turns exactly one check red.
