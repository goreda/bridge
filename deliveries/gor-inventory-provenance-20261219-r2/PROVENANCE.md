# Inventory provenance, revision 2: the shipped table cannot be reproduced at the revision it names

**Line-level identity from the shipped 1,079-row inventory does not reproduce at `a8153e1a`; name-level
does, with zero names lost and five added. A `file:line` in the old table points at the wrong line in
this tree.**

## Correction to the first cut

The first cut of this document carried a line-shift histogram, `{0: 435, +3: 213, +4: 124, +5: 106,
+1: 105, +2: 99}`, and did not say how it was counted. That number is withdrawn. It does not reproduce
from these two tables under the counting rules below, or under any rule I can state, and a number whose
method a reader cannot run is the same defect as an inventory whose revision a reader cannot find.

What replaces it is `histogram.py` in this directory: it computes two bases and prints each histogram
under its own definition. Run in a checkout of this repository, it needs no arguments:

```
python3 deliveries/gor-inventory-provenance-20261219-r2/histogram.py
```

## The generator defect

`Tests/PlayerBackend/inventory.py` at `a8153e1a` scans `Sources/gor/*.swift` and
`Sources/gor/*.swift` again for its second pass. At this revision that glob matches **zero** files:
every Swift source sits one directory down (`Sources/gor/UI/`, `Sources/gor/Player/`,
`Sources/gor/Engine/`, ...). Its 522 rows come from the Lua scripts and `input.conf` alone.

The fix is the generator's own: both passes scan recursively (`rglob('*.swift')`). `inventory.py` in
`deliveries/gor-inventory-provenance-20261219/` is that fixed generator, and it is otherwise unchanged.

## Reproducibility

Two runs of the fixed generator at `a8153e1a`, in the same tree, produced byte-identical tables:
sha256 `8c68135a2be4f497b720e00ee6b8a2e7cb6defc55fc4577993cc6495abd3d469`, **1,091 rows**.

## The delta, against the shipped 1,079-row table

| | |
|---|---|
| rows in the shipped inventory | 1,079 |
| rows in the regeneration at `a8153e1a` | 1,091 |
| rows identical on `(kind, name, call site, value type)` | 435 |
| shipped rows that do not reproduce | **644**, every one named in `delta-not-reproducible.tsv` |
| rows the regeneration finds that the shipped table does not have | **656**, every one named in `delta-new.tsv` |
| distinct names, shipped / regeneration | 232 / 237 |
| names lost | **0** |
| names added | **5** (`unobserve_property`, and four `user-data/gor/...` keys) |
| `(kind, name, site)` triples that agree, where value type differs | 0 |

## How the rows move, in two stated bases

Both bases group rows by `(kind, name, file)` and count only groups present in both tables. They differ
in which groups they count, and in how rows inside a group are paired.

**Basis A, all groups.** Every such group, whatever its row count. Inside a group the rows are sorted by
line on each side and paired by rank, first with first, second with second. Each pair contributes
`regeneration line - shipped line`. Surplus rows on the longer side are unpaired, and they are counted
rather than dropped.

- groups counted: **460**
- shifts counted: **1,005**, leaving 10 shipped rows and 21 regeneration rows unpaired
- most frequent shifts: `+0: 404`, `+3: 193`, `+75: 58`, `+5: 41`, `+4: 34`, `+1: 32`
- **710** of the 1,005 shifts fall within plus or minus 5 lines, **288** are above +5, **7** below -5

**Basis B, single-line groups.** Only groups with exactly one row on each side, where the group's shift
is the whole group's shift and no pairing rule is needed.

- groups counted: **292**
- most frequent shifts: `+0: 145`, `+3: 46`, `+4: 11`, `+214: 11`, `+472: 10`, `+7: 8`, `+5: 7`, `+75: 7`
- **212** of the 292 fall within plus or minus 5 lines, **80** are above +5, **0** below -5

**What each basis can and cannot say.** Basis B is the only basis where a shift needs no pairing rule, so
it is the one to quote when a single number is needed; an independent count on this basis, done by the
croupier, agrees with it on the three most frequent shifts. Basis A covers more rows, but pairing by rank
inside a multi-row group can join two unrelated occurrences of the same name in the same file, so its
long tail above +5 is not a measurement of how far a file moved. Neither basis supports one uniform
offset: names are stable, lines are not, shifts are small for most groups and large for a substantial
minority.

Two further measured facts point the same way. The shipped table cites two paths that exist in this tree
and in no snapshot on the bridge, `Sources/gor/gor/DragDropHandler.swift` and
`Sources/gor/gor/InputController.swift`. It also names 8 files that the
regeneration does not name, while the regeneration names one file it does not,
`Player/Input.swift`.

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
`57bd26ae747db99b027c820079d4b4bc086b65202f9cda6d77f911d19d8da65e`, regenerated table sha256 `8c68135a2be4f497b720e00ee6b8a2e7cb6defc55fc4577993cc6495abd3d469`,
histogram script sha256 `78622eb152749f271ca92754671b712f57c60a42706b170045c206f6e74dff49`. The data files this document cites stay where they landed, in
`deliveries/gor-inventory-provenance-20261219/`.
