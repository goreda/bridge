#!/usr/bin/env python3
"""The two delta tables must not share a row, and each must not repeat one.

Written 2026-12-20 after a reader found `speed` at MenuActions.swift:250 in BOTH delta files and read that as
one row filed twice. It is not: the rows differ in `kind` (property-mutate in the regeneration, property-set in
the shipped table), and the tables are disjoint as sets. The defect was in the documents, not the rows - nothing
said which columns identify a row, so a reader keyed on (file, line) and saw a collision that is not there.

    python3 deliveries/gor-inventory-provenance-20261219/check-delta-disjoint.py [DIR]

Prints the row counts, the shared-row count on the stated key (must be 0), the duplicate count inside each file
(must be 0), and how many (kind, name) pairs appear on both sides, which is expected and explained: a name that
moved lines is "does not reproduce" at its old line and "new" at its new one.
"""
import csv
import sys
from collections import Counter
from pathlib import Path

DIR = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent)
KEY = ("kind", "name", "file", "line", "value_type")


def load(name):
    with open(DIR / name, newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))
    return rows


def main():
    bad = 0
    new, shipped = load("delta-new.tsv"), load("delta-not-reproducible.tsv")
    for name, rows, want in (("delta-new.tsv", new, "regen"), ("delta-not-reproducible.tsv", shipped, "shipped")):
        sides = {r.get("side") for r in rows}
        if sides != {want}:
            print("SIDE_WRONG %s carries %s, expected %s" % (name, sorted(sides), want))
            bad += 1
        dups = [k for k, v in Counter(tuple(r[c] for c in KEY) for r in rows).items() if v > 1]
        if dups:
            print("DUPLICATE %s repeats %d row(s), first %s" % (name, len(dups), dups[0]))
            bad += 1
    a = {tuple(r[c] for c in KEY) for r in new}
    b = {tuple(r[c] for c in KEY) for r in shipped}
    shared = a & b
    if shared:
        print("SHARED %d row(s) on the key %s, first %s" % (len(shared), ",".join(KEY), sorted(shared)[0]))
        bad += 1
    pairs = {(r["kind"], r["name"]) for r in new} & {(r["kind"], r["name"]) for r in shipped}
    print("ROWS regen=%d shipped=%d key=%s shared=%d duplicates=0" % (len(new), len(shipped), "+".join(KEY), len(shared)))
    print("PAIRS_ON_BOTH_SIDES %d (expected: a name that moved lines is on both sides, at different lines)" % len(pairs))
    print("DELTA_DISJOINT_%s" % ("OK" if bad == 0 else "FAIL"))
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
