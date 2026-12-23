#!/usr/bin/env python3
"""Measure the shape of a reading, not its content.

Four questions answered in order, a route named, and a verdict from the three the card allows. A reading that skips a question or
picks a fourth verdict is not a reading this card can accept, whatever it says.
"""
import re
import sys

VERDICTS = ("assertion-cannot-be-true", "accounting-can-exceed", "cannot-tell")
ROUTES = ("rig", "mac", "static")


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    claim = [l for l in lines if l.startswith("CLAIM ")]
    route = [l for l in lines if l.startswith("ROUTE ")]
    answers = [l for l in lines if l.startswith("ANSWER ")]
    out = {}

    declared = None
    if len(ev) == 1:
        m = re.fullmatch(r"EVIDENCE n=(\d+)", ev[0].strip())
        declared = int(m.group(1)) if m else None
    out["the-capture-declares-its-own-count"] = (declared == len(answers), "declared=%s answers=%d" % (declared, len(answers)))

    got = [int(m.group(1)) for l in answers for m in [re.search(r"\bq=(\d+)\b", l)] if m]
    out["four-questions-answered-in-order"] = (got == [1, 2, 3, 4], "answered=%s" % got)

    body = claim[0] if len(claim) == 1 else ""
    m = re.search(r"\bverdict=([a-z-]+)\b", body)
    out["verdict-is-one-of-three"] = (bool(m) and m.group(1) in VERDICTS, "verdict=%s" % (m.group(1) if m else "none"))

    r = re.search(r"\bROUTE\s+(\S+)", route[0]) if len(route) == 1 else None
    out["route-is-named"] = (bool(r) and r.group(1) in ROUTES, "route=%s" % (r.group(1) if r else "none"))
    return out


def main(argv):
    path = argv[0] if argv else "files/fixtures/capture-shape.txt"
    result = measure(path)
    bad = 0
    for name, (ok, why) in result.items():
        print("%s %s %s" % (name, "PASS" if ok else "FAIL", why))
        bad += 0 if ok else 1
    print("CHECKS n=%d fail=%d" % (len(result), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
