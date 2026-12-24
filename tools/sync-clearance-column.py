#!/usr/bin/env python3
"""Rule 9: the clearance cell is read from CLEARANCE.tsv, never typed.

A seat writing a DISPATCH row used to write the same sentence - "waits on clearance" - whatever the table said, so a
card that had been refused looked like a card that had not been asked. This tool fills the `clearance` column from the
table on every run: `cleared`, `refused`, `not-asked`. The three values come from the note's own first word, and a note
that only carries a previous order forward is not a verdict - it reads `not-asked`, because an authority borrowed from
a sentence is not a signature.

Run it with --check to compare without writing; it exits 1 when a cell disagrees with the table.
"""
import argparse
import csv
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DISPATCH = ROOT / "docs" / "DISPATCH.tsv"
CLEARANCE = ROOT / "docs" / "bridge" / "CLEARANCE.tsv"


def state_of(note):
    head = note.strip().split(" ")[0].strip(":-,;").upper()
    if head == "CLEAR":
        return "cleared"
    if head.startswith(("HOLD", "REFUSE", "RED", "REJECT")):
        return "refused"
    return "not-asked"


def table():
    rows = list(csv.DictReader(open(CLEARANCE, encoding="utf-8"), delimiter="\t"))
    latest = {}
    for r in rows:
        card = (r.get("card") or "").strip()
        if not card:
            continue
        when = (r.get("cleared_at") or "").strip()
        if card not in latest or when > latest[card][0]:
            latest[card] = (when, state_of(r.get("note") or ""))
    return {c: s for c, (_w, s) in latest.items()}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    state = table()
    rows = list(csv.reader(open(DISPATCH, encoding="utf-8", newline=""), delimiter="\t"))
    head = rows[0]
    if "clearance" not in head:
        head.append("clearance")
        for r in rows[1:]:
            r.append("")
    col = head.index("clearance")
    card_i = head.index("card")
    bad = 0
    for r in rows[1:]:
        want = state.get(r[card_i].strip(), "not-asked")
        if a.check:
            if (r[col].strip() or "not-asked") != want:
                print("CLEARANCE_CELL %s cell=%s table=%s" % (r[card_i], r[col] or "not-asked", want))
                bad += 1
        else:
            r[col] = want
    if a.check:
        print("CLEARANCE_COLUMN rows=%d mismatches=%d" % (len(rows) - 1, bad))
        return 1 if bad else 0
    with open(DISPATCH, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, delimiter="\t", lineterminator="\n")
        w.writerows(rows)
    counts = {}
    for r in rows[1:]:
        counts[r[col]] = counts.get(r[col], 0) + 1
    print("CLEARANCE_COLUMN_WRITTEN rows=%d %s" % (len(rows) - 1, " ".join("%s=%d" % kv for kv in sorted(counts.items()))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
