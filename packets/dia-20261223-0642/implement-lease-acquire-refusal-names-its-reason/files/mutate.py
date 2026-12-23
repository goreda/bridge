#!/usr/bin/env python3
"""Reverse one arm of the capture so each check is seen to refuse on its own."""
import sys

arm, src = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf-8").read().splitlines()
if arm == "arm1":
    lines = [l.replace("site=LeaseTable.swift:34", "site=LeaseTable.swift:52") if l.startswith("CLAIM") else l for l in lines]
elif arm == "arm2":
    lines = [l.replace("bool-answer=unchanged", "bool-answer=changed") if l.startswith("CLAIM") else l for l in lines]
elif arm == "arm3":
    lines = [l.replace("accepted-path=unchanged", "accepted-path=changed") if l.startswith("CLAIM") else l for l in lines]
elif arm == "arm4":
    lines = [l.replace("overflow-answer=overflow", "overflow-answer=duplicate") if l.startswith("CLAIM") else l for l in lines]
elif arm == "arm5":
    lines = [l.replace("green-with-patch=yes", "green-with-patch=no") if l.startswith("CLAIM") else l for l in lines]
elif arm == "arm6":
    lines = [l for l in lines if not l.startswith("CHECK name=the-capture-counts-and-names-its-own-checks")]
else:
    sys.stderr.write(f"unknown arm {arm}\n")
    sys.exit(2)
sys.stdout.write("\n".join(lines) + "\n")
