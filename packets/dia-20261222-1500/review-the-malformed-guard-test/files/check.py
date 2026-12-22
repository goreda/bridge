#!/usr/bin/env python3
"""Structure checker for a 1ns review answer. Claims are embedded, so this packet
needs nothing outside its own directory.

One line per claim:
  CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>]
"""
import re
import sys

CLAIMS = [
    ("A1", "what the test asserts about a refusal (verdict only, or verdict and rule)"),
    ("A2", "the mutant the test still passes (name the probe and the rows)"),
    ("A3", "the mutant the test catches, and why it catches that one"),
    ("A4", "the one assertion that would close the gap, written as it would appear in the test"),
    ("A5", "whether the ten rows cover both malformed shapes (empty and whitespace-only) and both count signs"),
]
VOCAB = ("settled", "not-settled", "not-applicable")
LINE = re.compile(r"^CLAIM\s+(\S+)\s+verdict=(\S+)\s+evidence=(\S+)(?:\s+reason=(.+))?$")
CITE = re.compile(r"^[A-Za-z0-9_./-]+:[0-9]+$")
IDS = dict(CLAIMS)


def check(path):
    seen, bad = {}, []
    for number, raw in enumerate(open(path, encoding="utf-8"), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        m = LINE.match(line)
        if not m:
            bad.append((number, "malformed line")); continue
        cid, verdict, evidence, reason = m.group(1), m.group(2), m.group(3), m.group(4)
        if cid not in IDS:
            bad.append((number, "unknown claim " + cid)); continue
        if cid in seen:
            bad.append((number, "claim repeated " + cid)); continue
        if verdict not in VOCAB:
            bad.append((number, "verdict " + verdict))
        cites = [c for c in evidence.split(";") if c]
        if verdict == "settled" and (not cites or not all(CITE.match(c) for c in cites)):
            bad.append((number, "settled without a file:line citation"))
        if verdict == "not-applicable" and not reason:
            bad.append((number, "not-applicable without a reason"))
        seen[cid] = verdict
    for cid, _ in CLAIMS:
        if cid not in seen:
            bad.append((0, "claim missing " + cid))
    return seen, bad


def main():
    if len(sys.argv) == 2 and sys.argv[1] == "--ids":
        for cid, _ in CLAIMS:
            print(cid)
        return 0
    if len(sys.argv) != 2:
        print("usage: check.py <answer file> | check.py --ids")
        return 2
    seen, bad = check(sys.argv[1])
    for cid, text in CLAIMS:
        print("CLAIM %s %s %s" % (cid, seen.get(cid, "MISSING"), text))
    for number, reason in bad:
        print("FAIL line %s: %s" % (number, reason))
    print("RECEIPT claims=%d answered=%d failures=%d" % (len(CLAIMS), len(seen), len(bad)))
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main())
