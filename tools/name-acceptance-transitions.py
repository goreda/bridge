#!/usr/bin/env python3
"""name-acceptance-transitions.py - every row that moved into `unrecorded` must have a record that names it.

    name-acceptance-transitions.py --repo <clone> --from <rev> --to <rev> \
        --lost docs/bridge/ACCEPTANCE-LOST.md --named <tsv>...

Why this exists: `docs/DISPATCH.tsv` carries an `acceptance` column, and a row's acceptance can change without any new
measurement - a commit rewrites the cell and the counter moves. Measured 2026-12-27 20:34 over the previous 24 hours:
rows 1057 -> 1061 (+4) while `unrecorded` went 790 -> 838 (+48). Forty-eight rows changed state, four rows appeared.
The 28 cards from the 2026-12-26 `accepted` split are named in `docs/bridge/ACCEPTANCE-LOST.md`; six more cards (16
rows) were moved by the rule that made the acceptance cell follow the status, and nothing named them.

What it prints, one line per card that gained an `unrecorded` row:

    TRANSITION <card> rows=<n> from=<values> by=<commit> <NAMED|UNNAMED> <where>

and a summary:

    ACCEPTANCE_TRANSITIONS from=<rev> to=<rev> gained=<rows> cards=<n> named=<n> unnamed=<n>
    ACCEPTANCE_TRANSITIONS_OK / ACCEPTANCE_TRANSITIONS_UNNAMED

A named card is one whose name appears in a record: `--lost` reads the markdown table rows (`| \`card\` | ...`), and
each `--named` file is a TSV with a `card` column. Exit 0 only when every gained row is named; exit 2 when one is not,
which is the state this tool was written in and the reason it can fail.
"""
import argparse
import collections
import os
import re
import subprocess
import sys


def sh(args, cwd):
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True).stdout


def per_card(repo, rev):
    txt = sh(["git", "show", "%s:docs/DISPATCH.tsv" % rev], repo)
    lines = txt.split("\n")
    if not lines or not lines[0]:
        return None, "no docs/DISPATCH.tsv at %s" % rev
    hdr = lines[0].split("\t")
    if "acceptance" not in hdr:
        return None, "no acceptance column at %s" % rev
    ic, ia = hdr.index("card"), hdr.index("acceptance")
    out = collections.defaultdict(list)
    for ln in lines[1:]:
        if not ln.strip():
            continue
        f = ln.split("\t")
        out[f[ic] if len(f) > ic else ""].append(f[ia].strip() if len(f) > ia else "")
    return out, ""


def commits_between(repo, a, b):
    out = sh(["git", "log", "--format=%h", "--reverse", "%s..%s" % (a, b), "--", "docs/DISPATCH.tsv"], repo)
    return [l.strip() for l in out.split("\n") if l.strip()]


def lost_cards(path):
    names = set()
    if not path or not os.path.isfile(path):
        return names
    for ln in open(path, encoding="utf-8"):
        m = re.match(r"^\|\s*`([^`]+)`", ln.strip())
        if m:
            names.add(m.group(1))
    return names


def named_cards(paths):
    names = set()
    for p in paths:
        if not os.path.isfile(p):
            continue
        lines = open(p, encoding="utf-8").read().split("\n")
        if not lines or "\t" not in lines[0]:
            continue
        hdr = lines[0].split("\t")
        if "card" not in hdr:
            continue
        i = hdr.index("card")
        for ln in lines[1:]:
            f = ln.split("\t")
            if len(f) > i and f[i].strip():
                names.add(f[i].strip())
    return names


CONTRADICTION = ("a row whose verdict_source names a record while its acceptance cell says nobody classified it")


def contradictions(repo, rev, path='docs/DISPATCH.tsv'):
    """Rows that name their own record and still say unrecorded. Two rows do it today; they are flagged, not edited."""
    out = subprocess.run(['git', '-C', repo, 'show', '%s:%s' % (rev, path)], capture_output=True, text=True)
    if out.returncode != 0:
        return None
    lines = out.stdout.splitlines()
    if not lines:
        return None
    hdr = lines[0].split('\t')
    for col in ('card', 'verdict_source', 'acceptance'):
        if col not in hdr:
            return None
    i_c, i_v, i_a = hdr.index('card'), hdr.index('verdict_source'), hdr.index('acceptance')
    rows = []
    for line in lines[1:]:
        p = line.split('\t')
        if len(p) <= max(i_c, i_v, i_a):
            continue
        if p[i_v].strip().lower() == 'record' and p[i_a].strip().lower() == 'unrecorded':
            rows.append(p[i_c])
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--from", dest="rev_from", required=True)
    ap.add_argument("--to", dest="rev_to", required=True)
    ap.add_argument("--lost", default="")
    ap.add_argument("--named", action="append", default=[])
    a = ap.parse_args()

    base, why = per_card(a.repo, a.rev_from)
    if base is None:
        print("ACCEPTANCE_TRANSITIONS_UNMEASURED %s" % why)
        return 2
    seq = [(a.rev_from, base)]
    for c in commits_between(a.repo, a.rev_from, a.rev_to):
        m, why = per_card(a.repo, c)
        if m is None:
            print("ACCEPTANCE_TRANSITIONS_UNMEASURED %s" % why)
            return 2
        seq.append((c, m))
    top = sh(["git", "rev-parse", "--short", a.rev_to], a.repo).strip()
    now = per_card(a.repo, a.rev_to)[0]

    known = lost_cards(a.lost) | named_cards(a.named)
    gained = collections.OrderedDict()
    for card, vals in now.items():
        d = vals.count("unrecorded") - base.get(card, []).count("unrecorded")
        if d > 0:
            gained[card] = d

    named = unnamed = rows_named = rows_unnamed = 0
    for card, d in gained.items():
        prev = base.get(card, [])
        by = ""
        for rev, m in seq[1:]:
            vals = m.get(card, [])
            if vals.count("unrecorded") > prev.count("unrecorded"):
                by = rev
                break
            prev = vals
        before = [v for v in base.get(card, []) if v != "unrecorded"] or ["(new row)"]
        is_named = card in known
        if is_named:
            named += 1
            rows_named += d
        else:
            unnamed += 1
            rows_unnamed += d
        print("TRANSITION %s rows=%d from=%s by=%s %s %s"
              % (card, d, ",".join(before), by or "?", "NAMED" if is_named else "UNNAMED",
                 a.lost if is_named and card in lost_cards(a.lost) else ("named list" if is_named else "-")))
    print("ACCEPTANCE_TRANSITIONS from=%s to=%s gained=%d cards=%d named_cards=%d named_rows=%d "
          "unnamed_cards=%d unnamed_rows=%d"
          % (a.rev_from[:9], top, sum(gained.values()), len(gained), named, rows_named, unnamed, rows_unnamed))
    if unnamed:
        print("ACCEPTANCE_TRANSITIONS_UNNAMED %d row(s) in %d card(s) moved into unrecorded and no record names them"
              % (rows_unnamed, unnamed))
        return 2
    print("ACCEPTANCE_TRANSITIONS_OK every gained row is named in a record")
    found = contradictions(a.repo, top)
    if found is None:
        print("ACCEPTANCE_CONTRADICTION unmeasured: the ledger or its columns could not be read at %s" % top[:9])
    else:
        for card in found:
            print("ACCEPTANCE_CONTRADICTION card=%s verdict_source=record acceptance=unrecorded - the row names its "
                  "own record and still says nobody classified it" % card)
        print("ACCEPTANCE_CONTRADICTION rows=%d" % len(found))
    return 0


if __name__ == "__main__":
    sys.exit(main())
