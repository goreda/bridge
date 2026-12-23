#!/usr/bin/env python3
"""Reverse one arm of the capture so each check is seen to refuse on its own."""
import sys

arm, src = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf-8").read().splitlines()
if arm == "arm1":
    lines = [l.replace("verdict=measured-path-wrong", "verdict=both") for l in lines]
elif arm == "arm2":
    lines = [l.replace("expected=0.65", "expected=0.8375") for l in lines]
elif arm == "arm3":
    lines = [l.replace("measured=0.8374999999999999", "measured=0.8375") for l in lines]
elif arm == "arm4":
    lines = [l.replace("run=51086608225", "run=unknown") for l in lines]
elif arm == "arm5":
    lines = [l.replace("basis=the-arith", "basis=") for l in lines]
elif arm == "arm6":
    lines = [l.replace("case=fails-today", "case=already-passes") for l in lines]
else:
    sys.stderr.write(f"unknown arm {arm}\n")
    sys.exit(2)
sys.stdout.write("\n".join(lines) + "\n")
