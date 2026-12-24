#!/usr/bin/env python3
"""Measure a capture of the check-your-mail card: the send failure is stated, the page discloses no account, and the capture
counts itself."""
import re
import sys

NAMES = ["the-send-failure-is-stated", "the-page-discloses-no-account", "capture-count-is-the-cards-count",
         "each-check-has-its-own-name", "each-field-is-carried-once"]


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    claim = [l for l in lines if l.startswith("CLAIM ")]
    checks = [l for l in lines if l.startswith("CHECK ")]
    body = claim[0] if len(claim) == 1 else ""
    out = {}
    out[NAMES[0]] = ("additions=send-failure-stated" in body and "site=register-answer" in body, "claim names the addition and its site")
    out[NAMES[1]] = ("disclosure=none" in body, "claim says the page discloses nothing about the account")
    declared = None
    if len(ev) == 1:
        m = re.fullmatch(r"EVIDENCE n=(\d+)", ev[0].strip())
        declared = int(m.group(1)) if m else None
    out[NAMES[2]] = (declared == len(checks), f"declared={declared} checks={len(checks)}")
    names = [m.group(1) for l in checks for m in [re.search(r"\bname=(\S+)", l)] if m]
    out[NAMES[3]] = (len(names) == len(set(names)), f"names={len(names)} unique={len(set(names))}")
    out[NAMES[4]] = (all(len(re.findall(rf"\b{f}=", l)) == 1 for l in checks for f in ("name", "result")), "each field once")
    fails = 0
    for n in NAMES:
        ok, why = out[n]
        print(f"CHECK {n} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
