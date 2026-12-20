#!/usr/bin/env python3
"""Write one row into the croupier ledger, or re-point a row that is already there.

Two stamps, each written by the event that causes it and never derived from a commit date:

  placed_at     when the row was written. Set on place, and only on place.
  repointed_at  when the row was re-pointed to the commit that carries its bytes now. Set on re-point,
                and a re-point never touches placed_at.

Why: a commit that rewrites a packet file's bytes - a privacy cleanup, a whitespace fix, a comment - used
to move placed_at with it, because placed_at was read off the committer date of the carrying commit. On
2026-12-20 that made 19 frozen cards read as freshly placed (docs/feed/PLACED-COLUMNS.md, "a re-pin is
not a placement"). A placement is a written record of an event, not a number derived from git, and the
same holds for a re-point.

The named commit (`source repo@sha`) still has to carry the bytes; that is verification, not a stamp, and
it is checked by tools/verify-croupier.py.

Usage:
    tools/place-row.py --action place   --path <path> --source <repo@sha> --card <card>
    tools/place-row.py --action repoint --path <path> --source <repo@sha>
    tools/place-row.py --action repoint --path <path> --source <repo@sha> --again   # a second re-point

--now <stamp> fixes the clock, for the test. Exit 1 on a refusal, and the refusal names its reason.
"""
import argparse
import os
import sys
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEDGER = os.path.join(ROOT, "docs", "CROUPIER.tsv")
COLS = ["path", "source repo@sha", "card", "placed_at", "pulled_at", "deleted_at", "placement", "repointed_at"]


def stamp(explicit):
    if explicit:
        return explicit
    return datetime.now().astimezone().replace(microsecond=0).isoformat()


def read_ledger(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    if not lines:
        print("STAMP_FAIL empty ledger at %s - a row cannot be written into nothing" % path)
        raise SystemExit(1)
    head = lines[0].split("\t")
    missing = [c for c in COLS if c not in head]
    if missing:
        print("STAMP_FAIL %s has no %s column" % (path, ", ".join(missing)))
        raise SystemExit(1)
    rows = [ln.split("\t") for ln in lines[1:] if ln.strip()]
    for r in rows:
        while len(r) < len(head):
            r.append("")
    return head, rows


def write_ledger(path, head, rows):
    out = ["\t".join(head)]
    out += ["\t".join(r) for r in rows]
    open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")


def main(argv):
    ap = argparse.ArgumentParser(description="place a row, or re-point one that exists")
    ap.add_argument("--action", choices=("place", "repoint"), required=True)
    ap.add_argument("--path", required=True, help="the file the row is about, as the ledger spells it")
    ap.add_argument("--source", required=True, help="repo@sha that carries those bytes now")
    ap.add_argument("--card", default="", help="the card the file answers; required on place")
    ap.add_argument("--now", default="", help="the stamp to write, for a fixed clock")
    ap.add_argument("--again", action="store_true", help="a second re-point of a row that already has one")
    ap.add_argument("--ledger", default=LEDGER)
    a = ap.parse_args(argv)

    head, rows = read_ledger(a.ledger)
    i = {c: head.index(c) for c in COLS}
    hits = [r for r in rows if r[i["path"]] == a.path]
    when = stamp(a.now)

    if a.action == "place":
        if hits:
            print("STAMP_ROW_EXISTS %s already has a row; a re-point writes repointed_at, not a second row"
                  % a.path)
            return 1
        if not a.card:
            print("STAMP_NO_CARD %s needs --card to be placed" % a.path)
            return 1
        row = [""] * len(head)
        row[i["path"]] = a.path
        row[i["source repo@sha"]] = a.source
        row[i["card"]] = a.card
        row[i["placed_at"]] = when
        rows.append(row)
        write_ledger(a.ledger, head, rows)
        print("STAMP_PLACED %s placed_at=%s" % (a.path, when))
        return 0

    if not hits:
        print("STAMP_NO_ROW %s has no row to re-point; a new file is placed, not re-pointed" % a.path)
        return 1
    if len(hits) > 1:
        print("STAMP_TWO_ROWS %s has %d rows; one row per file" % (a.path, len(hits)))
        return 1
    row = hits[0]
    if not row[i["placed_at"]].strip():
        print("STAMP_NO_PLACED %s has no placed_at; a re-point cannot stand in for a placement" % a.path)
        return 1
    if row[i["repointed_at"]].strip() and not a.again:
        print("STAMP_ALREADY_REPOINTED %s was re-pointed at %s; --again names a second re-point"
              % (a.path, row[i["repointed_at"]]))
        return 1
    placed_before = row[i["placed_at"]]
    row[i["source repo@sha"]] = a.source
    row[i["repointed_at"]] = when
    if row[i["placed_at"]] != placed_before:
        print("STAMP_MOVED_PLACED %s: the re-point touched placed_at, which it never may" % a.path)
        return 1
    write_ledger(a.ledger, head, rows)
    print("STAMP_REPOINTED %s placed_at=%s repointed_at=%s"
          % (a.path, placed_before, row[i["repointed_at"]]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
