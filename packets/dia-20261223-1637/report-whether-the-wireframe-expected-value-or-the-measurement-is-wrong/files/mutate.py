#!/usr/bin/env python3
"""Reverse one arm of the capture so each check is seen to refuse on its own.

The values it reverses are the fixture's invented ones, and only the first example is touched, so the
second stays valid and exactly one check fails. Nothing here knows the card's measurement.
"""
import sys

arm, src = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf-8").read().splitlines()


def first_only(lines, old, new):
    """Reverse the FIRST example only: the fixture carries two symmetric ones, and an arm must still refuse alone."""
    out, done = [], False
    for l in lines:
        if not done and l.startswith("CLAIM ") and old in l:
            out.append(l.replace(old, new, 1))
            done = True
        else:
            out.append(l)
    return out
if arm == "arm1":
    lines = first_only(lines, "verdict=measured-path-wrong", "verdict=both")
elif arm == "arm2":
    lines = first_only(lines, "expected=1.5 ", "")
elif arm == "arm3":
    lines = first_only(lines, "tolerance=1e-6 ", "")
elif arm == "arm4":
    lines = first_only(lines, "measured=2.25 ", "")
elif arm == "arm5":
    lines = first_only(lines, "run=demo-000", "run=")
elif arm == "arm6":
    lines = first_only(lines, "case=fails-today", "case=already-passes")
else:
    sys.stderr.write(f"unknown arm {arm}\n")
    sys.exit(2)
sys.stdout.write("\n".join(lines) + "\n")
