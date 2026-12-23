#!/usr/bin/env python3
"""Rule 189: a cut is not complete until its card is a row in the target lab's queue file.

A card that exists only under packets/ is a card nobody is working on: it was cut, placed, and never read.
The gate takes a cut directory (packets/<dia>-<hhmm>), finds the lab each card was dispatched to in
docs/DISPATCH.tsv, and requires a queue row for that card in QUEUE-1NS.md (lab 1ns) or
QUEUE-IN2TINCT.md (lab in2).

Usage: check-cut-is-queued.py [--ref] [cut dir ...]

--ref reads the cut directories origin/main...HEAD adds or changes, so the gate still sees a cut after it is
committed. Without it the gate reads only the uncommitted tree, which is how a cut reached main with no queue
row on 2026-12-23 03:39. Rule 191 rides here too: a cut directory named for a time later than now is red.
Exit 0 green, 1 red.
"""
import datetime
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


def ahead_frozen():
    """Rule 191: cut directories named for a time later than the clock at the cut, kept by name and not renamed."""
    p = ROOT / "tools/cut-dir-ahead-baseline.txt"
    if not p.exists():
        return set()
    return {l.split("\t")[0].strip() for l in p.read_text(encoding="utf-8").split("\n") if l.strip() and not l.startswith("#")}


def closed_now(card):
    """A card that came back has left the queue by design: rule 192 generates the queue, and a returned card is not open."""
    p = ROOT / "docs" / "DISPATCH.tsv"
    if not p.exists():
        return False
    lines = [l for l in p.read_text(encoding="utf-8").split("\n") if l.strip()]
    head = lines[0].split("\t")
    ci, si = head.index("card"), head.index("status")
    for line in lines[1:]:
        c = line.split("\t")
        if c[ci].strip() == card:
            first = (c[si].strip().split() or [""])[0].strip(";,")
            return first in {"returned", "returned-unlanded", "landed", "dropped", "withdrawn", "retired", "superseded", "not-a-card", "invalid-packet:"}
    return False


def queued(card, queue):
    p = ROOT / queue
    if not p.exists():
        return False
    return any(m.group(1).strip() == card for m in (ROW.match(l) for l in p.read_text(encoding="utf-8").split("\n")) if m)


def stamp_ok(d):
    """Rule 191: the directory name is the local clock at the cut, never a time that has not happened."""
    m = re.search(r"dia-(\d{8})-(\d{4})$", d.name)
    if not m:
        return True, ""
    try:
        when = datetime.datetime.strptime(m.group(1) + m.group(2), "%Y%m%d%H%M")
    except ValueError:
        return False, "unreadable stamp"
    now = datetime.datetime.now()
    if when > now:
        return False, f"named {when:%Y-%m-%d %H:%M} but the clock reads {now:%H:%M}"
    return True, ""


def ref_dirs():
    base = os.environ.get("CUT_REF_RANGE", "origin/main...HEAD")
    out = subprocess.run(["git", "diff", "--name-only", base, "--", "packets/"], capture_output=True, text=True).stdout
    dirs = {"/".join(l.split("/")[:2]) for l in out.split("\n") if l.strip()}
    return [pathlib.Path(d) for d in sorted(dirs)]


def cut_dirs(argv, use_ref=False):
    if argv:
        return [pathlib.Path(a) for a in argv]
    if use_ref:
        return ref_dirs()
    out = subprocess.run(["git", "status", "--porcelain", "packets"], capture_output=True, text=True).stdout
    dirs = {"/".join(l.split()[-1].split("/")[:2]) for l in out.split("\n") if l.strip()}
    newest = sorted(d for d in dirs if d.startswith("packets/"))
    return [pathlib.Path(newest[-1])] if newest else []


def main(argv):
    lab = labs()
    use_ref = "--ref" in argv
    argv = [a for a in argv if not a.startswith("--")]
    dirs = cut_dirs(argv, use_ref)
    if not dirs:
        print("CUT_QUEUED_NO_CUT no cut directory this tree adds or changes")
        return 0
    cards = bad = 0
    for d in dirs:
        ok, why = stamp_ok(d)
        if not ok and str(d) in ahead_frozen():
            print(f"CUT_DIR_AHEAD_BASELINED {d}: {why}")
            ok = True
        if not ok:
            print(f"CUT_DIR_AHEAD {d}: {why}")
            bad += 1
        for sub in sorted(p for p in (ROOT / d).glob("*") if p.is_dir()):
            cards += 1
            card = sub.name
            want = QUEUES.get(lab.get(card, ""), "")
            if not want:
                print(f"CUT_QUEUED_UNLABELLED {card}: no DISPATCH row names a lab, so there is no queue to check")
                bad += 1
            elif not queued(card, want) and not closed_now(card):
                print(f"CUT_QUEUED_MISSING {card}: no row in {want} (cut in {d})")
                bad += 1
    print(f"cut_queued cards={cards} violations={bad}")
    print("CUT_QUEUED_RED" if bad else "CUT_QUEUED_OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
