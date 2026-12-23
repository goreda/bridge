#!/usr/bin/env python3
"""Measure a capture: the count is the contract, and a field is carried once.

Usage: check.py <capture>
Prints one 'CHECK name=<name> PASS' or 'CHECK name=<name> FAIL <reason>' per rule and exits 1 on any FAIL.
"""
import re
import sys

NAMES = [
    "capture-count-is-the-cards-count",
    "each-check-passed",
    "each-check-has-its-own-name",
    "each-field-is-carried-once",
    "the-claim-is-literal",
]
FIELDS = ("name", "result")


def measure(path):
    text = open(path, encoding="utf-8").read().splitlines()
    evidence = [l for l in text if l.startswith("EVIDENCE ")]
    claim = [l for l in text if l.startswith("CLAIM ")]
    checks = [l for l in text if l.startswith("CHECK ")]
    out = {}

    declared = None
    if len(evidence) == 1:
        m = re.fullmatch(r"EVIDENCE n=(\d+)", evidence[0].strip())
        declared = int(m.group(1)) if m else None
    out[NAMES[0]] = (declared is not None and declared == len(checks),
                     f"declared={declared} checks={len(checks)}")

    bad = [l for l in checks if not re.search(r"\bresult=PASS\b", l)]
    out[NAMES[1]] = (not bad, f"failed={len(bad)}")

    names = [m.group(1) for l in checks for m in [re.search(r"\bname=(\S+)", l)] if m]
    unique = len(names) == len(set(names)) and all(" " not in n for n in names)
    out[NAMES[2]] = (unique, f"names={len(names)} unique={len(set(names))}")

    once = True
    for l in checks:
        for f in FIELDS:
            if len(re.findall(rf"\b{f}=", l)) != 1:
                once = False
    out[NAMES[3]] = (once, "field-carried-once" if once else "a field is carried twice or not at all")

    literal = False
    if len(claim) == 1:
        body = claim[0].strip()
        literal = bool(re.search(r"\bexisting-api=unchanged\b", body)) and bool(re.search(r"\badditions=(none|[\w.]+)\b", body))
    out[NAMES[4]] = (literal, "claim line present and literal" if literal else "no literal CLAIM line")

    fails = 0
    for name in NAMES:
        ok, why = out[name]
        if ok:
            print(f"CHECK {name} PASS")
        else:
            print(f"CHECK {name} FAIL {why}")
            fails += 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
