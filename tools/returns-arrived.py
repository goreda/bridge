#!/usr/bin/env python3
"""Returns that arrived, counted from the written record and from nowhere else.

Why this exists (main, 2026-12-24, and again 2026-12-31 10:53). The weekly custody check compared a count of lab returns
with the custody inventory. The count used to come from `returns/<card>/` directories, and that number falls for a reason
that has nothing to do with returns: a privacy sweep empties a directory and git does not keep empty directories, so the
count drops while nothing changed about the work. Acceptance is a WRITTEN record, not the existence of a directory.

So the population is one column: `returned_at` in docs/DISPATCH.tsv, written when a return arrives - by
tools/return-to-custody.py on the path that pushes it to custody, or by its --record-only path when the return was
stored by hand somewhere the tool cannot push from. This tool reads that column and nothing else, and it does not look at
returns/ at all: the seed test for that is in tools/test-returns-arrived.py (a return directory that exists with no
column, and a column that survives the directory being deleted).

    python3 tools/returns-arrived.py [--since YYYY-MM-DD] [--dispatch PATH]

One line out: RETURNS_ARRIVED n=<n> since=<date> cards=<a,b,c> source=<column read>
"""
import argparse
import datetime
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--since", help="YYYY-MM-DD; default is seven days before today")
    ap.add_argument("--dispatch", help="the ledger to read (the self-test points this at a fixture)")
    a = ap.parse_args()
    since = a.since or (datetime.date.today() - datetime.timedelta(days=7)).isoformat()
    path = pathlib.Path(a.dispatch) if a.dispatch else (ROOT / "docs" / "DISPATCH.tsv")
    if not path.is_file():
        print("RETURNS_ARRIVED_NOT_MEASURED ledger=%s is not there" % path)
        return 2
    lines = path.read_text(encoding="utf-8").split("\n")
    header = lines[0].split("\t")
    if "returned_at" not in header:
        print("RETURNS_ARRIVED_NOT_MEASURED ledger=%s carries no returned_at column, so arrivals cannot be counted "
              "from the record" % path)
        return 2
    col = header.index("returned_at")
    cards = []
    for line in lines[1:]:
        f = line.split("\t")
        if len(f) <= col:
            continue
        when = f[col].strip()
        if when and when[:10] >= since:
            cards.append((when, f[0]))
    cards.sort()
    print("RETURNS_ARRIVED n=%d since=%s cards=%s source=%s column=returned_at - counted from the written record, and "
          "returns/ directories are not read at all"
          % (len(cards), since, ",".join(c for _, c in cards) or "none", path.name))
    for when, card in cards:
        print("  %s  %s" % (when[:19], card))
    return 0


if __name__ == "__main__":
    sys.exit(main())
