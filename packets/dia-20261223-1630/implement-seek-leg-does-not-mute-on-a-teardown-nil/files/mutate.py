#!/usr/bin/env python3
"""Reverse one arm of the capture so each check is seen to refuse on its own.

Only the first example is touched, so the second stays valid and exactly one check fails. Nothing here knows the
product's behaviour.
"""
import sys

arm, src = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf-8").read().splitlines()


def first_only(lines, old, new):
    out, done = [], False
    for l in lines:
        if not done and l.startswith("CLAIM ") and old in l:
            out.append(l.replace(old, new, 1))
            done = True
        else:
            out.append(l)
    return out


if arm == "arm1":
    lines = first_only(lines, "case=teardown-nil-in-flight", "case=genuine-timeout")
elif arm == "arm2":
    lines = first_only(lines, "expected=landed ", "")
elif arm == "arm3":
    lines = first_only(lines, "measured=timeout ", "")
elif arm == "arm4":
    lines = first_only(lines, "run=demo-000", "run=")
else:
    sys.stderr.write(f"unknown arm {arm}\n")
    sys.exit(2)
sys.stdout.write("\n".join(lines) + "\n")
