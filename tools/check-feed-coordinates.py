#!/usr/bin/env python3
"""A public feed row may not name a product coordinate.

The failure this exists for: `docs/feed/pool.tsv` carried the product path, the line number, the line's
sha1, the base and post sha256 and a `product_ref` for all 178 of its rows - the ledger that describes
the work was the largest product-coordinate leak on a public bridge. The same shape sat in five more
ledgers beside it. A SPEC that names a location is refused by tools/check-spec-location.py; this is
the same rule one layer down, on the rows.

What counts as a coordinate: a path (`Sources/`, a `.swift` file), a 40- or 64-character hex digest,
a `snapshot:` product reference, a coordinate column in the header (file, line_no, line_sha1,
base_sha256, post_sha256, live_sha256, product_ref, path), or a `name.swift:123` anchor.

The pool is migrated, so it is not in the baseline and any flagged row there fails the cut. The other
ledgers are baselined at the counts measured when the gate went in; a baselined file may only shrink,
and a file that is not in the baseline must be clean.

Usage: tools/check-feed-coordinates.py [--write-baseline] [--no-baseline]
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FEED = os.path.join(ROOT, "docs", "feed")
BASELINE = os.path.join(ROOT, "tools", "feed-coordinates-baseline.txt")
COORD_COLS = {"file", "line_no", "line_sha1", "base_sha256", "post_sha256", "live_sha256",
              "product_ref", "path"}
PATTERNS = [
    re.compile(r"\.swift\b"),
    re.compile(r"\bSources/"),
    re.compile(r"\b[0-9a-f]{40}\b"),
    re.compile(r"\b[0-9a-f]{64}\b"),
    re.compile(r"snapshot:"),
    re.compile(r"\b[A-Za-z0-9_]+\.swift:\d+"),
]


def flagged_rows(path):
    """(rows, flagged) for one ledger: a row counts once, however many coordinates it names."""
    with open(path, encoding="utf-8") as fh:
        lines = [l.rstrip("\n") for l in fh if l.strip()]
    if not lines:
        return 0, 0
    header = lines[0].split("\t")
    coord_idx = [i for i, c in enumerate(header) if c in COORD_COLS]
    flagged = 0
    for line in lines[1:]:
        cells = line.split("\t")
        hit = any(i < len(cells) and cells[i].strip() for i in coord_idx)
        if not hit:
            hit = any(p.search(line) for p in PATTERNS)
        if hit:
            flagged += 1
    return len(lines) - 1, flagged


def ledgers():
    return [os.path.join(FEED, f) for f in sorted(os.listdir(FEED)) if f.endswith(".tsv")]


def read_baseline():
    out = {}
    if not os.path.isfile(BASELINE):
        return out
    for line in open(BASELINE, encoding="utf-8"):
        line = line.rstrip("\n")
        if not line.strip() or line.startswith("#"):
            continue
        cells = line.split("\t")
        if len(cells) >= 2 and cells[1].isdigit():
            out[cells[0]] = int(cells[1])
    return out


def main(argv):
    write_baseline = "--write-baseline" in argv
    # --no-baseline: judge every ledger as if nothing were excused. Run once after the last migration
    # to prove the classifier reports zero on its own, instead of proving the baseline is empty.
    base = {} if "--no-baseline" in argv else read_baseline()
    rows_out = []
    problems = []
    for path in ledgers():
        rel = os.path.relpath(path, ROOT)
        rows, flagged = flagged_rows(path)
        rows_out.append((rel, rows, flagged))
        if write_baseline:
            continue
        allowed = base.get(rel)
        if allowed is None:
            if flagged:
                problems.append(f"{rel}: {flagged} of {rows} rows name a coordinate and the file is not baselined")
        elif flagged > allowed:
            problems.append(f"{rel}: {flagged} of {rows} rows name a coordinate, baseline is {allowed} (the list may only shrink)")
    if write_baseline:
        with open(BASELINE, "w", encoding="utf-8") as fh:
            fh.write("# Feed ledgers that already carried product coordinates when the gate went in (2026-12-24).\n")
            fh.write("# One line per ledger: path, the rows flagged today, and what the coordinates are. The count may\n")
            fh.write("# only shrink; a ledger not named here must have none, and docs/feed/pool.tsv is the one already\n")
            fh.write("# migrated (its coordinates moved to the private store, see docs/feed/poolstore.py).\n")
            for rel, rows, flagged in rows_out:
                if flagged:
                    fh.write(f"{rel}\t{flagged}\t{rows} rows; coordinates carried since before the gate\n")
        print(f"FEED_COORDS_BASELINE_WRITTEN {sum(1 for r in rows_out if r[2])} ledgers")
        return 0
    for rel, rows, flagged in rows_out:
        if flagged:
            print(f"  {rel}: {flagged} of {rows} rows")
    total = sum(f for _, _, f in rows_out)
    print(f"FEED_COORDS ledgers={len(rows_out)} flagged_rows={total} baselined={len(base)}")
    for p in problems:
        print("FEED_COORDS_PROBLEM " + p)
    if problems:
        print("FEED_COORDS_RED")
        return 1
    print("FEED_COORDS_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
