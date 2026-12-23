#!/usr/bin/env python3
"""Measure one run's log for the totals line this card asks for.

Each check answers one question and stays out of the others' way: a check that has nothing to read passes, so an arm can turn
its own check red without dragging the rest with it.
"""
import re
import sys

NAMES = ("discovered", "executed", "passed", "failed")


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    totals = [l for l in lines if l.startswith("TOTALS ")]
    suites = [l for l in lines if l.startswith("SUITE ")]
    out = {}

    # 1. the line is printed at all
    out["a-totals-line-is-printed"] = (len(totals) == 1, "TOTALS lines=%d" % len(totals))
    if len(totals) != 1:
        # nothing to read: the other checks pass, and the missing line is check 1's finding alone
        out["four-counters-are-named-once-each"] = (True, "no totals line to read")
        out["totals-agree-with-the-suites"] = (True, "no totals line to read")
        return out

    body = totals[0]
    pairs = dict(re.findall(r"\b([a-z]+)=(\d+)\b", body))

    # 2. the four counters are named, once each - a bare number is not a counter
    named = [n for n in NAMES if n in pairs]
    once = all(len(re.findall(r"\b%s=" % n, body)) == 1 for n in NAMES)
    out["four-counters-are-named-once-each"] = (len(named) == 4 and once, "named=%d once=%s" % (len(named), once))
    if not (len(named) == 4 and once):
        out["totals-agree-with-the-suites"] = (True, "no named counters to compare")
        return out

    # 3. the numbers agree with the per-suite lines in the same log
    if not suites:
        out["totals-agree-with-the-suites"] = (False, "no per-suite lines in the same log")
        return out
    s_total = sum(int(m) for m in re.findall(r"\btotal=(\d+)", " ".join(suites)))
    s_failed = sum(int(m) for m in re.findall(r"\bfailed=(\d+)", " ".join(suites)))
    ok = (int(pairs["discovered"]) == s_total
          and int(pairs["failed"]) == s_failed
          and int(pairs["passed"]) + int(pairs["failed"]) == int(pairs["executed"]))
    out["totals-agree-with-the-suites"] = (ok, "discovered=%s suites=%d failed=%s suite_failed=%d"
                                          % (pairs["discovered"], s_total, pairs["failed"], s_failed))
    return out


def main(argv):
    path = argv[0] if argv else "files/fixtures/log-shape.txt"
    result = measure(path)
    bad = 0
    for name, (ok, why) in result.items():
        print("%s %s %s" % (name, "PASS" if ok else "FAIL", why))
        bad += 0 if ok else 1
    print("CHECKS n=%d fail=%d" % (len(result), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
