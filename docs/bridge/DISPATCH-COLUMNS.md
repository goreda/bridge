# The DISPATCH columns, and who owns a file

`docs/DISPATCH.tsv` has 18 columns. The last one is `file_owner`, added 2026-12-25.

| column | name |
|---|---|
| 1 | card |
| 2 | lab |
| 3 | dispatched_at |
| 4 | packet_commit |
| 5 | superseded_packet_commit |
| 6 | status |
| 7 | verdict_source |
| 8 | return_kind |
| 9 | integrator |
| 10 | target_tree |
| 11 | landing_commit |
| 12 | verified_at |
| 13 | arms_present |
| 14 | pin_update |
| 15 | cleared_by |
| 16 | cleared_at |
| 17 | clearance |
| 18 | file_owner |

## The rule for `file_owner`

The seat that holds the card **and** the accounting file it writes. From the first new row onward it is required; a new
row with `-` where the card has an accounting file is a defect. Historical rows carry `-`: the owner was not recorded
when they were written, and a guessed owner is worse than a blank one.

One accounting file has one owner. `rig/swift-check/stubs-e/DECLARED-GAPS.txt` is the gor lane's. A seat that does not
own a file does not land a patch that writes it. The reason this column exists: on 2026-12-25 three seats wrote that one
file within twenty minutes and its count was whatever landed last - 1,619, then 1,647, then 1,649 - because the queue
said who held a card and never who owned the file.

## Column 5, and a card whose rows pin one commit

`superseded_packet_commit` names the pin that a row's cut replaced. A card whose rows all pin the same commit has no earlier
pin to name, so an empty column 5 there is the right answer and not a missing value. The defect a gate should look for is an
empty column 5 on a row whose card has an earlier cut at a *different* pin. Measured on 2026-12-25 on five cards - 1ns-320,
1ns-401-r2, 1ns-403-r2, in2-7, implement-a-failed-load-can-be-retried - where two rows carry one pin; a gate that flags those
five stays red forever, and a red that cannot go green stops being read.

One of those five carries a separate fact that is a record and not a defect to repair: 1ns-401-r2's earlier send pins
`212bd601`, while the card's 0544 cut is carried by `586ff331`, so the earlier send's own pin is not in the ledger. The send
happened; the ledger simply never held its pin. It is written down here rather than corrected, because a pin invented to fill
the gap would be a false record of a real dispatch.

## Why the rule is here and not in the TSV

A `#` comment line inside `docs/DISPATCH.tsv` breaks the desk card-pointer gate: its resolver reads line 0 as the header
(`head.index("card")`) and every later line as a data row, so a comment above the header raises `'card' is not in list`
and a comment below it raises `IndexError`. Measured on 2026-12-25 by running the hook by hand. The rule therefore lives
in this file, and the TSV stays header-plus-rows only.

## The hook in this clone is disabled by config

`git config core.hooksPath` returns `/dev/null` in the desk clone, which disables every hook - the desk pointer gate and
`tools/bridge-prepush.sh` alike. `tools/install-git-hooks.sh` copies the chained hook into `.git/hooks/pre-push`, but
with `core.hooksPath` set to `/dev/null` git never runs it. Unsetting it (`git config --unset core.hooksPath`) is a
per-clone change, and until it is unset no hook on this clone runs at all.
