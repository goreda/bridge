#!/usr/bin/env python3
"""Structure checker for a 1ns review answer. Claims are embedded, so this packet
needs nothing outside its own directory.

An answer file carries one line per claim:
  CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>]

A settled claim needs at least one file:line citation. A not-applicable claim needs a
reason. Every claim must appear exactly once. Structure only: this checker never
decides whether an answer is true.
"""
import re
import sys

CLAIMS = [
    ("S1", "every property the surface names is enumerated with its raw value"),
    ("S2", "each property has a publish site as file:line, or an explicit no publish site"),
    ("S3", "each property has a witness check, or an explicit no check"),
    ("S4", "the two counts: properties in the surface, properties with both a site and a check"),
    ("S5", "the gap list: properties missing a site, missing a check, or carrying more than one site"),
]

VOCAB = ("settled", "not-settled", "not-applicable")
LINE = re.compile(r"^CLAIM\s+(\S+)\s+verdict=(\S+)\s+evidence=(\S+)(?:\s+reason=(.+))?$")
CITE = re.compile(r"^[A-Za-z0-9_./-]+:[0-9]+$")
IDS = dict(CLAIMS)


def check(path):
    seen = {}
    bad = []
    with open(path, encoding="utf-8") as handle:
        for number, raw in enumerate(handle, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            match = LINE.match(line)
            if not match:
                bad.append((number, "malformed line"))
                continue
            cid, verdict, evidence, reason = match.group(1), match.group(2), match.group(3), match.group(4)
            if cid not in IDS:
                bad.append((number, "unknown claim " + cid))
                continue
            if cid in seen:
                bad.append((number, "claim repeated " + cid))
                continue
            if verdict not in VOCAB:
                bad.append((number, "verdict " + verdict))
            cites = [c for c in evidence.split(";") if c]
            if verdict == "settled" and (not cites or not all(CITE.match(c) for c in cites)):
                bad.append((number, "settled without a file:line citation"))
            if verdict == "not-applicable" and not reason:
                bad.append((number, "not-applicable without a reason"))
            seen[cid] = verdict
    missing = [cid for cid, _ in CLAIMS if cid not in seen]
    for cid in missing:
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
