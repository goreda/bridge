#!/usr/bin/env python3
"""The two stamps on a croupier row stay apart, and neither is a number read off git.

placed_at is when the row was written. repointed_at is when the row was re-pointed to the commit that
carries its bytes now. A row that carries both must have placed_at strictly earlier than repointed_at:
if the two are equal, a re-point wrote the placement stamp, which is exactly the regression this gate
exists for - a byte rewrite by a later commit is not a placement (docs/feed/PLACED-COLUMNS.md).

This is a ledger gate, not a writer gate: it reads the file, so it catches the mutant, a hand edit and a
bad migration the same way. tools/test-check-stamps.py proves it goes red on a writer that writes
repointed_at into placed_at.

Prints one line per finding and one summary line:

    STAMP_SAME_INSTANT <path> placed_at == repointed_at (<stamp>)
    STAMP_ORDER <path> repointed_at < placed_at (<repointed> < <placed>)
    STAMP_UNPARSED <path> <column> <value>
    STAMP_NO_COLUMNS <path> has no <column> column
    STAMP_EMPTY <path> has no rows
    STAMP_OK <n> row(s), <m> with repointed_at

Exit 0 only when every row's stamps are readable and in order. An empty ledger is a broken measurement,
not a clean one (rule 129).
"""
import argparse
import os
import sys
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEDGER = os.path.join(ROOT, "docs", "CROUPIER.tsv")
NEEDED = ("path", "placed_at", "repointed_at")


def parse(text):
    for fmt in ("%Y-%m-%dT%H:%M:%S%z", "%Y-%m-%dT%H:%M:%S"):
        try:
            return datetime.strptime(text, fmt)
        except ValueError:
            continue
    return None


def main(argv):
    ap = argparse.ArgumentParser(description="the two stamps on a croupier row stay apart")
    ap.add_argument("--ledger", default=LEDGER)
    a = ap.parse_args(argv)

    if not os.path.isfile(a.ledger):
        print("STAMP_FAIL no ledger at %s" % a.ledger)
        return 1
    lines = open(a.ledger, encoding="utf-8").read().splitlines()
    if not lines:
        print("STAMP_EMPTY %s holds no rows - an empty ledger is not a clean one" % a.ledger)
        return 1
    # 2027-01-02: the header is the first line that is neither blank nor a comment. docs/CROUPIER.tsv has carried a
    # 32-line DECLARATION block above its header since 2026-12-28, and reading lines[0] made this gate unable to open
    # the ledger at all - it printed STAMP_NO_COLUMNS against every column it asked for. The same rule now lives in
    # tools/place-row.py, which had the same defect on the write side.
    start = 0
    while start < len(lines) and (not lines[start].strip() or lines[start].lstrip().startswith("#")):
        start += 1
    head = lines[start].split("\t") if start < len(lines) else []
    missing = [c for c in NEEDED if c not in head]
    if missing:
        for c in missing:
            print("STAMP_NO_COLUMNS %s has no %s column" % (a.ledger, c))
        return 1
    i = {c: head.index(c) for c in NEEDED}
    # A comment or a blank line inside the table is not a row. Reading them as rows is what made the declaration
    # block print 33 STAMP_UNPARSED findings the first time this gate could open the file at all (2027-01-02).
    rows = [ln.split("\t") for ln in lines[start + 1:]
            if ln.strip() and not ln.lstrip().startswith("#")]
    if not rows:
        print("STAMP_EMPTY %s holds no rows - an empty ledger is not a clean one" % a.ledger)
        return 1

    bad = 0
    with_rep = 0
    for r in rows:
        path = r[i["path"]] if len(r) > i["path"] else "(no path)"
        placed_txt = r[i["placed_at"]].strip() if len(r) > i["placed_at"] else ""
        rep_txt = r[i["repointed_at"]].strip() if len(r) > i["repointed_at"] else ""
        placed = parse(placed_txt) if placed_txt else None
        if placed is None:
            print("STAMP_UNPARSED %s placed_at %s" % (path, placed_txt or "(empty)"))
            bad += 1
        if not rep_txt:
            continue
        with_rep += 1
        rep = parse(rep_txt)
        if rep is None:
            print("STAMP_UNPARSED %s repointed_at %s" % (path, rep_txt))
            bad += 1
            continue
        if placed is not None and rep == placed:
            print("STAMP_SAME_INSTANT %s placed_at == repointed_at (%s)" % (path, rep_txt))
            bad += 1
        elif placed is not None and rep < placed:
            print("STAMP_ORDER %s repointed_at < placed_at (%s < %s)" % (path, rep_txt, placed_txt))
            bad += 1
    print("STAMP_OK %d row(s), %d with repointed_at%s"
          % (len(rows), with_rep, "" if not bad else " - %d finding(s)" % bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
