#!/usr/bin/env python3
"""Reverse one arm of the capture so each check is seen to refuse on its own.

The values it reverses are the fixture's invented ones. Nothing here knows the card's measurement.
"""
import sys

arm, src = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf-8").read().splitlines()
if arm == "arm1":
    lines = [l.replace("verdict=expected-value-wrong", "verdict=both") for l in lines]
elif arm == "arm2":
    lines = [l.replace("expected=1.5 ", "") for l in lines]
elif arm == "arm3":
    lines = [l.replace("tolerance=1e-6 ", "") for l in lines]
elif arm == "arm4":
    lines = [l.replace("measured=2.25 ", "") for l in lines]
elif arm == "arm5":
    lines = [l.replace("run=demo-000", "run=") for l in lines]
elif arm == "arm6":
    lines = [l.replace("case=fails-today", "case=already-passes") for l in lines]
else:
    sys.stderr.write(f"unknown arm {arm}\n")
    sys.exit(2)
sys.stdout.write("\n".join(lines) + "\n")
