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
import re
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
    """{(card, cleared_ref): state}, latest row per pair.

    The key is the PAIR, not the card (2026-12-24). A clearance names the bytes it read in `cleared_ref`, and a cell
    derived from a row that cleared a different revision is not clearance for this revision. Joining on the card name
    alone made a refusal at an older pin read as a refusal of the current one, and - worse in the other direction - a
    card cleared at one pin read as cleared at every pin it was later re-cut to.
    """
    rows = list(csv.DictReader(open(CLEARANCE, encoding="utf-8"), delimiter="\t"))
    latest = {}
    for r in rows:
        card = (r.get("card") or "").strip()
        if not card:
            continue
        ref = (r.get("cleared_ref") or "").strip().lower()
        when = (r.get("cleared_at") or "").strip()
        key = (card, ref)
        if key not in latest or when > latest[key][0]:
            latest[key] = (when, state_of(r.get("note") or ""))
    return {k: s for k, (_w, s) in latest.items()}


# A row asks for clearance in more shapes than one: a qualifier can sit between the preposition and the word, and
# "awaits" is a different verb from "waits". The first version of this pattern missed both, and the sentence it missed
# was the one in the tree (2026-12-24). The five sentences it is tested against are in the tool's own test.
ASKING = re.compile(r"wait(?:s|ing)?\s+(?:on|for)\s+(?:\S+\s+){0,4}clearance"
                    r"|await(?:s|ing)?\s+(?:\S+\s+){0,4}clearance"
                    r"|asks?\s+for\s+(?:\S+\s+){0,4}clearance"
                    r"|pending\s+clearance|clearance\s+pending", re.I)


def state_for(state, card, pin):
    """The state a row carries: a clearance binds only at the pin it read, and a short pin is the commit it abbreviates."""
    pin = (pin or "").strip().lower()
    hits = [(ref, s) for (c, ref), s in state.items() if c == card and ref and pin
            and (ref.startswith(pin) or pin.startswith(ref))]
    if hits:
        return hits[0][1]
    return "not-asked"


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
    pin_i = head.index("packet_commit") if "packet_commit" in head else -1
    status_i = head.index("status") if "status" in head else -1
    bad = 0
    if a.check and not state:
        # An empty table is not a clean table: it is a table nobody read, or one that was deleted. Every cell derived
        # from it reads not-asked, which is indistinguishable from a card nobody looked at (2026-12-24).
        print("CLEARANCE_TABLE_EMPTY %s has no clearance row; every cell derived from it would read not-asked"
              % CLEARANCE.relative_to(ROOT))
        print("CLEARANCE_COLUMN rows=%d mismatches=0 table=empty" % (len(rows) - 1))
        return 1
    for r in rows[1:]:
        card = r[card_i].strip()
        pin = r[pin_i].strip() if pin_i >= 0 else ""
        want = state_for(state, card, pin)
        if a.check:
            if (r[col].strip() or "not-asked") != want:
                print("CLEARANCE_CELL %s cell=%s table=%s pin=%s" % (card, r[col] or "not-asked", want, pin[:9]))
                bad += 1
            # A refused cell beside a sentence that still asks for clearance is the row disagreeing with itself.
            if want == "refused" and status_i >= 0 and ASKING.search(r[status_i] or ""):
                print("CLEARANCE_CONTRADICTION %s: refused at %s, and the row still asks for clearance"
                      % (card, pin[:9] or "its pin"))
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
