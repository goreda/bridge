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

A value that would break the table is refused, not written. A field carrying a tab becomes two cells and a
field carrying a line break becomes two lines, and either one makes the file say something no reader asked
for. On 2026-12-23 the source of a row was built from `git rev-parse HEAD -- <path>`, which prints the commit,
then `--`, then the path; the newlines went into the row, the ledger gained two lines, and the next re-point
of that path read two rows for a path that had one (STAMP_TWO_ROWS) and then accepted the identical command
a minute later once the file had been restored. The count was right about the file and the tool was wrong
about its own input, so the input is checked before it can reach the file.
"""
import argparse
import os
import pathlib
import subprocess
import sys
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEDGER = os.path.join(ROOT, "docs", "CROUPIER.tsv")
COLS = ["path", "source repo@sha", "card", "placed_at", "pulled_at", "deleted_at", "placement", "repointed_at"]


def stamp(explicit):
    if explicit:
        return explicit
    return datetime.now().astimezone().replace(microsecond=0).isoformat()


FIELD_BREAKERS = {"\t": "a tab", "\n": "a newline", "\r": "a carriage return"}


def clean(name, value):
    """Refuse a value that would split into more than one cell or more than one line.

    Not repaired and not stripped: a caller who passes a value with a line break in it has built it wrong,
    and quietly removing the break would write a different value from the one asked for.
    """
    for ch, what in FIELD_BREAKERS.items():
        if ch in value:
            print("STAMP_BAD_VALUE %s carries %s; a field cannot hold a tab or a line break" % (name, what))
            raise SystemExit(1)
    return value


def read_ledger(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    if not lines:
        print("STAMP_FAIL empty ledger at %s - a row cannot be written into nothing" % path)
        raise SystemExit(1)
    # 2027-01-02: the ledger carries a DECLARATION block above its header - docs/CROUPIER.tsv lines 1-32, added
    # 2026-12-28 because the declaration is a fact about the ledger and not about a row. This function read lines[0]
    # as the header, so it refused its own ledger ("has no path, source repo@sha, ... column") and the desk could not
    # place a row at all; write_ledger, had it run, would have dropped the block. The header is the first line that is
    # neither blank nor a comment, and the block above it is kept and written back byte for byte.
    start = 0
    while start < len(lines) and (not lines[start].strip() or lines[start].lstrip().startswith("#")):
        start += 1
    if start >= len(lines):
        print("STAMP_FAIL %s has no header line: every line is blank or a comment" % path)
        raise SystemExit(1)
    preamble = lines[:start]
    head = lines[start].split("\t")
    missing = [c for c in COLS if c not in head]
    if missing:
        print("STAMP_FAIL %s has no %s column" % (path, ", ".join(missing)))
        raise SystemExit(1)
    rows = []
    for n, ln in enumerate(lines[start + 1:], start=start + 2):
        if not ln.strip():
            # A blank line inside the table is part of the file. Keeping it as a marker and writing it back as an
            # empty line is what makes a place touch one line instead of the whole file's shape - measured on
            # 2027-01-02, when the first placement dropped the ledger's own blank line and the diff showed two lines
            # changed for one row placed.
            rows.append(None)
            continue
        if ln.lstrip().startswith("#"):
            continue
        r = ln.split("\t")
        if len(r) > len(head):
            print("STAMP_BAD_LEDGER %s line %d has %d fields; the header has %d - a row with more cells "
                  "than the header is a field that broke, and this tool will not write around it"
                  % (path, n, len(r), len(head)))
            raise SystemExit(1)
        while len(r) < len(head):
            r.append("")
        rows.append(r)
    return head, rows, preamble


def write_ledger(path, head, rows, preamble=()):
    out = list(preamble)
    out.append("\t".join(head))
    out += ["" if r is None else "\t".join(r) for r in rows]
    open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")



def _git(*args):
    """stdout of a git call in the ledger's own tree, or "" when it cannot answer."""
    try:
        r = subprocess.run(["git", "-C", str(pathlib.Path(__file__).resolve().parent.parent)] + list(args),
                           capture_output=True, text=True)
    except OSError:
        return ""
    return r.stdout.strip() if r.returncode == 0 else ""


def _landing_ref():
    """The ref this row is landing on: the branch's upstream, else origin/main."""
    up = _git("rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}")
    return up or "origin/main"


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
    clean("--path", a.path)
    clean("--source", a.source)
    clean("--card", a.card)
    clean("--now", a.now)

    head, rows, preamble = read_ledger(a.ledger)
    i = {c: head.index(c) for c in COLS}
    hits = [r for r in rows if r is not None and r[i["path"]] == a.path]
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
        write_ledger(a.ledger, head, rows, preamble)
        # The landing writes what it landed against, on its own line (main, 2026-12-25): a tree and a ref read
        # here are the landing's own output, where a value filled in later by hand is a second measurement that
        # can disagree with the first - which is how a cell came to say "no" for cards that were in the product.
        print("STAMP_PLACED %s placed_at=%s tree=%s ref=%s"
              % (a.path, when, _git("rev-parse", "HEAD") or "unknown", _landing_ref()))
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
    write_ledger(a.ledger, head, rows, preamble)
    print("STAMP_REPOINTED %s placed_at=%s repointed_at=%s"
          % (a.path, placed_before, row[i["repointed_at"]]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
