#!/usr/bin/env python3
"""Measure a capture of the missing-transfer card.

The site the capture names is the assignment's line reference. This packet does not know it and does
not check its value: it checks that the field is carried exactly once and is not empty. Everything
else here is shape - the declared count against the checks printed, the names unique, every field
carried once.
"""
import re
import sys

NAMES = ['the-site-field-is-carried', 'the-read-tag-still-wins', 'capture-count-is-the-cards-count',
         'each-check-has-its-own-name', 'each-field-is-carried-once']


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    claim = [l for l in lines if l.startswith("CLAIM ")]
    checks = [l for l in lines if l.startswith("CHECK ")]
    body = claim[0] if len(claim) == 1 else ""
    out = {}
    site = re.search(r"\bsite=(\S+)", body)
    out[NAMES[0]] = (site is not None and site.group(1).strip() not in ("", "none", "-"),
                     "claim carries a site value")
    out[NAMES[1]] = ("public-surface=unchanged" in body, "claim says the surface beside it is unchanged")
    declared = None
    if len(ev) == 1:
        m = re.fullmatch(r"EVIDENCE n=(\d+)", ev[0].strip())
        declared = int(m.group(1)) if m else None
    out[NAMES[2]] = (declared == len(checks), f"declared={declared} checks={len(checks)}")
    got = [m.group(1) for l in checks for m in [re.search(r"\bname=(\S+)", l)] if m]
    out[NAMES[3]] = (len(got) == len(set(got)), f"names={len(got)} unique={len(set(got))}")
    out[NAMES[4]] = (all(len(re.findall(rf"\b{f}=", l)) == 1 for l in checks for f in ("name", "result")),
                     "each field once")
    fails = 0
    for n in NAMES:
        ok, why = out[n]
        print(f"CHECK {n} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
