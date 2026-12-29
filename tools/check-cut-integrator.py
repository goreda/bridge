#!/usr/bin/env python3
"""Refuse a cut whose card names no integrator and no target tree.

Why: on 2026-12-25 the ledger carried 119 `returned-unlanded` rows and every one of them was older than 24 hours - a card
came back from a lab and nobody's name was on the landing. A return whose integrator was never recorded is a return nobody
pays for, and the place to catch it is the cut, not the return. So this gate refuses a row that has no `integrator` and no
`target_tree` while the card is live, and it names the two cells it wants.

A row is live when its status is not terminal (withdrawn, dropped, closed, superseded, retired, not-a-card, invalid-packet,
not-a-card-directory). Blank means empty or `-`: a dash is not an answer.

Usage:
  python3 tools/check-cut-integrator.py              # every live row in docs/DISPATCH.tsv
  python3 tools/check-cut-integrator.py --changed     # only cards whose packet directory this diff touches
  python3 tools/check-cut-integrator.py --card NAME   # one card
"""
import csv
import subprocess
import sys

import gatebase

TERMINAL = ("withdrawn", "dropped", "closed", "superseded", "retired", "not-a-card", "invalid-packet")


def blank(v):
    return v.strip() in ("", "-", "\u2014")


def changed_cards():
    """(cards to ask, pairs excused by their cut date). A touched card is not a new cut.

    `--changed` answered "which cards does this diff touch" and called the answer "new cuts", so adding a MANIFEST.tsv
    today to a card cut on 10 December demanded an integrator for a card nobody had just cut (main, 2026-12-29). The cut
    date is the packet directory's own batch date, read in one place: gatebase.cut_date.
    """
    out = subprocess.run(["git", "diff", "--name-only", "HEAD"], capture_output=True, text=True).stdout
    cards = set()
    excused = []
    for p in out.split("\n"):
        parts = p.split("/")
        if len(parts) >= 3 and parts[0] == "packets":
            if gatebase.is_new_cut(parts[1]):
                cards.add(parts[2])
            elif (parts[1], parts[2]) not in excused:
                excused.append((parts[1], parts[2]))
    return cards, excused


def main(argv):
    only = None
    if "--changed" in argv:
        only, excused = changed_cards()
        # Excused BY NAME, never silently: a card this gate did not ask is a fact a reader has to be able to see.
        for d, card in excused:
            print("CUT_INTEGRATOR_BASELINED_BY_DATE %s: cut %s, before %s when the rule came in, so this gate did not "
                  "ask it for an integrator" % (card, gatebase.cut_date(d), gatebase.CUT_RULE_FROM))
    if "--card" in argv:
        only = {argv[argv.index("--card") + 1]}
    rows = list(csv.reader(open("docs/DISPATCH.tsv", encoding="utf-8"), delimiter="\t"))
    h = rows[0]
    si, ii, ti = h.index("status"), h.index("integrator"), h.index("target_tree")
    findings = []
    for r in rows[1:]:
        if not r or len(r) <= max(si, ii, ti):
            continue
        card = r[0].strip()
        if only is not None and card not in only:
            continue
        if r[si].strip().lower().startswith(TERMINAL):
            continue
        missing = [name for name, v in (("integrator", r[ii]), ("target_tree", r[ti])) if blank(v)]
        if missing:
            findings.append((card, missing))
    for card, missing in findings:
        print("CUT_INTEGRATOR_MISSING %s: %s" % (card, ", ".join(missing)))
    if findings:
        print("CUT_INTEGRATOR findings=%d" % len(findings))
        return 1
    print("CUT_INTEGRATOR findings=0")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
