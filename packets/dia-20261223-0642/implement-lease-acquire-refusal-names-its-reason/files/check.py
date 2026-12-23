#!/usr/bin/env python3
"""Measure a capture of the lease-refusal card against the shape the owner decided: the public surface is unchanged,
the Bool stays a Bool over one internal typed path, the three refusals name themselves, and the overflow case is its own
answer."""
import re
import sys

NAMES = [
    'the-three-refusals-name-their-reason',
    'the-bool-answer-is-false-for-all-three',
    'the-accepted-path-is-unchanged',
    'the-overflow-is-its-own-answer',
    'the-test-is-red-then-green',
    'the-capture-counts-and-names-its-own-checks',
]


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    claim = [l for l in lines if l.startswith("CLAIM ")]
    checks = [l for l in lines if l.startswith("CHECK ")]
    body = claim[0] if len(claim) == 1 else ""
    def has(field, value):
        return re.search(rf"(?<!\S){re.escape(field)}={re.escape(value)}(?!\S)", body) is not None
    out = {}
    out[NAMES[0]] = (has("site", "LeaseTable.swift:34") and has("additions", "refusalreason"),
                     "claim names the refusal site and the refusal-naming addition")
    out[NAMES[1]] = (has("bool-answer", "unchanged") and has("typed-path", "internal"),
                     "claim says the Bool answer is unchanged over an internal typed path")
    out[NAMES[2]] = (has("public-surface", "unchanged") and has("accepted-path", "unchanged"),
                     "claim says the public surface and the accepted path are unchanged")
    out[NAMES[3]] = (has("overflow-answer", "overflow"),
                     "claim says the overflow case answers overflow, not duplicate")
    out[NAMES[4]] = (has("red-on-base", "yes") and has("green-with-patch", "yes"),
                     "claim says the test is red on the base and green with the patch")
    declared = None
    if len(ev) == 1:
        m = re.fullmatch(r"EVIDENCE n=(\d+)", ev[0].strip())
        declared = int(m.group(1)) if m else None
    names = [m.group(1) for l in checks for m in [re.search(r"\bname=(\S+)", l)] if m]
    fields_once = all(len(re.findall(rf"\b{f}=", l)) == 1 for l in checks for f in ("name", "result"))
    out[NAMES[5]] = (declared == len(checks) and len(names) == len(set(names)) and fields_once,
                     f"declared={declared} checks={len(checks)} names={len(set(names))} fields_once={fields_once}")
    fails = 0
    for n in NAMES:
        ok, why = out[n]
        print(f"CHECK {n} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
