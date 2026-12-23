#!/usr/bin/env python3
"""Measure a capture of the feed-refusal card."""
import re
import sys

NAMES = ['the-five-refusals-are-distinguishable', 'the-public-surface-does-not-change', 'capture-count-is-the-cards-count', 'each-check-has-its-own-name', 'each-field-is-carried-once']


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    claim = [l for l in lines if l.startswith("CLAIM ")]
    checks = [l for l in lines if l.startswith("CHECK ")]
    body = claim[0] if len(claim) == 1 else ""
    out = {}
    out[NAMES[0]] = ("site=PacketFeedMachine.swift:50" in body and "additions=feedoutcome" in body, "claim names the site and the addition")
    out[NAMES[1]] = ("public-surface=unchanged" in body, "claim says the public surface is unchanged")
    declared = None
    if len(ev) == 1:
        m = re.fullmatch(r"EVIDENCE n=(\d+)", ev[0].strip())
        declared = int(m.group(1)) if m else None
    out[NAMES[2]] = (declared == len(checks), f"declared={declared} checks={len(checks)}")
    got = [m.group(1) for l in checks for m in [re.search(r"\bname=(\S+)", l)] if m]
    out[NAMES[3]] = (len(got) == len(set(got)), f"names={len(got)} unique={len(set(got))}")
    out[NAMES[4]] = (all(len(re.findall(rf"\b{f}=", l)) == 1 for l in checks for f in ("name", "result")), "each field once")
    fails = 0
    for n in NAMES:
        ok, why = out[n]
        print(f"CHECK {n} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
