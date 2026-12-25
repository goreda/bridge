# Dispatch row status: one predicate, one number

Two seats measured the same table on 2026-12-25 and got 43 and 653. Both were right: they measured different sets, and
neither had written its predicate down. This page is the predicate. It exists so the next count is a count and not a
reading.

The tool that implements it is `tools/dispatch-status.py`, and it prints exactly the classes below. Run it from the
repository root:

```
python3 tools/dispatch-status.py            # the five counts
python3 tools/dispatch-status.py --rows unbound-pin   # the rows of one class, card / pin / path / status
```

## The classes

| class | the predicate, exactly |
| --- | --- |
| `bound` | the status cell is not empty and does not start with a terminal word; a packet path is named in any cell (first match of `packets/[A-Za-z0-9._/-]+`); that path resolves at `HEAD` (`git cat-file -e HEAD:<path>`); and the row's `packet_commit` cell matches `^[0-9a-f]{7,40}$` and resolves that same path (`git cat-file -e <pin>:<path>`). |
| `unbound-pin` | a packet path is named and resolves at `HEAD`, but the pin cell is empty, is not a hex sha, or does not resolve that path. |
| `unbound-path` | a packet path is named and does not resolve at `HEAD`, or no packet path is named at all - and the row is not terminal and its status cell is not empty. |
| `returned-not-verified` | the card's line in `QUEUE-1NS.md` carries `returned-not-verified`, or the row's own status cell starts with that word: the lab returned a read-only verdict and the executable acceptance was never run. A return that was not verified is not a return, and it is not "never sent" either - the card travelled, came back and stopped. |
| `cut-unrecorded` | the status cell is empty, a directory `packets/<stamp>/<card_id>` exists at `HEAD`, and no `returns/<card_id>` directory exists. The card was cut and nothing in the record says it was sent or came back - so the row says neither, and the class carries that fact instead of inventing a state. |
| `placed-unaccepted` | the status cell is empty and no packet directory exists for the card id. Rule 23: an empty status means placed and not accepted. Both empty-status classes are decided **before** the path is looked at, because a row with no state has not been dispatched whatever its other cells say. |
| `other` | the status cell starts with `returned`, `closed`, `landed`, `superseded`, `retired`, `not-a-card-directory`, `withdrawn`, `invalid-packet` or `unresolved-historical`. Terminal, and counted separately so it can never be read as a pass. |

A row lands in exactly one class, and the four non-terminal classes sum with `other` to the row count of the table. If a
run's numbers do not add up, the run is wrong, not the table.

## Measured 2026-12-25, `docs/DISPATCH.tsv` at 1,050 rows

```
DISPATCH_STATUS rows=1050 bound=81 unbound-pin=1 unbound-path=37 returned-not-verified=8 cut-unrecorded=198 placed-unaccepted=410 other=315
```

The eight `returned-not-verified` rows are the 1ns read-only verdicts of 2026-12-20 05:30, dispatches 754-761: the lab
verified each manifest and its five declared files and checked no snapshot anchor, and left the executable acceptance to
the desk. Each row now carries its dispatch number, the bridge it returned at and the packet it came back from, because a
row that says only "returned" hides the one fact that matters - nothing was verified.

The seven classes sum to the row count. `cut-unrecorded` was added on 2026-12-25 after the measurement below: 144 of the
empty-status rows are cards whose packet sits on disk and which no queue line, no clearance row and no returns directory
mentions - cut, and never recorded as sent. Of the 198, 144 are named nowhere and 54 are named in `QUEUE-IN2TINCT.md`
without a dispatch line; both carry no send record, which is why the class is one class and not two.

`unbound-pin` is in2-222, whose pin was cleared on purpose when its cut was replaced: the row names the new packet and
says the pin follows that landing. `unbound-path` is 37 rows whose status is non-empty, non-terminal and whose packet path
does not resolve. Croupier's 43 (31 `wrong` + 12 `no_path`) is a different partition of a different set: this predicate
asks whether a row binds to a path and to a pin, and croupier asked whether a row binds to a card. Both numbers are real
and neither replaces the other; what this page adds is that the next reader can say which one they are looking at, and a
run of the command above reproduces this line exactly.

## The 616 empty-status rows, measured

Of the 616 rows whose status cell was empty before the class was added, 616 named no packet path in their own cells.
Measured against the rest of the record by card id: 216 appear in `QUEUE-IN2TINCT.md`, 4 in `docs/bridge/CLEARANCE.tsv`,
416 have a `returns/<card>` directory, and 154 appear in none of the three - and of those 154, 144 have a packet
directory on disk (lab split: 1ns 133, in2 21) and 10 have nothing at all. So the empty status is not mostly a dead
record: it is mostly a cut whose send was never written down. The 10 with no trace are named in the desk's own report of
2026-12-25 10:06; two of them, `1ns-321` and `1ns-322`, appear in the 17 December resend list, which makes them real
cards rather than leftovers.

The class does not close these rows. It makes the table say what is true - cut, and no send recorded - and the closing is
a separate pass: each row is either found in a send record or sent.
