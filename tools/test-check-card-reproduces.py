#!/usr/bin/env python3
"""test-check-card-reproduces.py - can the gate still say both things?

A gate that only ever reds teaches nobody anything, and a gate that can be excused too easily teaches the wrong
thing. So this checks four answers on fixtures, not on the product:

  a card with no reproduction and an open status        -> RED, exit 1
  the same card with a closed status                    -> CLOSED_RED, exit 0, and the summary names the status
  the same card with no DISPATCH row at all             -> RED, exit 1 (absence is not closure)
  the same card with no docs/DISPATCH.tsv               -> CLOSED_UNKNOWN line, RED, exit 1
  a card whose reproduction is bound to its own base    -> NOT_RUN, exit 0 (the gate never certifies the defect)

Usage: test-check-card-reproduces.py
"""
import os
import shutil
import subprocess
import sys
import tempfile

GATE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "check-card-reproduces.py")
CARD = "implement-expire-is-idempotent"
BASE = "276248f4e104fb21c690def4d4076196900333f8"
HEAD = "card\tlab\tstatus\n"


def build(root, status, repro=False, dispatch=True):
    card = os.path.join(root, "packets", "dia-20261229-0900", CARD)
    os.makedirs(card)
    text = "Card: %s\n\nBase: gorav main at `%s`\n\nIt claims expire(now:) called twice at one instant returns fewer.\n" % (CARD, BASE)
    open(os.path.join(card, "SPEC.md"), "w").write(text)
    if repro:
        os.makedirs(os.path.join(card, "files"))
        open(os.path.join(card, "files", "reproduces.txt"), "w").write(
            "base: gorav %s\nstep: call expire(now:) twice at the same instant and count samples\n" % BASE)
    if dispatch:
        os.makedirs(os.path.join(root, "docs"))
        row = "%s\t1ns\t%s\n" % (CARD, status) if status else ""
        open(os.path.join(root, "docs", "DISPATCH.tsv"), "w").write(HEAD + row)
    return root


def run(root):
    p = subprocess.run([sys.executable, GATE], cwd=root, capture_output=True, text=True)
    return p.returncode, p.stdout


def main():
    fails = 0
    cases = [
        ("an open card reds and the exit says so", dict(status="returned"), 1, "CARD_REPRODUCES_RED cards=1 red=1"),
        ("a closed card is counted, named, and stays out of rc", dict(status="declined-at-base"), 0,
         "closed_red=1 (declined-at-base=1; counted for the record, not in rc)"),
        ("a card with no DISPATCH row is not closed by absence", dict(status=None), 1, "CARD_REPRODUCES_RED cards=1 red=1"),
        ("no DISPATCH file at all excuses nothing", dict(status="declined-at-base", dispatch=False), 1,
         "CARD_REPRODUCES_CLOSED_UNKNOWN"),
        ("a bound reproduction is NOT_RUN, never a pass", dict(status="returned", repro=True), 0,
         "CARD_REPRODUCES_OK cards=1 red=0 not_run=1"),
    ]
    for label, kw, want_rc, want_text in cases:
        root = tempfile.mkdtemp(prefix="ccr-")
        try:
            build(root, **kw)
            rc, out = run(root)
            ok = rc == want_rc and want_text in out
            print("%s %s%s" % ("OK  " if ok else "FAIL", label,
                               "" if ok else "\n     want rc=%d and %r\n     got  rc=%d\n%s" % (want_rc, want_text, rc, out)))
            if not ok:
                fails += 1
        finally:
            shutil.rmtree(root)
    # the closed line must carry the status beside the count, not the count alone
    root = tempfile.mkdtemp(prefix="ccr-")
    try:
        build(root, status="declined-at-base")
        rc, out = run(root)
        closed_line = [l for l in out.splitlines() if l.startswith("CARD_REPRODUCES_CLOSED_RED")]
        ok = bool(closed_line) and "status=declined-at-base" in closed_line[0] and "not in rc" in closed_line[0]
        print("%s the closed line names its status and its scope" % ("OK  " if ok else "FAIL"))
        if not ok:
            fails += 1
    finally:
        shutil.rmtree(root)
    print("checks=%d fails=%d" % (len(cases) + 1, fails))
    if fails:
        print("SELFTEST_FAILED")
        return 1
    print("SELFTEST_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
