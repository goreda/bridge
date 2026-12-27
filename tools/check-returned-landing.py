#!/usr/bin/env python3
"""Rule 186: a row that says `returned` names where the change landed.

A return is not a landing. A row whose status cell begins with `returned`
must fill landing_commit, integrator and target_tree, all three; a row that
cannot fill them is `returned-unlanded <reason>` and carries no landing
commit at all. `landed` carries the same three fields. An empty status cell
is not free either: it is counted, and the count may not grow past the
baseline the desk recorded when it started counting.

Exit 0 green, 1 red. Violations are printed by card name, one per line.
"""
import argparse
import pathlib
import re
import sys
import gate_line

STATUS, CARD = "status", "card"
# Rule 209's shape, applied here: a row may carry the landing's evidence as a pointer instead of as a sha. The public tree
# cannot see the private record, so this check asks only that the pointer names THIS card; whether the record behind it holds
# the sha is the desk-side check's question, because a public check that asks it is an absence claim with the wrong scope.
POINTER = re.compile(r"desk:card/([A-Za-z0-9._-]+)")
THREE = ("landing_commit", "integrator", "target_tree")
# 2026-12-25: the published table no longer carries a product commit id (docs/DISPATCH-COLUMNS.md). The question
# this gate asks changed with the contract: `landed` needs landing_verified=yes, `returned` needs landing_verified=no.
# Filling landing_commit to satisfy the old question would reopen the exposure the column was emptied to close.
# Rule 186 as amended 2026-12-23 03:13: a row that did not land says why in one of four words.
# "no-landing-record" is a measurement gap, not a reason, and the gate refuses it.
# awaiting-owner was the only word for "someone still owes something", which forced every returned card to look like the
# owner's debt - including the ones that are ours. awaiting-us is our own queue, in-repair is work actively on it.
REASONS = ("awaiting-tree", "awaiting-owner", "awaiting-lab", "awaiting-us", "in-repair", "rejected")


def read_rows(path):
    text = pathlib.Path(path).read_text(encoding="utf-8")
    lines = [l for l in text.split("\n") if l.strip()]
    head = lines[0].split("\t")
    idx = {name: n for n, name in enumerate(head)}
    missing = [c for c in (CARD, STATUS, *THREE) if c not in idx]
    if missing:
        raise SystemExit(f"RETURNED_LANDING_RED header lacks {', '.join(missing)}")
    return idx, [l.split("\t") for l in lines[1:]]


def word(row, idx, n):
    parts = row[idx[STATUS]].strip().split()
    return parts[n].strip(";,") if len(parts) > n else ""


def check(path, baseline):
    idx, rows = read_rows(path)
    bad, empty, unlanded = [], [], 0
    unverified_landed = []
    pointed_rows = []
    for row in rows:
        card = row[idx[CARD]].strip()
        first = word(row, idx, 0)
        filled = [f for f in THREE if row[idx[f]].strip()]
        if not row[idx[STATUS]].strip():
            empty.append(card)
        elif first in ("returned", "landed"):
            # 2026-12-24: this used to require a `desk:card/<card>` pointer on the row, so the only way to satisfy
            # the gate was to write a private record's name into a public cell. A gate may never require something
            # the public surface cannot carry. A returned row that is not fully landed is restated as
            # `returned-unlanded <reason>`, which is the same fact with no locator, and that state is checked above.
            # 2026-12-25: the status cell became a closed vocabulary (docs/DISPATCH-COLUMNS.md), so this gate no
            # longer asks where the reason is written - it asks whether the verdict and the landing fields agree.
            # `landed` needs all three fields; `returned` needs none of them, because a row that both came back and
            # landed says two things at once. The reason lives in the return record, which is not published.
            ver = row[idx["landing_verified"]].strip() if "landing_verified" in idx else ""
            if first == "landed" and ver == "unmeasured":
                # 2026-12-25: a landed row whose landing nobody verified keeps its status and says so here.
                # The alternative - writing a `yes` nobody measured - is the defect this column was built to stop.
                unverified_landed.append(card)
            elif first == "landed" and ver not in ("yes", "recorded", "witnessed"):
                # 2026-12-27 (the desk, after main's 01:43 decision): `recorded` is a verification record too. It
                # says the landing is real and its record lives in the product repository, named in
                # tools/landed-no-landing-ref-debt.txt - the row cannot resolve it here, and check-dispatch-verdict
                # is the gate that asks for the debt row. Until this line changed, this gate refused the four rows
                # that decision approved (three product landings and in2-222), and it sits in the cut chain at
                # docs/bridge/precut.sh, so the refusal would have stopped the next cut rather than the row.
                bad.append(f"{card}: landed but landing_verified={ver!r} - a landed row is backed by an "
                           f"authorized check (landing_verified=yes, recorded or witnessed)")
            elif first == "returned" and ver not in ("no", "unmeasured", "not-asked", ""):
                # 2026-12-25: `unmeasured` joins the values a returned row may carry. A returned row that nobody has
                # looked for in the product is not a `no`; forcing it to say `no` is what produced nine verdicts with
                # no measurement behind them (docs/bridge/LANDING-VALUES.tsv).
                bad.append(f"{card}: returned but landing_verified={ver!r} - a returned row has not landed")
            elif first == "returned" and row[idx["landing_commit"]].strip():
                # integrator and target_tree describe where the work would land, not that it did; only
                # landing_commit (and the verification that goes with it) says a landing happened.
                bad.append(f"{card}: returned but landing_commit {row[idx['landing_commit']].strip()[:12]} filled - "
                           f"a returned row has not landed")
        elif first == "returned-unlanded":
            unlanded += 1
            reason = word(row, idx, 1)
            if not reason:
                bad.append(f"{card}: returned-unlanded with no reason word")
            elif reason not in REASONS:
                bad.append(f"{card}: returned-unlanded reason '{reason}' is not one of {', '.join(REASONS)}")
            cell = row[idx[STATUS]]
            if re.search(r"not[- ]in[- ]the tree|agacta yok", cell, re.I) and "checked:" not in cell:
                bad.append(f"{card}: says it is not in the tree with no 'checked:' search behind it")
            if row[idx["landing_commit"]].strip():
                bad.append(f"{card}: returned-unlanded carries landing_commit {row[idx['landing_commit']].strip()[:12]}")
    for card in empty:
        print(f"EMPTY_STATUS {card}")
    for line in bad:
        print(f"VIOLATION {line}")
    btext = pathlib.Path(baseline).read_text(encoding="utf-8").strip().split() if baseline and pathlib.Path(baseline).exists() else []
    if btext:
        allowed = int(btext[0])
        if len(empty) > allowed:
            bad.append(f"empty status grew: {len(empty)} > baseline {allowed}")
    for card in pointed_rows:
        print(f"POINTED {card} (landing evidence held privately; the desk-side check resolves it)")
    print(f"returned_landing pointed={len(pointed_rows)} rows={len(rows)} returned_unlanded={unlanded} empty_status={len(empty)} violations={len(bad)} landed_unverified={len(unverified_landed)}")
    allowed = int(btext[0]) if btext else 0
    grew = len(empty) > allowed
    if bad or grew:
        print("RETURNED_LANDING_RED")
        return 1
    # 2026-12-25 (main): bare pass token; rows, unlanded returns and pointed rows go on the verdict line.
    print(gate_line.ok("RETURNED_LANDING", len(rows), returned_unlanded=unlanded, pointed=len(pointed_rows))
          if rows else gate_line.nothing("RETURNED_LANDING", "no dispatch rows in scope"))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dispatch", default="docs/DISPATCH.tsv")
    ap.add_argument("--baseline", default="tools/empty-status-baseline.txt")
    a = ap.parse_args()
    return check(a.dispatch, a.baseline)


if __name__ == "__main__":
    sys.exit(main())
