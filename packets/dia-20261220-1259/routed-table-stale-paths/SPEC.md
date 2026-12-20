# routed-table-stale-paths

Project: gor (in2 lane). Kind: measure.

One claim: of the routed table's 159 call sites, 97 address a path that does not exist at the snapshot the card is measured
against - 87 of them resolve to exactly one file elsewhere in the tree by file name, and 10 name a file that is not in the
tree at all. The stale station components are UI (67), Player (22), Engine (5), Stereo (2) and Camera (1).

## The table, resolved

`files/routed-resolved.tsv` carries every row with three added columns: whether the path exists as written, the path it
resolves to by unique file name, and which of those two cases it is.

| resolution | rows |
| --- | --- |
| path exists as written | 62 |
| unique file name elsewhere in the tree | 87 |
| no file of that name in the tree | 10 |
| more than one candidate | 0 |

The 87 are not name collisions: they map consistently. `Sources/gor/UI/...` becomes `Sources/gor/App/...` for 67 rows and
`Sources/gor/Player/...` becomes `Sources/gor/Controller/...` for 20. That is what a directory rename looks like in a table
generated before it.

## Why the single conflict is where it is

The one row whose two type cells disagree is `speed ... Sources/gor/UI/MenuActions.swift:250`, and that path does not exist:
the file is `Sources/gor/App/MenuActions.swift`, where line 250 is `menuLoopFile`, not the speed call the row names. So the
row's conflict is not two tables disagreeing about one site - it is one table addressing a site that moved, and the line
number now points at a different function.

## What this card does not do

It does not rewrite the table, does not decide whether a row should follow a renamed directory or be re-generated, and makes
no claim about the 62 rows that do resolve. It measures how many addresses in the table are stale and where they would point
if followed.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
