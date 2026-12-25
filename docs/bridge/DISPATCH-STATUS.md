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
| `placed-unaccepted` | the status cell is empty. Rule 23: an empty status means placed and not accepted. This class is decided **before** the path is looked at, because a row with no state has not been dispatched whatever its other cells say. |
| `other` | the status cell starts with `returned`, `closed`, `landed`, `superseded`, `retired`, `not-a-card-directory`, `withdrawn`, `invalid-packet` or `unresolved-historical`. Terminal, and counted separately so it can never be read as a pass. |

A row lands in exactly one class, and the four non-terminal classes sum with `other` to the row count of the table. If a
run's numbers do not add up, the run is wrong, not the table.

## Measured 2026-12-25, `docs/DISPATCH.tsv` at 1,050 rows

```
DISPATCH_STATUS rows=1050 bound=81 unbound-pin=1 unbound-path=37 placed-unaccepted=616 other=315
```

`unbound-pin` is in2-222, whose pin was cleared on purpose when its cut was replaced: the row names the new packet and
says the pin follows that landing. `unbound-path` is 37 rows whose status is non-empty, non-terminal and whose packet path
does not resolve. Croupier's 43 (31 `wrong` + 12 `no_path`) is a different partition of a different set: this predicate
asks whether a row binds to a path and to a pin, and croupier asked whether a row binds to a card. Both numbers are real
and neither replaces the other; what this page adds is that the next reader can say which one they are looking at, and a
run of the command above reproduces this line exactly.

## The 616 placed-unaccepted rows

These carry no status and almost none carries a packet path: 616 of the 617 name no packet directory. Measured against the
rest of the record, of their 617 distinct card ids: 216 appear in `QUEUE-IN2TINCT.md`, 4 appear in
`docs/bridge/CLEARANCE.tsv`, 416 have a `returns/<card>` directory, and 148 appear in none of the three. That is the
shape of a dead record rather than of work in flight - a row that was never given a state, for a card the record
elsewhere has already finished with. It is a separate pass, not this wave's work, and it is named here so it stops being
invisible: the question is not how many rows have an empty status but how many of them describe a card anyone is still
waiting on.
