#!/usr/bin/env python3
"""A row may not claim a card landed while its landing_commit is empty.

Main, 2026-12-24 02:21: the claim and the evidence live on the same row. A status that says "landed in gorav main"
with an empty `landing_commit` tells the next reader the card is in the product and gives them nothing to check it
against, which is the shape that produced four rows on 2026-12-24 (0557 and 0602, two rows each).

This is a control, not a count: it prints one warning per row and exits 0, so a row written wrong is visible on every
precut run instead of passing silently. A row that declares `landing target: private` is exempt - a private landing has
no public commit to name (rule 187).
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
# 2026-12-25: the pattern had no left boundary and no negation, so it read two honest rows as claims:
# "Not landed on main" (row 1009) matched "landed on", and "returned-unlanded in-repair" (row 1022) matched
# "landed in" inside the word "unlanded". Both were printed as LANDING_CLAIM_NO_COMMIT, which is a false
# accusation against a row that says the opposite. The claim is a whole word, and it is not a claim when the
# word before it negates it - so the boundary is explicit and a match preceded by not/never/no is skipped.
CLAIM = re.compile(r"\blanded (in|as|on|and verified)\b", re.I)
NEGATED = re.compile(r"\b(not|never|no|nothing|nor)\s+(\w+\s+){0,2}$", re.I)
PRIVATE = re.compile(r"landing target:\s*private", re.I)
# A row that hands the card on to a later revision ("superseded by r4") and names the packet is telling the
# reader where the work went, not that anything landed (main, 2026-12-24).
SUPERSEDED = re.compile(r"superseded by r\w+", re.I)
PACKET_PATH = re.compile(r"packets/[\w.-]+/[\w.-]+")


def main():
    path = ROOT / "docs" / "DISPATCH.tsv"
    lines = [l for l in path.read_text(encoding="utf-8").split("\n") if l.strip()]
    head = lines[0].split("\t")
    idx = {name: n for n, name in enumerate(head)}
    warn = 0
    for n, line in enumerate(lines[1:], 2):
        c = line.split("\t")
        if len(c) != len(head):
            continue
        st = c[idx["status"]]
        if c[idx["landing_commit"]].strip() or PRIVATE.search(st):
            continue
        if SUPERSEDED.search(st) and PACKET_PATH.search(st):
            continue
        claim = CLAIM.search(st)
        if claim and not NEGATED.search(st[:claim.start()]):
            warn += 1
            print("LANDING_CLAIM_NO_COMMIT %s (row %d)" % (c[0], n))
    print("LANDING_CLAIM rows=%d warnings=%d" % (len(lines) - 1, warn))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
