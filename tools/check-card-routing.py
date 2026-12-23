#!/usr/bin/env python3
"""Rule: a card carries its routing - integrator, target tree, landing control.

Why: three failures on the night of 2026-12-23/24 came from one gap. A card was sent with an empty envelope, a card was cut
against a base that already satisfied it, and a row said "dispatched" for a card that never went out. Each time the card
itself did not say where it goes, who takes it, and how the landing is checked, so the reader supplied the answer.

The schema, for every row that can still reach a lab:

  integrator      who takes the change into a tree
  target_tree     the tree it lands in
  landing control either landing_commit (it landed), or a landing target named on the row - the private declaration
                  `desk:card/<card>`, or a `Landing target:` line - which is what the intake and the landing gates read

Terminal rows - withdrawn, superseded, dropped, retired, not-a-card, invalid-packet, closed - keep whatever they have; the
schema governs what may still be sent.

The baseline in tools/no-routing-baseline.txt is the frozen set measured when this gate went in: rows whose packets predate
the Integrator and Target tree lines, so the fields cannot be measured from the card itself. The baseline is a list of known
gaps, not a permission: a baselined card dispatched on or after 2026-12-24 with a gap still on it is red like any other. A
card with a gap may wait; it may not go out.
"""
import csv
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
LEDGER = HERE.parent / "docs" / "DISPATCH.tsv"
BASELINE = HERE / "no-routing-baseline.txt"
TERMINAL = {"withdrawn", "superseded", "dropped", "retired", "not-a-card", "invalid-packet", "closed"}
SENT = {"dispatched", "sent", "returned", "returned-unlanded", "returned-accepted", "landed", "landed-verified", "accepted"}
SCHEMA_FROM = "2026-12-24"


def family(status):
    s = (status or "").strip().lower()
    return s.split(" ")[0].rstrip(":,") if s else ""


def landing_control(row):
    if (row.get("landing_commit") or "").strip():
        return "landed"
    status = row.get("status") or ""
    if re.search(r"desk:card/" + re.escape(row.get("card", "")), status):
        return "private"
    if "landing target" in status.lower():
        return "named"
    return ""


def main():
    if not LEDGER.exists():
        print("CARD_ROUTING_UNREADABLE no DISPATCH.tsv at %s" % LEDGER)
        return 2
    rows = list(csv.DictReader(open(LEDGER, newline=""), delimiter="\t"))
    baseline = set()
    if BASELINE.exists():
        for line in BASELINE.read_text().splitlines():
            line = line.strip()
            if line and not line.startswith("#"):
                baseline.add(line.split("\t")[0])
    live = terminal = 0
    gaps = []
    for r in rows:
        if family(r.get("status")) in TERMINAL:
            terminal += 1
            continue
        live += 1
        missing = []
        if not (r.get("integrator") or "").strip():
            missing.append("integrator")
        if not (r.get("target_tree") or "").strip():
            missing.append("target_tree")
        if not landing_control(r):
            missing.append("landing_control")
        if missing:
            gaps.append((r, ",".join(missing)))
    # A gap is red when the card is new, or when a baselined card was sent on or after the schema date. A gap on a card sent
    # before it is history, and a gate that reports history as debt is a gate nobody reads.
    red = []
    baselined = 0
    for r, missing in gaps:
        card = r.get("card", "")
        dispatched = (r.get("dispatched_at") or "").strip()
        date_in_status = re.search(r"20[0-9]{2}-[0-9]{2}-[0-9]{2}", r.get("status") or "")
        sent_on = dispatched[:10] or (date_in_status.group(0) if date_in_status else "")
        sent = family(r.get("status")) in SENT or bool(dispatched)
        sent_after_schema = sent and (not sent_on or sent_on >= SCHEMA_FROM)
        if card in baseline and not sent_after_schema:
            baselined += 1
            print("BASELINED %s %s" % (card, missing))
        else:
            red.append(card)
            print("%s %s %s" % ("SENT_AFTER_SCHEMA" if sent_after_schema else "MISSING", card, missing))
    print("CARD_ROUTING rows=%d terminal=%d live=%d gaps=%d baselined=%d red=%d"
          % (len(rows), terminal, live, len(gaps), baselined, len(red)))
    return 1 if red else 0


if __name__ == "__main__":
    sys.exit(main())
