#!/usr/bin/env python3
"""Measure a capture of the deadline card: the two call sites are named, and the claim names the signal."""
import re
import sys

NAMES = ["both-call-sites-are-named", "the-claim-names-a-signal", "capture-count-is-the-cards-count",
         "each-check-has-its-own-name", "each-field-is-carried-once"]


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    claim = [l for l in lines if l.startswith("CLAIM ")]
    checks = [l for l in lines if l.startswith("CHECK ")]
    out = {}
    body = claim[0] if len(claim) == 1 else ""
    out[NAMES[0]] = ("sites=" in body and "app.js:1389" in body and "app.js:2452" in body, "both sites named in the claim")
    out[NAMES[1]] = (len(claim) == 1 and "public-surface=unchanged" in claim[0] and "additions=abortsignal" in claim[0], "claim names the signal")
    declared = None
    if len(ev) == 1:
        m = re.fullmatch(r"EVIDENCE n=(\d+)", ev[0].strip())
        declared = int(m.group(1)) if m else None
    out[NAMES[2]] = (declared == len(checks), f"declared={declared} checks={len(checks)}")
    names = [m.group(1) for l in checks for m in [re.search(r"\bname=(\S+)", l)] if m]
    out[NAMES[3]] = (len(names) == len(set(names)), f"names={len(names)} unique={len(set(names))}")
    once = all(len(re.findall(rf"\b{f}=", l)) == 1 for l in checks for f in ("name", "result"))
    out[NAMES[4]] = (once, "each field once")
    fails = 0
    for n in NAMES:
        ok, why = out[n]
        print(f"CHECK {n} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
