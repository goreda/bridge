# routed table: the inventory_type cell, filled and gated

The routed table `packets/dia-20261219-1058/in2-facade-routed-01/files/routed/routed-sites.tsv` carries 159 rows and a
column named `inventory_type`. On 2026-12-20 that cell was filled on 7 rows and blank on 152. A blank cell is not
"no disagreement": it is the routed table making no statement, and anything that compares the two tables reads it as
agreement. The disagreement list that started this - `in2-facade-disagreements-01` - flagged 40 rows, and 38 of them were
blank cells, not disagreements.

## What was filled

`routed-sites-filled.tsv` is the same table with the cell filled from the regenerated inventory
(`deliveries/gor-inventory-provenance-20261219/inventory-a8153e1a-regen.tsv`) on the same `(name, call site)`:

    rows 159   kept 7   filled 128   unresolved 24   conflict with the inventory 1

- **kept 7** - the cell already carried a kind; the fill never overwrites one.
- **filled 128** - the inventory names the kind at that site.
- **unresolved 24** - no inventory row exists at that `(name, call site)`. The cell says `unresolved`, not blank: a
  blank would be read as agreement, and there is nothing here to agree with.
- **conflict 1** - an already-filled row names a kind the inventory names differently. It is `speed` at
  `Sources/gor/UI/MenuActions.swift:250`: the routed table says `property-set`, the inventory says `property-mutate`.
  That is the only real disagreement in the table, and it is the one the card `in2-facade-routed-kind-cell` carries.

## The gate

`check-kind-cell.py` reads a routed table and the inventory and prints one line:

    KIND_CELL rows=159 EMPTY_KIND=0 UNRESOLVED=24 CONFLICT=1 AGREES=134

`EMPTY_KIND` fails the run. `UNRESOLVED` does not, because it is an answer. Run against the table as it stood before the
fill it reports `EMPTY_KIND=152` and exits 1, which is the state that produced the 40-row list.

`tools/test-check-kind-cell.py`: blank fails, filled agrees, `unresolved` passes, and no rows is refused as no input.
checks=4 fails=0, SELFTEST_OK.

## What this does not claim

The fill copies the inventory's kind; it does not establish that the routed table and the inventory describe the same
thing by the same definition. The 134 `AGREES` rows say the two cells hold the same string, not that the call site does
what either name says. Runtime behaviour is not measured here and no product source is read.
