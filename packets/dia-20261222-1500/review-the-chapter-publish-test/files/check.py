#!/usr/bin/env python3
"""Structure checker for a 1ns review answer. Claims are embedded, so this packet
needs nothing outside its own directory.

One line per claim:
  CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>]
"""
import re
import sys

CLAIMS = [
    ("B1", "what the test asserts about publication (the returned outcome, or the published value)"),
    ("B2", "whether the publish-before-commit mutant is caught, and by which row"),
    ("B3", "the row that would catch it if the assertion were tightened, written as it would appear"),
    ("B4", "whether any row exercises a publish that must NOT happen (P2 to P5), and what each proves"),
    ("B5", "what the test cannot show at all, even when green"),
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
