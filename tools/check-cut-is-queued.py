#!/usr/bin/env python3
"""Rule 189: a cut is not complete until its card is a row in the target lab's queue file.

A card that exists only under packets/ is a card nobody is working on: it was cut, placed, and never read.
The gate takes a cut directory (packets/<dia>-<hhmm>), finds the lab each card was dispatched to in
docs/DISPATCH.tsv, and requires a queue row for that card in QUEUE-1NS.md (lab 1ns) or
QUEUE-IN2TINCT.md (lab in2).

Usage: check-cut-is-queued.py [cut dir ...]   (default: the newest cut dir this tree adds or changes)
Exit 0 green, 1 red.
"""
import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
QUEUES = {"1ns": "QUEUE-1NS.md", "in2": "QUEUE-IN2TINCT.md"}
ROW = re.compile(r"^\|\s*`([^`]+)`")


def labs():
    """card -> lab, from the DISPATCH header rather than a counted column."""
    p = ROOT / "docs" / "DISPATCH.tsv"
    if not p.exists():
        return {}
    lines = [l for l in p.read_text(encoding="utf-8").split("\n") if l.strip()]
    head = lines[0].split("\t")
    if "card" not in head or "lab" not in head:
        return {}
    ci, li = head.index("card"), head.index("lab")
    return {r.split("\t")[ci].strip(): r.split("\t")[li].strip() for r in lines[1:]}


def queued(card, queue):
    p = ROOT / queue
    if not p.exists():
        return False
    return any(m.group(1).strip() == card for m in (ROW.match(l) for l in p.read_text(encoding="utf-8").split("\n")) if m)


def cut_dirs(argv):
    if argv:
        return [pathlib.Path(a) for a in argv]
    out = subprocess.run(["git", "status", "--porcelain", "packets"], capture_output=True, text=True).stdout
    dirs = {"/".join(l.split()[-1].split("/")[:2]) for l in out.split("\n") if l.strip()}
    newest = sorted(d for d in dirs if d.startswith("packets/"))
    return [pathlib.Path(newest[-1])] if newest else []


def main(argv):
    lab = labs()
    dirs = cut_dirs(argv)
    if not dirs:
        print("CUT_QUEUED_NO_CUT no cut directory this tree adds or changes")
        return 0
    cards = bad = 0
    for d in dirs:
        for sub in sorted(p for p in (ROOT / d).glob("*") if p.is_dir()):
            cards += 1
            card = sub.name
            want = QUEUES.get(lab.get(card, ""), "")
            if not want:
                print(f"CUT_QUEUED_UNLABELLED {card}: no DISPATCH row names a lab, so there is no queue to check")
                bad += 1
            elif not queued(card, want):
                print(f"CUT_QUEUED_MISSING {card}: no row in {want} (cut in {d})")
                bad += 1
    print(f"cut_queued cards={cards} violations={bad}")
    print("CUT_QUEUED_RED" if bad else "CUT_QUEUED_OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
