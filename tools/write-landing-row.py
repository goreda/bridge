#!/usr/bin/env python3
"""write-landing-row.py - write a landing into the ledger from what was measured, not from what was typed.

    write-landing-row.py --dispatch docs/DISPATCH.tsv --card <card> --commit <sha> --witness "<the line the witness printed>"

Why this exists: `docs/DISPATCH.tsv` line 949 says `landed`, `landing_verified=witnessed`, and its `landing_commit`
is empty. A typed status is a claim; the tree is evidence. So the two cells that carry evidence are written here and
only from evidence:

    landing_commit     the commit the landing resolved at
    landing_verified   `witnessed` only when the witness line carries `fail=0`; otherwise `landed-unverified`, which
                       is not a landing and stays in tools/landed-no-landing-ref-debt.txt

A witness that says anything else - an exit code, a summary without `fail=`, nothing at all - is `landed-unverified`.
The line is read, not the exit code, for the reason the packets' own LANDING.txt files give: an exit code can be
swallowed by a pipe, a wrapper or a `|| true`; the line cannot.

Per rule 23:

    verdict=<OK|RED|GAP> landing_row card=<card> commit=<sha> verified=<witnessed|landed-unverified> base=<blob of DISPATCH.tsv before the write>
"""
import argparse
import hashlib
import os
import sys

import clearance_state as cs  # tools/ is the script directory

COLUMNS = None


def load(path):
    with open(path, encoding="utf-8") as fh:
        lines = fh.read().split("\n")
    header = lines[0].split("\t")
    return header, lines


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dispatch", required=True)
    ap.add_argument("--card", required=True)
    ap.add_argument("--commit", required=True)
    ap.add_argument("--witness", required=True)
    ap.add_argument("--baseline", default="", help="baseline_established on a first landing, empty otherwise")
    ap.add_argument("--write", action="store_true", help="write the file; without it this is a dry run")
    a = ap.parse_args()

    if not os.path.isfile(a.dispatch):
        print("verdict=GAP landing_row card=%s reason=no-dispatch-file base=none" % a.card)
        return 2
    header, lines = load(a.dispatch)
    for needed in ("card", "landing_commit", "landing_verified"):
        if needed not in header:
            print("verdict=GAP landing_row card=%s reason=no-%s-column base=none" % (a.card, needed))
            return 2
    i_card = header.index("card")
    i_commit = header.index("landing_commit")
    i_ver = header.index("landing_verified")
    i_base = header.index("baseline") if "baseline" in header else None
    if a.baseline and i_base is None:
        print("verdict=GAP landing_row card=%s reason=no-baseline-column base=none" % a.card)
        return 2
    before = hashlib.sha256(open(a.dispatch, "rb").read()).hexdigest()[:12]
    # The row this writes may carry a legacy cell. The write changes the row's line, so the legacy binding the
    # column gate knows is about to point at a line that no longer exists: the writer brings the cell up to the
    # contract here (or moves the binding), so the gate does not go red for a reason unrelated to the landing.
    original = list(lines)

    verified = "witnessed" if ("fail=0" in a.witness and "RECEIPT" in a.witness.upper()) else "landed-unverified"
    hit = 0
    for n, line in enumerate(lines[1:], start=2):
        cells = line.split("\t")
        if len(cells) <= max(i_card, i_commit, i_ver) or cells[i_card] != a.card:
            continue
        hit += 1
        old_commit, old_ver = cells[i_commit], cells[i_ver]
        cells[i_commit] = a.commit
        cells[i_ver] = verified
        if a.baseline and i_base is not None:
            # The first landing is recorded in the row, not announced on stdout: a printed line scrolls away and the
            # next reader of the ledger sees nothing (main, 2026-12-27 20:22).
            if len(cells) <= i_base:
                cells += [""] * (i_base + 1 - len(cells))
            cells[i_base] = a.baseline
        lines[n - 1] = "\t".join(cells)
        print("ROW %s line=%d landing_commit %r -> %r landing_verified %r -> %r"
              % (a.card, n, old_commit, cells[i_commit], old_ver, cells[i_ver]))
    if hit == 0:
        print("verdict=GAP landing_row card=%s reason=no-row base=%s" % (a.card, before))
        return 1
    if hit > 1:
        print("verdict=RED landing_row card=%s reason=%d-rows base=%s" % (a.card, hit, before))
        return 1
    lines, legacy = cs.carry_legacy(original, lines)
    if a.write:
        tmp = a.dispatch + ".tmp"
        with open(tmp, "w", encoding="utf-8") as fh:
            fh.write("\n".join(lines))
        os.replace(tmp, a.dispatch)
        after = hashlib.sha256(open(a.dispatch, "rb").read()).hexdigest()[:12]
    else:
        after = before
    print(cs.legacy_report("LANDING_WRITE", legacy))
    print("verdict=OK landing_row card=%s commit=%s verified=%s base=%s after=%s write=%s"
          % (a.card, a.commit, verified, before, after, "yes" if a.write else "dry-run"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
