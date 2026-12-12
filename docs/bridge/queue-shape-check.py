#!/usr/bin/env python3
"""Check the shape of the queue's in-product table, and say which table it is counting.

Why a script: on 2026-12-12 a hand count said "32 rows, 17 blank" while another reader counted
"38 rows, 6 filled" - and both were looking at the same file. The queue holds MORE THAN ONE table
whose rows begin `| in2-... |`, so a row name does not identify a table. Reading every `| in2-` line
in the file mixes the in-product column with the second table's `Packet` column, where a path in cell
5 is correct by design. A check that counts by row name therefore reports a defect that is not there,
and would equally hide one that is.

So this check scopes by HEADER, not by row name, and reports both numbers:
  - the in-product table: every row must carry exactly 5 cells, and cell 5 must be blank,
    `missing`, or `present`;
  - every other table that has `in2-` rows: reported with the meaning of its 5th column, so the next
    reader knows why its count differs instead of re-arguing the total.

Usage: python3 docs/bridge/queue-shape-check.py [path-to-QUEUE-IN2TINCT.md]
Exit 0 when the in-product table is well formed, 1 when a row is malformed.
"""
import sys
from collections import Counter

MARK = "in-product"
ALLOWED = {"", "missing", "present"}


def cells(line):
    return line.split("|")[1:-1]


def main(path):
    lines = open(path, encoding="utf-8").read().split("\n")
    tables = []          # (header_line_no, header, [(line_no, cells)])
    current = None
    for no, line in enumerate(lines, 1):
        if line.startswith("|") and not line.startswith("| in2-") and not line.startswith("| ---"):
            current = (no, line, [])
            tables.append(current)
        elif line.startswith("| in2-") and current is not None:
            current[2].append((no, cells(line)))

    target = [t for t in tables if MARK in t[1]]
    if not target:
        print(f"NO TABLE: no header carries `{MARK}` in {path}", file=sys.stderr)
        return 2
    header_no, header, rows = target[0]

    bad = []
    for no, row in rows:
        if len(row) != 5:
            bad.append((no, f"{len(row)} cells", row))
        elif row[4].strip().strip("`") not in ALLOWED:
            bad.append((no, f"cell 5 = {row[4].strip()!r}", row))

    filled = Counter(row[4].strip().strip("`") for _, row in rows if len(row) == 5)
    print(f"in-product table: header line {header_no}, {len(rows)} rows")
    print(f"  cells: {dict(sorted(Counter(len(r) for _, r in rows).items()))}")
    print(f"  cell 5: {dict(sorted(filled.items()))}")
    for no, why, row in bad:
        print(f"  MALFORMED line {no}: {why}: {row[:4]}")

    others = [t for t in tables if t is not target[0] and t[2]]
    for no, head, orows in others:
        fifth = head.split("|")[5].strip() if len(head.split("|")) > 5 else "(none)"
        print(f"  note: table at line {no} also has {len(orows)} `in2-` rows; its column 5 is `{fifth}`")
        if fifth == "Packet":
            print(f"        rows: {', '.join(r[0].strip() for _, r in orows)}")
        print(f"        a path there is correct by design and is NOT an in-product answer")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "QUEUE-IN2TINCT.md"))
