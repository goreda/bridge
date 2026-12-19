#!/usr/bin/env python3
"""Check that every row in docs/feed/placed.tsv names a packet the bridge actually holds.

A placement is a claim that a card was put in front of a lab. Until 2026-12-19 that claim was
written by the cutter and never read back, so `in2-300` sat in `placed.tsv` with
`packets/dia-20261219-0413/in2-300` named and no such directory in the tree - a placed card the
bridge had no artifact for, which the queue then had to row or leave unrowed. Both answers are
wrong: a row for a packet that does not exist makes the queue lie, and leaving it unrowed makes the
rule-82 counter report a link nobody can close.

So the check is the desk's, not the cutter's: a row stands only while `git cat-file -e <ref>:<path>/TASK.md`
succeeds. The ref is read from the command line (the caller fetches first), and the ref it checked is
printed, so a stale clone cannot silently pass or fail a row.

Usage:
    python3 tools/check-placed.py                    # check against origin/main
    python3 tools/check-placed.py --ref <sha>
    python3 tools/check-placed.py --prune            # drop rows with no packet, then re-check

A row whose card is marked `withdrawn` in `docs/DISPATCH.tsv` is not a placement any more, so it is
not looked up: the packet was removed on purpose, and demanding one would either keep a dead row alive
or hide a real missing packet behind a familiar number. Withdrawn rows are counted and printed apart.

Prints one line per row that fails:

    PLACED_NO_PACKET <card> <packet path> (no TASK.md at <ref>)
    PLACED_WITHDRAWN <n> row(s) skipped, withdrawn in docs/DISPATCH.tsv
    PLACED_OK <n> row(s), <bad> without a packet (ref <ref>)

Exit 0 only when every row that is not withdrawn has its packet.
"""
import argparse
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLACED = os.path.join(ROOT, "docs", "feed", "placed.tsv")
DISPATCH = os.path.join(ROOT, "docs", "DISPATCH.tsv")
COLS = ["card", "lab", "packet", "cut_ts", "post_sha256"]


def read_tsv(path, cols):
    if not os.path.isfile(path):
        return []
    lines = open(path, encoding="utf-8").read().splitlines()
    if not lines:
        return []
    rows = []
    for ln in lines[1:]:
        if not ln.strip():
            continue
        cells = ln.split("\t")
        rows.append({c: (cells[i] if i < len(cells) else "") for i, c in enumerate(cols)})
    return rows


def write_tsv(path, cols, rows):
    out = ["\t".join(cols)]
    out += ["\t".join(r.get(c, "") for c in cols) for r in rows]
    open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")


def withdrawn_cards():
    """Cards marked withdrawn in the dispatch table: their packet is gone on purpose."""
    if not os.path.isfile(DISPATCH):
        return set()
    lines = open(DISPATCH, encoding="utf-8").read().splitlines()
    if not lines:
        return set()
    head = lines[0].split("\t")
    if "status" not in head:
        return set()
    status_i = head.index("status")
    out = set()
    for ln in lines[1:]:
        if not ln.strip():
            continue
        cells = ln.split("\t")
        if len(cells) > status_i and cells[status_i].strip() == "withdrawn":
            out.add(cells[0].strip())
    return out


def has_packet(ref, packet):
    if not packet:
        return False
    r = subprocess.run(["git", "-C", ROOT, "cat-file", "-e", f"{ref}:{packet}/TASK.md"],
                       capture_output=True, text=True)
    return r.returncode == 0


def main(argv):
    ap = argparse.ArgumentParser(description="every placed row names a packet that exists")
    ap.add_argument("--ref", default="origin/main")
    ap.add_argument("--prune", action="store_true",
                    help="remove rows whose packet is absent, then check again")
    a = ap.parse_args(argv)
    # A copy of this tool run from outside the repository derives a root that has no ledger, and
    # an empty read used to print PLACED_OK 0 row(s) - a silent green. Green is not green when the
    # thing it read was never there: say so and exit non-zero.
    if not os.path.isfile(PLACED):
        print(f"PLACED_FAIL no ledger at {PLACED} - run tools/check-placed.py from the "
              f"repository it belongs to")
        return 2
    rows = read_tsv(PLACED, COLS)
    if not rows:
        print(f"PLACED_OK 0 row(s), 0 without a packet (ref {a.ref})")
        return 0
    gone = withdrawn_cards()
    kept = [r for r in rows if r["card"] not in gone]
    skipped = len(rows) - len(kept)
    if skipped:
        print(f"PLACED_WITHDRAWN {skipped} row(s) skipped, withdrawn in docs/DISPATCH.tsv")
    bad = [r for r in kept if not has_packet(a.ref, r["packet"])]
    for r in bad:
        print(f"PLACED_NO_PACKET {r['card']} {r['packet'] or '(no path)'} "
              f"(no TASK.md at {a.ref})")
    if a.prune and bad:
        keep = [r for r in kept if has_packet(a.ref, r["packet"])]
        write_tsv(PLACED, COLS, keep)
        print(f"PLACED_PRUNED {len(rows) - len(keep)} row(s); {len(keep)} kept")
        rows, kept, bad = keep, keep, []
    print(f"PLACED_OK {len(kept)} row(s), {len(bad)} without a packet (ref {a.ref})")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
