#!/usr/bin/env python3
"""Reverse one arm of the capture so each check is seen to refuse on its own."""
import sys

arm, src = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf-8").read().splitlines()
if arm == "arm1":
    lines = [l.replace("site=LeaseTable.swift:34", "site=LeaseTable.swift:52") if l.startswith("CLAIM") else l for l in lines]
elif arm == "arm2":
    lines = [l.replace("public-surface=unchanged", "public-surface=changed") if l.startswith("CLAIM") else l for l in lines]
elif arm == "arm3":
    lines = [l for l in lines if not l.startswith("CHECK name=each-field-is-carried-once")]
elif arm == "arm4":
    lines = [l.replace("name=each-check-has-its-own-name", "name=capture-count-is-the-cards-count") for l in lines]
elif arm == "arm5":
    lines = [l + " name=again" if l.startswith("CHECK name=the-three-refusals-name-their-reason") else l for l in lines]
else:
    sys.stderr.write(f"unknown arm {arm}\n")
    sys.exit(2)
sys.stdout.write("\n".join(lines) + "\n")
