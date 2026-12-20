# Inventory provenance: the shipped table cannot be reproduced at the revision it names

**Line-level identity from the shipped 1,079-row inventory does not reproduce at `a8153e1a`; name-level
does, with zero names lost and five added. A `file:line` in the old table points at the wrong line in
this tree.**

## The generator defect

`Tests/PlayerBackend/inventory.py` at `a8153e1a` scans `Sources/gor/*.swift` and
`Sources/gor/*.swift` again for its second pass. At this revision that glob matches **zero** files:
every Swift source sits one directory down (`Sources/gor/UI/`, `Sources/gor/Player/`,
`Sources/gor/Engine/`, …). Its 522 rows come from the Lua scripts and `input.conf` alone.

The fix is the generator's own: both passes scan recursively (`rglob('*.swift')`). `inventory.py` in
this delivery is that fixed generator, and it is otherwise unchanged.

## Reproducibility

Two runs of the fixed generator at `a8153e1a`, in the same tree, produced byte-identical tables:
sha256 `8c68135a2be4f497b720e00ee6b8a2e7cb6defc55fc4577993cc6495abd3d469`, **1,091 rows**.

## The delta, against the shipped 1,079-row table

| | |
|---|---|
| rows in the shipped inventory | 1,079 |
| rows in the regeneration at `a8153e1a` | 1,091 |
| rows identical on `(kind, name, call site, value type)` | 435 |
| shipped rows that do not reproduce | **644** — every one named in `delta-not-reproducible.tsv` |
| rows the regeneration finds that the shipped table does not have | **656** — every one named in `delta-new.tsv` |
| distinct names, shipped / regeneration | 232 / 237 |
| names lost | **0** |
| names added | **5** (`unobserve_property`, and four `user-data/gor/...` keys) |
| `(kind, name, site)` triples that agree, where value type differs | 0 |

## Row identity: what a row is, and why a `file:line` shows up on both sides

A row is identified by five columns: `kind`, `name`, `file`, `line`, `value_type`. The `side` column says which
table the row came from (`shipped` = the 1,079-row table that does not reproduce, `regen` = the regeneration at
`a8153e1a`). On that key the two tables share **zero** rows and neither repeats a row.

A reader who keys on `file:line` alone will still see collisions, and they are not errors. `speed` at
MenuActions.swift:250 appears in both files with two different kinds: `property-mutate` in the regeneration,
`property-set` in the shipped table. A name that moved lines is legitimately "does not reproduce" at its old line
and "new" at its new one, which is why 190 `(kind, name)` pairs sit on both sides at different lines.

The check is a command, not a claim:

```
python3 deliveries/gor-inventory-provenance-20261219/check-delta-disjoint.py
```

It prints `ROWS regen=656 shipped=644 key=kind+name+file+line+value_type shared=0 duplicates=0`, then the
`PAIRS_ON_BOTH_SIDES` count, then `DELTA_DISJOINT_OK`.

## Why the rows move

Same names, different lines. For `(kind, name, file)` groups present on both sides, the most common
line shift (regeneration minus shipped) is: **0: 435, +3: 213, +4: 124, +5: 106, +1: 105, +2: 99**.

That pattern is a small, consistent shift across whole files, not scattered noise: the shipped table
was produced from a **different revision** of the source than the one it is filed under. Its names
still describe this tree; its line references do not.

## What this means for anything built on the inventory

Sound at name level: the regeneration covers every name the shipped table carries, and adds five.
Not sound at row level: 644 of its 1,079 rows cannot be derived from this tree, so a decision ledger
that cites a shipped `file:line` cites the wrong line.

**The regeneration at this revision is the authority now.** The old table is evidence of a provenance
problem, not a target to match, and it is not being reconciled row by row by hand.

## Open question, on the record

Which revision or tree produced the shipped 1,079 rows, and does its line identity hold there? This
delivery does not answer it and does not guess.

Provenance of this delivery: gor snapshot `a8153e1a6654b3c6143a6669b77055cef88b3b69`, generator sha256
`57bd26ae747db99b027c820079d4b4bc086b65202f9cda6d77f911d19d8da65e`, regenerated table sha256 `8c68135a2be4f497b720e00ee6b8a2e7cb6defc55fc4577993cc6495abd3d469`.
