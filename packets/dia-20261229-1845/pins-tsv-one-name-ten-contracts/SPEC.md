# SPEC - pins.tsv: one name, ten contracts

Measured 2026-12-29 at `e0a0b06ee`, over every `packets/**/files/pins.tsv` in the tree: **274 files, 1164 data rows,
10 distinct headers.**

| header | files | rows | read by the gate |
| --- | --- | --- | --- |
| source / shipped_file / lines / bytes / sha256 / what | 173 | 801 | 634 |
| path / line / anchor / role | 42 | 102 | 0 |
| pin / file / line / anchor / role / note | 37 | 229 | 0 |
| commit / path / first_line / bytes / sha256 | 8 | 8 | 0 |
| source / shipped / role / bytes / sha256 | 5 | 5 | 5 |
| commit / path / first_line / bytes / sha256 / copy / copy_state | 3 | 4 | 0 |
| base_pin / path / first_line / bytes / self_sha256 | 2 | 10 | 4 |
| path / base / pins | 2 | 2 | 0 |
| base_pin / shipped_file / lines / bytes / self_sha256 / what | 1 | 3 | 3 |
| one `withheld: ...` header line | 1 | 0 | 0 |

**646 rows measured, 518 silently skipped.** The rule in the code is positional: `tools/check-pins-carriage.py`
lines 79-84 take `f[1]` and keep it only when it starts with `files/`. Column names are never consulted, so
`pin|file` (229 rows) and `path|line` (102 rows) are invisible to the gate - not clean, not debt, absent.

## What this card changes

`claimed_missing` stops being a total. The debt line reads
`claimed_missing=<n> (open=<n>) of <total> rows, <unread> unread`, because 246 over 1164 rows with 518 unread is not
a debt figure, it is a figure over a fraction of the tree.

## Acceptance - closing condition

1. The gate reads the shipped-file column **by name**, per file.
2. A header it cannot place is named: `PINS_HEADER_UNPLACED <packet> <header>`, and the run is red.
3. Every header shape it did not measure is printed: `PINS_UNREAD schema=<header> rows=<n>`.
4. Both directions: a `shipped_file` row naming a path the packet does not carry is still red, and a `line`-shaped
   pins file is either read or printed as unread - never silently skipped.

## Not this card

Bringing the ten schemas to one. That is a decision taken on this measurement, and it is recorded where the decision
is made, not here.
