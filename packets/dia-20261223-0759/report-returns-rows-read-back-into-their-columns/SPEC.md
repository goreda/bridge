# report-returns-rows-read-back-into-their-columns

Project: bridge record (report only; no product code is read, changed or asked for). Kind: report.

Base: bridge 1469f5225c

The ask: 45 rows in `RETURNS-1NS.md` and `RETURNS-IN2TINCT.md` were written under the nine-column header and do not carry nine cells.
23 of them read wider than the header because a cell holds a pipe - a quoted lab line, copied into a verdict cell, and the pipes in it
are the table's delimiter. 22 are one cell short: the state cell was skipped. Both classes were written between 20 and 22 December.
The four rows the desk wrote today (0419, 0557 twice, 0602) were read back by the desk itself and are not in this list, so the count
here is 45 of the 49 the base carries.

This card asks a lab to read those rows and say what each one says, because the fix is a reading, not a cut: nobody can decide from a
cell count where the quoted line ended and the next column began. A script that guesses the boundary writes a row that looks right and
is wrong, which is worse than a row that reads wide.

Pre-check, as each cut carries one: the shape gate `tools/check-returns-row-shape.py` refuses a row whose cell count differs from its
header over the rows a cut writes, and `--all` names these 45 by file and line - it does not fail the cut on them. The header is not in
question: it was changed to nine columns on 2026-12-20 (bridge 97ccdd90, "so a push id and a reply id can never be read as each other"),
69 of 110 rows in `RETURNS-1NS.md` and 42 of 49 in `RETURNS-IN2TINCT.md` already write nine cells, and no gate reads the state column,
so dropping it would delete data to satisfy a checker.

## What the reading must answer, per row

(a) the row's card, and the cells it does carry, in order, as the row itself reads;
(b) for a widened row: where the quoted text starts and ends, and what the cells after it are - named, not counted;
(c) for a short row: which column is missing, and what that row's own text says that column holds;
(d) the row's state in one of the four words the ledger uses - `awaiting-tree`, `awaiting-owner`, `awaiting-lab`, `rejected` - or
`held-privately` where the row says the material is held and not published, and `none` where the row records no state at all.

The answer is one line per row in the shape `file:line | card | reading | state`, plus one verdict line: which rows the lab could read
with confidence and which it could not.

## What the desk's packet carries

`files/rows.tsv` names the 45 rows - file, line, card, row date, cell count, header cell count, class - measured at the desk's head on
top of the base. `files/check.py` is the desk's own executable reading of the classification rule over five synthetic mini-rows, one per
class plus a legacy row and an honest control, so the rule is testable without the record's bytes: the packet carries the measurement,
not the record. `run.sh` runs that classification and checks each mini-row lands in its own class.

## What the lab owes

A reading of the 45 rows named in `files/rows.tsv`, written by the lab, in the shape the SPEC states. The lab says which rows it could
not read and why, and it does not reuse the desk's `files/check.py` as its method - that file states the classification rule, not the
content of any row.

## What it must not do

The reading changes no row and asks for no patch. It reads the record, not product source. A row the lab cannot read is reported as
unreadable with the reason, never filled by a guess, and a state word is never invented for a row whose own text does not carry one.

Executable acceptance: the desk runs `bash run.sh` here and its output stands alone - each synthetic mini-row is classified on its own class, the legacy row is counted apart and the honest control passes - and the lab returns one line per row in files/rows.tsv with a card, a reading and a state word, as a report only, read-only, no patch, and the desk's command is `bash run.sh`.
