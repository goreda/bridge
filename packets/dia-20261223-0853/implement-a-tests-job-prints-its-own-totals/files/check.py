#!/usr/bin/env python3
"""Measure one run's log for the totals line this card asks for.

Each check answers one question and stays out of the others' way: a check with nothing to read passes, so an arm turns its own
check red alone. Silence is never a pass: a log with no totals line fails the first check, which is the whole point - a run that
stood down and a run that never wrote its totals must not read the same.
"""
import re
import sys

NAMES = ("executed", "passed", "failed")


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    totals = [l for l in lines if l.startswith("TOTALS ")]
    suites = [l for l in lines if l.startswith("SUITE ")]
    out = {}

    out["a-totals-line-is-printed"] = (len(totals) == 1, "TOTALS lines=%d" % len(totals))
    if len(totals) != 1:
        out["three-counters-are-named-once-each"] = (True, "no totals line to read")
        out["totals-agree-with-the-suites"] = (True, "no totals line to read")
        return out

    body = totals[0]
    pairs = dict(re.findall(r"\b([a-z]+)=(\d+)\b", body))
    named = [n for n in NAMES if n in pairs]
    once = all(len(re.findall(r"\b%s=" % n, body)) == 1 for n in NAMES)
    out["three-counters-are-named-once-each"] = (len(named) == 3 and once, "named=%d once=%s" % (len(named), once))
    if not (len(named) == 3 and once):
        out["totals-agree-with-the-suites"] = (True, "no named counters to compare")
        return out

    if not suites:
        out["totals-agree-with-the-suites"] = (False, "no per-suite lines in the same log")
        return out
    s_total = sum(int(m) for m in re.findall(r"\btotal=(\d+)", " ".join(suites)))
    s_failed = sum(int(m) for m in re.findall(r"\bfailed=(\d+)", " ".join(suites)))
    ok = (int(pairs["executed"]) == s_total
          and int(pairs["failed"]) == s_failed
          and int(pairs["passed"]) + int(pairs["failed"]) == int(pairs["executed"]))
    out["totals-agree-with-the-suites"] = (ok, "executed=%s suites=%d failed=%s suite_failed=%d"
                                          % (pairs["executed"], s_total, pairs["failed"], s_failed))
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
